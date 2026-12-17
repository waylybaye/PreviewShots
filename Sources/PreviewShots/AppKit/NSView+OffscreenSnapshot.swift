//
//  NSView+OffscreenSnapshot.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(macOS)
import AppKit
import SwiftUI

extension NSView {
  /// Renders the view's presentation layer into an opaque image.
  ///
  /// Captures more of SwiftUI's layer content than `cacheDisplay`, including approximate
  /// materials. Materials composited by the window server, such as `NSVisualEffectView`,
  /// are still missing (Liquid Glass is handled by `LiquidGlassOffscreenAdjustment`).
  /// A deprecated `NavigationView` becomes a split view sidebar on macOS and renders blank;
  /// use `NavigationStack` in previews.
  ///
  /// - Parameter backgroundColor: Fills transparent areas. A headless CI session draws no
  ///   window background layer, and without a fill dark mode would come out as white text
  ///   on a white image.
  func offscreenSnapshot(backgroundColor: CGColor) -> NSImage? {
    // CI runners often use an @1x virtual display; render at least @2x for crisp text.
    let scale = max(window?.backingScaleFactor ?? 1, 2)
    let width = Int(bounds.size.width * scale)
    let height = Int(bounds.size.height * scale)
    guard width > 0, height > 0,
          let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: width * 4,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
          ) else {
      return nil
    }

    context.setFillColor(backgroundColor)
    context.fill(CGRect(x: 0, y: 0, width: CGFloat(width), height: CGFloat(height)))
    // CGContext has its origin at the bottom left. A flipped view (NSHostingView) lays out
    // top-down and needs the Y axis flipped; a non-flipped one (the window's NSThemeFrame)
    // already matches and would come out upside down.
    if isFlipped {
      context.translateBy(x: 0, y: CGFloat(height))
      context.scaleBy(x: scale, y: -scale)
    } else {
      context.scaleBy(x: scale, y: scale)
    }
    (layer?.presentation() ?? layer)?.render(in: context)

    guard let cgImage = context.makeImage() else {
      return nil
    }
    return NSImage(cgImage: cgImage, size: bounds.size)
  }
}

extension ColorScheme {
  /// The system window background color resolved for this color scheme.
  var windowBackgroundColor: CGColor {
    let appearanceName: NSAppearance.Name = self == .dark ? .darkAqua : .aqua
    var resolved = CGColor(gray: self == .dark ? 0 : 1, alpha: 1)
    NSAppearance(named: appearanceName)?.performAsCurrentDrawingAppearance {
      resolved = NSColor.windowBackgroundColor.cgColor
    }
    return resolved
  }
}
#endif
