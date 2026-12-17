//
//  DiscoveredPreview.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

import SnapshotPreviewsCore

/// A preview found in the test bundle, with its position in its source file.
public struct DiscoveredPreview {
  public let preview: PreviewType
  /// 0-based position among the previews of the same source file, by source line.
  public let indexInFile: Int

  /// Short label for logs and failure messages, such as `MyApp/HomeScreen.swift#1`.
  public var label: String {
    "\(preview.fileID ?? preview.typeName)#\(indexInFile)"
  }
}
