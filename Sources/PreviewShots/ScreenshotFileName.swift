//
//  ScreenshotFileName.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

import SwiftUI

/// Builds the PNG file name of one rendered preview.
///
/// Format: `<SourceFile>[_<displayName>]_<indexInFile>_<light|dark>.png`,
/// for example `HomeScreen_Empty_State_1_dark.png`.
///
/// CI scripts that group screenshots for pull request comments parse this format.
/// Treat it as a public contract: changing it renames every screenshot.
enum ScreenshotFileName {
  /// Name prefix for previews without a `#fileID` (legacy `PreviewProvider` types).
  static let unknownSource = "Unknown"

  static func make(
    fileID: String?,
    displayName: String?,
    indexInFile: Int,
    colorScheme: ColorScheme
  ) -> String {
    var components = [fileID.map(SourceFileName.stem) ?? unknownSource]
    if let displayName {
      components.append(displayName)
    }
    components.append(String(indexInFile))
    components.append(suffix(for: colorScheme))

    let name = components
      .joined(separator: "_")
      .replacingOccurrences(of: " ", with: "_")
      .replacingOccurrences(of: "/", with: "_")
      .replacingOccurrences(of: ":", with: "_")
    return name + ".png"
  }

  static func suffix(for colorScheme: ColorScheme) -> String {
    colorScheme == .dark ? "dark" : "light"
  }
}
