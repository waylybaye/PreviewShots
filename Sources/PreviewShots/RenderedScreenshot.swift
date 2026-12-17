//
//  RenderedScreenshot.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

import Foundation

/// One preview rendered in one color scheme.
public struct RenderedScreenshot: Sendable {
  /// File name such as `HomeScreen_0_dark.png`; see `ScreenshotFileName` for the format.
  public let fileName: String
  public let pngData: Data
}

public enum PreviewShotsError: Error, CustomStringConvertible {
  /// The rendered image could not be encoded as PNG.
  case pngEncodingFailed(fileName: String)

  public var description: String {
    switch self {
    case .pngEncodingFailed(let fileName):
      return "Could not encode \(fileName) as PNG"
    }
  }
}
