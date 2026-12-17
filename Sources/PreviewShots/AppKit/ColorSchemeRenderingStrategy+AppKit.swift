//
//  ColorSchemeRenderingStrategy+AppKit.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(macOS)
import AppKit
import SnapshotPreviewsCore
import SwiftUI

/// Renders a preview in a given color scheme with AppKit.
///
/// Differences from SnapshotPreviews' own `AppKitRenderingStrategy`:
/// 1. The color scheme goes into the SwiftUI environment through
///    `.environment(\.colorScheme, ...)`, and `window.appearance` is set for AppKit controls
///    and system colors. Appearance does not carry across `await`, so wrapping an async
///    render in `performAsCurrentDrawingAppearance` does not work.
/// 2. Scroll views are not expanded; the view is laid out in a fixed canvas.
/// 3. The window looks like a real one (titled, `.fullSizeContentView`) and is captured
///    from the window server when possible. Previews with navigation keep the window
///    chrome (title bar, traffic lights) in the screenshot.
@MainActor
final class ColorSchemeRenderingStrategy {
  /// Canvas for previews without a fixed size, close to a typical macOS window.
  static let canvasSize = NSSize(width: 1280, height: 800)

  private let window: AlwaysKeyWindow

  /// Whether window server captures work. Decides the window style and the capture path;
  /// probed once, after the first render, because the window must be on screen first.
  private var usesWindowServerCapture = true
  private var didProbeWindowServerCapture = false

  /// Keeps every rendered hosting controller alive until the process exits.
  ///
  /// On macOS 15 an isolated `deinit` of a `@MainActor` class in preview content runs
  /// through the compiler's back-deployed implementation
  /// (`swift_task_deinitOnExecutorMainActorBackDeploy`), which aborts with
  /// "pointer being freed was not allocated". The leak is harmless in a test process.
  private static var retainedControllers: [NSViewController] = []

  init() {
    // Start with the real window style: content extends under the title bar, so the
    // sidebar spans the full window height and the traffic lights float over it.
    window = AlwaysKeyWindow(
      contentRect: NSRect(origin: .zero, size: Self.canvasSize),
      styleMask: [.titled, .closable, .miniaturizable, .resizable, .fullSizeContentView],
      backing: .buffered,
      defer: false
    )
    window.titlebarAppearsTransparent = true
    window.isOpaque = true
    window.makeKeyAndOrderFront(nil)
    window.acquireFocusedAppearance()
  }

  /// - Returns: `nil` when the preview has nothing to draw on macOS. An iOS-only view's
  ///   macOS body is often an empty placeholder such as `Text("")` or an `EmptyView` from an
  ///   unmet `if #available`; the caller should skip it rather than report an error.
  func render(preview: SnapshotPreviewsCore.Preview, colorScheme: ColorScheme) async throws -> NSImage? {
    window.appearance = NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)
    window.backgroundColor = colorScheme == .dark ? .black : .white

    // `PreferredColorSchemeWrapper` lets a preview's own `.preferredColorScheme(...)` win
    // over the injected color scheme.
    let wrappedView = PreferredColorSchemeWrapper {
      AnyView(preview.view())
    }
    .environment(\.colorScheme, colorScheme)

    let hostingController = NSHostingController(rootView: AnyView(wrappedView))
    Self.retainedControllers.append(hostingController)

    let size: NSSize
    switch preview.layout {
    case let .fixed(width: width, height: height):
      size = NSSize(width: width, height: height)
    default:
      // An empty placeholder fits to zero width; containers without an intrinsic size,
      // such as an empty `NavigationStack` or `List`, fit to almost zero height. Rendering
      // them would fail on the size check and misreport "not on this platform" as an error.
      let fitting = hostingController.sizeThatFits(in: Self.canvasSize)
      guard fitting.width >= 1, fitting.height >= 1 else {
        return nil
      }
      size = fitting
    }

    // The window is reused across previews. Clear the previous title and toolbar, or this
    // preview would be mistaken for one with navigation.
    window.title = ""
    window.toolbar = nil

    // Reset the content controller first so the previous preview's size does not leak
    // into this layout.
    window.contentViewController = NSViewController()
    window.setContentSize(size)
    window.contentViewController = hostingController
    window.setContentSize(size)
    // The new content controller rebuilds the toolbar; reassert the focused appearance so
    // the new chrome does not start inactive.
    window.acquireFocusedAppearance()
    window.layoutIfNeeded()
    window.displayIfNeeded()

