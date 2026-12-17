//
//  PreviewNumbering.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

/// Numbers previews within their source file, in source order.
///
/// Every `#Preview` macro reports `Preview.index == 0`, because SnapshotPreviews wraps each
/// macro in its own single-element list. Two unnamed previews in one file would then
/// produce the same screenshot name and overwrite each other, so the index is derived
/// from the source line instead.
enum PreviewNumbering {
  /// Groups `items` by source file and numbers each group from 0 by ascending line.
  ///
  /// Items without a line (legacy `PreviewProvider` types) keep their discovery order.
  /// The result is sorted by file key, then index, so repeated runs list previews
  /// in the same order.
  static func numberedByFile<Item>(
    _ items: [Item],
    fileKey: (Item) -> String,
    line: (Item) -> Int?
  ) -> [(item: Item, indexInFile: Int)] {
    let groups = Dictionary(grouping: items.enumerated()) { fileKey($0.element) }

    return groups.keys.sorted().flatMap { key in
      groups[key, default: []]
        .sorted { (line($0.element) ?? 0, $0.offset) < (line($1.element) ?? 0, $1.offset) }
        .enumerated()
        .map { (item: $0.element.element, indexInFile: $0.offset) }
    }
  }
}
