//
//  PreviewShotsConfigurationTests.swift
//  PreviewShotsTests
//
//  Created by Baye Wayly on 2026/12/17.
//

import Foundation
import Testing
@testable import PreviewShots

@Suite("PreviewShotsConfiguration")
struct PreviewShotsConfigurationTests {
  @Test("An empty environment renders nothing, writes nowhere and uses light and dark")
  func emptyEnvironment() {
    let configuration = PreviewShotsConfiguration(environment: [:])

    #expect(
      configuration == PreviewShotsConfiguration(selection: .none, outputDirectory: nil, colorSchemes: [.light, .dark]),
      "unexpected defaults \(configuration)"
    )
  }

  @Test("Both variables are read from the environment")
  func readsVariables() {
    let configuration = PreviewShotsConfiguration(environment: [
      "SNAPSHOT_FILES": "App/HomeScreen.swift",
      "SNAPSHOT_OUTPUT_DIR": "/tmp/shots",
    ])

    #expect(configuration.selection == .files(["HomeScreen.swift"]), "selection should come from SNAPSHOT_FILES")
    #expect(
      configuration.outputDirectory == URL(fileURLWithPath: "/tmp/shots", isDirectory: true),
      "output directory should come from SNAPSHOT_OUTPUT_DIR"
    )
  }

  @Test("An empty output directory means attachments only")
  func emptyOutputDirectory() {
    let configuration = PreviewShotsConfiguration(environment: ["SNAPSHOT_OUTPUT_DIR": ""])

    #expect(configuration.outputDirectory == nil, "an empty path should not become a directory")
  }
}
