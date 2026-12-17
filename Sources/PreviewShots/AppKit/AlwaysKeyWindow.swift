//
//  AlwaysKeyWindow.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(macOS)
import AppKit

/// An offscreen window that always draws with the focused (key and main) appearance.
///
/// An offscreen window never gets real focus. On macOS 26 even
/// `NSApp.activate(ignoringOtherApps:)` leaves `isKeyWindow` false, so the traffic lights
/// are gray, the title is the inactive gray and a Liquid Glass sidebar loses its raised card.
///
/// AppKit does not read `isKeyWindow` to pick the active look. A separate appearance state
/// machine (`acquireKeyAppearance` / `resignKeyAppearance` / `hasKeyAppearance` and the
/// matching main-window methods) drives it. It normally follows focus, but the two are
/// decoupled: the window server composites whatever layers the app submits. So:
///
/// - `acquireFocusedAppearance()` enters the key and main appearance explicitly;
/// - methods with the same selectors turn `resignKeyAppearance` and `resignMainAppearance`
///   into no-ops, so the event loop cannot revert the state;
/// - `isKeyWindow` and `isMainWindow` also report `true` for the few callers that read
///   them directly, such as SwiftUI's `controlActiveState`.
///
/// These are private AppKit selectors with no public alternative. If a future macOS
/// removes them, `responds(to:)` skips them and the window falls back to the inactive
/// look; it never crashes.
final class AlwaysKeyWindow: NSWindow {
  override var isKeyWindow: Bool { true }
  override var isMainWindow: Bool { true }

  /// Colored traffic lights, a solid title and raised glass.
  func acquireFocusedAppearance() {
    for name in ["acquireMainAppearance", "acquireKeyAppearance"] {
      let selector = NSSelectorFromString(name)
      if responds(to: selector) {
        perform(selector)
      }
    }
  }

  // Same selectors as the private AppKit methods, so Objective-C dispatch lands here
  // and the focused appearance is never resigned.
  @objc func resignKeyAppearance() {}
  @objc func resignMainAppearance() {}
}
#endif
