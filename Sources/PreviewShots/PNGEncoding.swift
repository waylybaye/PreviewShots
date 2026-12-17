//
//  PNGEncoding.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

import Foundation

// Kept internal on purpose: apps commonly declare their own `PlatformImage`,
// and a public one here would make that name ambiguous in their test targets.
#if os(iOS)
import UIKit
typealias PlatformImage = UIImage
#elseif os(macOS)
import AppKit
typealias PlatformImage = NSImage
#endif

#if os(iOS) || os(macOS)
enum PNGEncoding {
  static func pngData(from image: PlatformImage) -> Data? {
#if os(iOS)
    return image.pngData()
#else
    guard let tiffData = image.tiffRepresentation,
          let bitmap = NSBitmapImageRep(data: tiffData) else {
      return nil
    }
    return bitmap.representation(using: .png, properties: [:])
#endif
  }
}
#endif