    // Give SwiftUI a few run loop turns to settle navigation containers and async layout.
    try await Task.sleep(nanoseconds: 500_000_000)
    window.displayIfNeeded()

    try await probeWindowServerCaptureIfNeeded()

    // Previews with navigation are captured with the window chrome, others content only.
    let includesChrome = Self.includesNavigationChrome(window)
    let capturedView = includesChrome
      ? (window.contentView?.superview ?? hostingController.view)
      : hostingController.view

    // A window server capture always covers the whole window; hide the chrome instead.
    let restoreChrome = includesChrome ? {} : Self.hideTitlebar(of: window)
    defer { restoreChrome() }

    // Only offscreen rendering needs the glass adjustment; see `LiquidGlassOffscreenAdjustment`.
    let restoreLiquidGlass = usesWindowServerCapture
      ? {}
      : LiquidGlassOffscreenAdjustment.apply(in: capturedView)
    defer { restoreLiquidGlass() }

    if usesWindowServerCapture {
      // The window server composites asynchronously; let it draw the changes above.
      window.displayIfNeeded()
      try await Task.sleep(nanoseconds: 150_000_000)
      guard let image = WindowServerCapture.image(of: window) else {
        throw RenderingError.failedRendering(size)
      }
      return image
    }

    guard let image = capturedView.offscreenSnapshot(
      backgroundColor: colorScheme.windowBackgroundColor
    ) else {
      throw RenderingError.failedRendering(size)
    }
    return image
  }

  /// Falls back to offscreen rendering when no window server is available (no GUI session).
  private func probeWindowServerCaptureIfNeeded() async throws {
    guard !didProbeWindowServerCapture else {
      return
    }
    didProbeWindowServerCapture = true

    usesWindowServerCapture = try await windowServerComposites()
    print(usesWindowServerCapture
      ? "PreviewShots: capturing macOS windows through the window server"
      : "PreviewShots: no window server capture, falling back to offscreen rendering")
    guard !usesWindowServerCapture else {
      return
    }

    // On macOS 26, offscreen rendering cannot keep `.fullSizeContentView`: it turns on the
    // title bar scroll pocket, scroll view content moves into a `CAPortalLayer` that
    // `render(in:)` cannot capture, and lists vanish from the screenshot. macOS 15 has no
    // scroll pocket and keeps the flag for the full-height sidebar.
    if #available(macOS 26.0, *) {
      window.styleMask.remove(.fullSizeContentView)
      window.titlebarAppearsTransparent = false
      window.layoutIfNeeded()
      window.displayIfNeeded()
      try await Task.sleep(nanoseconds: 500_000_000)
      window.displayIfNeeded()
    }
  }

  /// Polls until the window server has composited the window.
  ///
  /// The window is created on the first render, and a window that was just ordered front
  /// may not be composited yet. Deciding on a single attempt would switch the whole run to
  /// the offscreen path, which cannot draw Liquid Glass. Without a window server (no GUI
  /// session) this costs about one second, once.
  private func windowServerComposites() async throws -> Bool {
    for _ in 0..<Self.windowServerProbeAttempts {
      if WindowServerCapture.image(of: window) != nil {
        return true
      }
      try await Task.sleep(nanoseconds: 100_000_000)
    }
    return false
  }

  private static let windowServerProbeAttempts = 10

  /// Whether the preview put anything into the window chrome.
  ///
  /// On macOS SwiftUI places `.navigationTitle`, `.toolbar` and `.searchable` on the
  /// `NSWindow` title and toolbar instead of drawing a navigation bar, so the chrome is the
  /// only place they appear. Component previews leave both empty and are captured without
  /// an empty title bar.
  private static func includesNavigationChrome(_ window: NSWindow) -> Bool {
    !window.title.isEmpty || window.toolbar != nil
  }

  /// Hides the traffic lights.
  ///
  /// With `.fullSizeContentView` the content already fills the window, so a window server
  /// capture without the buttons is content only.
  /// - Returns: A closure that shows them again.
  private static func hideTitlebar(of window: NSWindow) -> () -> Void {
    let buttons = [NSWindow.ButtonType.closeButton, .miniaturizeButton, .zoomButton]
      .compactMap { window.standardWindowButton($0) }
      .filter { !$0.isHidden }
    guard !buttons.isEmpty else {
      return {}
    }

    buttons.forEach { $0.isHidden = true }
    return { buttons.forEach { $0.isHidden = false } }
  }
}
#endif
