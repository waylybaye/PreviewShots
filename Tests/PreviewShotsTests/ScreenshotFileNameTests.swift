//
//  ScreenshotFileNameTests.swift
//  PreviewShotsTests
//
//  Created by Baye Wayly on 2026/12/17.
//

import SwiftUI
import Testing
@testable import PreviewShots

@Suite("ScreenshotFileName")
struct ScreenshotFileNameTests {
  @Test("An unnamed preview is named by file, index and color scheme")
  func unnamedPreview() {
    let name = ScreenshotFileName.make(
      fileID: "MyApp/HomeScreen.swift",
      displayName: nil,
      indexInFile: 2,
      colorScheme: .light
    )

    #expect(name == "HomeScreen_2_light.png", "unexpected name \(name)")
  }

  @Test("A display name is inserted and its spaces, slashes and colons become underscores")
  func namedPreview() {
    let name = ScreenshotFileName.make(
      fileID: "MyApp/HomeScreen.swift",
      displayName: "Empty State/iPad: Dark",
      indexInFile: 0,
      colorScheme: .dark
    )

    #expect(name == "HomeScreen_Empty_State_iPad__Dark_0_dark.png", "unexpected name \(name)")
  }

  @Test("Non-ASCII display names and punctuation are kept as they are")
  func nonASCIIDisplayName() {
    let name = ScreenshotFileName.make(
      fileID: "MyApp/ListScreen.swift",
      displayName: "默认（多个条目）, Pressed",
      indexInFile: 1,
      colorScheme: .light
    )

    #expect(name == "ListScreen_默认（多个条目）,_Pressed_1_light.png", "unexpected name \(name)")
  }

  @Test("A preview without fileID uses the Unknown prefix")
  func missingFileID() {
    let name = ScreenshotFileName.make(fileID: nil, displayName: nil, indexInFile: 0, colorScheme: .dark)

    #expect(name == "Unknown_0_dark.png", "unexpected name \(name)")
  }
}
