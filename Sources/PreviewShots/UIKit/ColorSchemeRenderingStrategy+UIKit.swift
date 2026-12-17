//
//  ColorSchemeRenderingStrategy+UIKit.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(iOS)
import SnapshotPreferences
import SnapshotPreviewsCore
import SwiftUI
import UIKit

/// Renders a preview in a given color scheme with UIKit.
///
/// - The color scheme comes from `window.overrideUserInterfaceStyle`.
/// - `.snapshotExpansion(false)` stops SnapshotPreviews from expanding scroll views to
///   their full content height, so a screenshot keeps the device canvas size, like the
///   Xcode canvas, instead of becoming thousands of pixels tall.
@MainActor
final class ColorSchemeRenderingStrategy {
  private let window: UIWindow

  /// Keeps every rendered controller alive until the process exits.
  ///
  /// On iOS 18 an isolated `deinit` of a `@MainActor` class in preview content runs
  /// through the compiler's back-deployed implementation
  /// (`swift_task_deinitOnExecutorMainActorBackDeploy`), which aborts with
  /// "pointer being freed was not allocated". iOS 26 runtimes are not affected.
  /// A screenshot test process is short-lived, so the leak is harmless.
  private static var retainedControllers: [UIViewController] = []

  init() {
    let windowScene = UIApplication.shared.connectedScenes
      .first { $0.activationState == .foregroundActive }
      ?? UIApplication.shared.connectedScenes.first

    let window: UIWindow
    if let windowScene = windowScene as? UIWindowScene {
      window = UIWindow(windowScene: windowScene)
    } else {
      window = UIWindow()
    }
    window.windowLevel = .statusBar + 1
    window.backgroundColor = .systemBackground
    window.makeKeyAndVisible()
    self.window = window
  }

  /// Same signature as the AppKit strategy. On iOS it always returns an image or throws.
  func render(preview: SnapshotPreviewsCore.Preview, colorScheme: ColorScheme) async throws -> UIImage? {
    window.overrideUserInterfaceStyle = colorScheme == .dark ? .dark : .light
    UIView.setAnimationsEnabled(false)

    let view = AnyView(preview.view().snapshotExpansion(false))
    let controller = view.makeExpandingView(layout: preview.layout, window: window)
    Self.retainedControllers.append(controller)

    // `SnapshotResult` is not Sendable; only its image result leaves the continuation.
    let imageResult: Result<UIImage, Error> = await withCheckedContinuation { continuation in
      view.snapshot(
        layout: preview.layout,
        controller: controller,
        window: window,
        async: false
      ) { result in
        continuation.resume(returning: result.image)
      }
    }
    return try Self.opaque(imageResult.get(), colorScheme: colorScheme)
  }

  /// Draws the image over the opaque system background of the color scheme.
  ///
  /// SnapshotPreviews hosts the preview on a `.clear` view and renders with an alpha
  /// format, so a component preview without its own background (a bare `VStack`) comes
  /// out transparent. Image viewers and GitHub show transparency as white, which turns
  /// dark-mode text into white on white.
  private static func opaque(_ image: UIImage, colorScheme: ColorScheme) -> UIImage {
    let traits = UITraitCollection(userInterfaceStyle: colorScheme == .dark ? .dark : .light)
    let background = UIColor.systemBackground.resolvedColor(with: traits)

    let format = UIGraphicsImageRendererFormat()
    format.scale = image.scale
    format.opaque = true

    let bounds = CGRect(origin: .zero, size: image.size)
    return UIGraphicsImageRenderer(size: image.size, format: format).image { context in
      background.setFill()
      context.fill(bounds)
      image.draw(in: bounds)
    }
  }
}
#endif
