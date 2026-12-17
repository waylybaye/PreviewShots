//
//  SourceFileName.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

/// Turns paths and `#fileID` values into comparable source file names.
enum SourceFileName {
  static let swiftExtension = ".swift"

  /// The last path component, with `.swift` appended when it has no extension.
  ///
  /// `App/Screens/HomeScreen.swift`, `MyApp/HomeScreen.swift` and `HomeScreen`
  /// all become `HomeScreen.swift`.
  static func normalized(_ pathOrFileID: String) -> String {
    let lastComponent = pathOrFileID.split(separator: "/").last.map(String.init) ?? pathOrFileID
    return lastComponent.hasSuffix(swiftExtension) ? lastComponent : lastComponent + swiftExtension
  }

  /// The file name without its `.swift` extension, used as the screenshot name prefix.
  static func stem(_ pathOrFileID: String) -> String {
    String(normalized(pathOrFileID).dropLast(swiftExtension.count))
  }
}
