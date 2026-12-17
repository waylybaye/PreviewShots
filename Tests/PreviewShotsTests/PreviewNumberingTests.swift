//
//  PreviewNumberingTests.swift
//  PreviewShotsTests
//
//  Created by Baye Wayly on 2026/12/17.
//

import Testing
@testable import PreviewShots

@Suite("PreviewNumbering")
struct PreviewNumberingTests {
  /// Stand-in for a discovered preview: a name, its file and its source line.
  struct Item: Equatable {
    let name: String
    let file: String
    let line: Int?
  }

  private func numbered(_ items: [Item]) -> [String] {
    PreviewNumbering
      .numberedByFile(items, fileKey: \.file, line: \.line)
      .map { "\($0.item.name)#\($0.indexInFile)" }
  }

  @Test("Previews are numbered per file by source line, not by discovery order")
  func numbersBySourceLine() {
    let items = [
      Item(name: "home-bottom", file: "Home.swift", line: 90),
      Item(name: "about", file: "About.swift", line: 10),
      Item(name: "home-top", file: "Home.swift", line: 40),
      Item(name: "home-middle", file: "Home.swift", line: 60),
    ]

    #expect(
      numbered(items) == ["about#0", "home-top#0", "home-middle#1", "home-bottom#2"],
      "files should sort by name and previews by line"
    )
  }

  @Test("Previews without a line keep their discovery order")
  func missingLinesKeepDiscoveryOrder() {
    let items = [
      Item(name: "first", file: "Unknown", line: nil),
      Item(name: "second", file: "Unknown", line: nil),
      Item(name: "third", file: "Unknown", line: nil),
    ]

    #expect(numbered(items) == ["first#0", "second#1", "third#2"], "discovery order should break ties")
  }

  @Test("No previews produce no entries")
  func empty() {
    #expect(numbered([]).isEmpty, "empty input should give empty output")
  }
}
