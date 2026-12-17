//
//  SnapshotSelection.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

/// Which previews a run should render, parsed from the `SNAPSHOT_FILES` environment variable.
///
/// - Unset or blank: render nothing. A plain test run of the whole bundle stays fast and
///   writes no files.
/// - `*`: render every preview in the test bundle.
/// - Anything else: a whitespace-separated list of source files. Paths are allowed; only
///   the file name is compared, because a preview only knows its `#fileID`
///   (`Module/File.swift`), not its path. The `.swift` extension may be omitted.
public enum SnapshotSelection: Equatable, Sendable {
  case none
  case all
  /// Source file names, each normalized to `Name.swift`.
  case files(Set<String>)

  /// The token that selects every preview.
  public static let allToken = "*"

  /// Parses the value of `SNAPSHOT_FILES`.
  public init(environmentValue: String?) {
    let tokens = (environmentValue ?? "")
      .split(whereSeparator: \.isWhitespace)
      .map(String.init)

    if tokens.isEmpty {
      self = .none
    } else if tokens.contains(Self.allToken) {
      self = .all
    } else {
      self = .files(Set(tokens.map(SourceFileName.normalized)))
    }
  }

  /// Whether a preview declared in the file with this `#fileID` is selected.
  public func includes(fileID: String?) -> Bool {
    switch self {
    case .none:
      return false
    case .all:
      return true
    case .files(let fileNames):
      guard let fileID else {
        return false
      }
      return fileNames.contains(SourceFileName.normalized(fileID))
    }
  }
}
