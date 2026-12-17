//
//  WindowServerCapture.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(macOS)
import AppKit

/// Captures a window as the window server composited it.
///
/// Compared with an offscreen `render(in:)`, this returns the pixels the system really
/// drew: Liquid Glass, the title bar scroll pocket under `.fullSizeContentView`, and the
/// `CAPortalLayer`s that glass uses to present content. `render(in:)` supports neither of
/// the last two and drops that content entirely.
@MainActor
enum WindowServerCapture {
  /// - Returns: `nil` when the window was not composited (no GUI session), or when the
  ///   screen is @1x and the capture would be blurrier than an offscreen render.
  static func image(of window: NSWindow) -> NSImage? {
    guard let cgImage = windowListCreateImage?(
      .null,
      CGWindowListOption.optionIncludingWindow.rawValue,
      CGWindowID(window.windowNumber),
      CGWindowImageOption([.boundsIgnoreFraming, .bestResolution]).rawValue
    )?.takeRetainedValue() else {
      return nil
    }
    // CI runners often use an @1x virtual display.
    guard CGFloat(cgImage.width) >= window.frame.width * 2 else {
      return nil
    }
    return NSImage(cgImage: cgImage, size: window.frame.size)
  }

  /// The C signature of `CGWindowListCreateImage`; both option arguments are `uint32_t` masks.
  private typealias WindowListCreateImage = @convention(c) (
    CGRect, UInt32, CGWindowID, UInt32
  ) -> Unmanaged<CGImage>?

  /// `CGWindowListCreateImage`, looked up at run time.
  ///
  /// The function is obsoleted in the macOS 15 SDK, so it no longer compiles once a target
  /// deploys to macOS 15 or later, but the symbol is still in CoreGraphics. Capturing the
  /// process's own windows through it needs no Screen Recording permission. ScreenCaptureKit
  /// does need it, even for the process's own windows, and an unsigned test runner on CI
  /// cannot get a stable TCC grant. If the symbol ever disappears, this is `nil`,
  /// `image(of:)` returns `nil` and rendering falls back to the offscreen path.
  private static let windowListCreateImage: WindowListCreateImage? = {
    // -2 is RTLD_DEFAULT: search every loaded image in the default order.
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else {
      return nil
    }
    return unsafeBitCast(symbol, to: WindowListCreateImage.self)
  }()
}
#endif
