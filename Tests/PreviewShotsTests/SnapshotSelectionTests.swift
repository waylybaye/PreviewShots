//
//  SnapshotSelectionTests.swift
//  PreviewShotsTests
//
//  Created by Baye Wayly on 2026/12/17.
//

import Testing
@testable import PreviewShots

@Suite("SnapshotSelection")
struct SnapshotSelectionTests {
  @Test("An unset or blank SNAPSHOT_FILES selects nothing", arguments: [nil, "", "   ", "\n\t"])
  func unsetOrBlankSelectsNothing(value: String?) {
    #expect(SnapshotSelection(environmentValue: value) == .none, "blank value should select nothing")
  }

  @Test("A star selects every preview", arguments: ["*", " * ", "A.swift * B.swift"])
  func starSelectsAll(value: String) {
    #expect(SnapshotSelection(environmentValue: value) == .all, "a * token should select all")
  }

  @Test("File lists are split on any whitespace and normalized to file names")
  func filesAreNormalized() {
    let selection = SnapshotSelection(
      environmentValue: "App/Screens/HomeScreen.swift  SettingsScreen\nMyApp/Detail.swift"
    )

    #expect(
      selection == .files(["HomeScreen.swift", "SettingsScreen.swift", "Detail.swift"]),
      "paths and bare names should reduce to File.swift"
    )
  }

  @Test("A file list includes previews only from exactly those files")
  func fileListMatchesExactNames() {
    let selection = SnapshotSelection(environmentValue: "App/Components/LEDBarChartView.swift")

    #expect(selection.includes(fileID: "MyApp/LEDBarChartView.swift"), "the listed file should match")
    #expect(!selection.includes(fileID: "MyApp/BarChartView.swift"), "a name suffix must not match")
    #expect(!selection.includes(fileID: "MyApp/LEDBarChartView2.swift"), "a longer name must not match")
    #expect(!selection.includes(fileID: nil), "a preview without fileID must not match a file list")
  }

  @Test("None includes nothing and all includes everything")
  func noneAndAll() {
    #expect(!SnapshotSelection.none.includes(fileID: "MyApp/HomeScreen.swift"), "none should include nothing")
    #expect(SnapshotSelection.all.includes(fileID: "MyApp/HomeScreen.swift"), "all should include any file")
    #expect(SnapshotSelection.all.includes(fileID: nil), "all should include previews without fileID")
  }
}
