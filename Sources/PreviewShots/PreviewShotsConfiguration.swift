//
//  PreviewShotsConfiguration.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

import Foundation
import SwiftUI

/// What a screenshot run renders and where it writes, read from the environment.
///
/// `xcodebuild` forwards a variable into the test process only with the
/// `TEST_RUNNER_` prefix, so pass `TEST_RUNNER_SNAPSHOT_FILES=...` on the command line.
public struct PreviewShotsConfiguration: Equatable, Sendable {
  /// Environment variable that selects the source files to render.
  public static let filesVariable = "SNAPSHOT_FILES"
  /// Environment variable with the directory to write PNG files to.
  public static let outputDirectoryVariable = "SNAPSHOT_OUTPUT_DIR"

  public var selection: SnapshotSelection
  /// Where to write PNG files. `nil` keeps screenshots as test attachments only.
  public var outputDirectory: URL?
  /// Every selected preview is rendered once per color scheme.
  public var colorSchemes: [ColorScheme]

  public init(
    selection: SnapshotSelection,
    outputDirectory: URL? = nil,
    colorSchemes: [ColorScheme] = [.light, .dark]
  ) {
    self.selection = selection
    self.outputDirectory = outputDirectory
    self.colorSchemes = colorSchemes
  }

  public init(environment: [String: String]) {
    let outputPath = environment[Self.outputDirectoryVariable] ?? ""
    self.init(
      selection: SnapshotSelection(environmentValue: environment[Self.filesVariable]),
      outputDirectory: outputPath.isEmpty ? nil : URL(fileURLWithPath: outputPath, isDirectory: true)
    )
  }
}
