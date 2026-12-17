//
//  SourceFileNameTests.swift
//  PreviewShotsTests
//
//  Created by Baye Wayly on 2026/12/17.
//

import Testing
@testable import PreviewShots

@Suite("SourceFileName")
struct SourceFileNameTests {
  @Test(
    "Paths, fileIDs and bare names normalize to the same file name",
    arguments: ["App/Screens/HomeScreen.swift", "MyApp/HomeScreen.swift", "HomeScreen.swift", "HomeScreen"]
  )
  func normalized(input: String) {
    #expect(SourceFileName.normalized(input) == "HomeScreen.swift", "\(input) should normalize to HomeScreen.swift")
  }

  @Test("The stem drops only the trailing .swift extension")
  func stem() {
    #expect(SourceFileName.stem("MyApp/HomeScreen.swift") == "HomeScreen", "stem should drop the extension")
    #expect(SourceFileName.stem("MyApp/Model.swiftui.swift") == "Model.swiftui", "only the last .swift is dropped")
  }
}
