//
//  PreviewShotRenderer.swift
//  PreviewShots
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(iOS) || os(macOS)
import SnapshotPreviewsCore
import SwiftUI

/// Finds the `#Preview`s compiled into the test bundle and renders them to PNG.
///
/// Rendering is delegated to the platform's `ColorSchemeRenderingStrategy`; this type
/// owns discovery, numbering, file naming and PNG encoding. Writing files and reporting
/// failures is left to the caller, usually `PreviewShotsTestCase`.
@MainActor
public final class PreviewShotRenderer {
  /// Created on first render, so building a renderer opens no window.
  private lazy var strategy = ColorSchemeRenderingStrategy()

  /// Every preview in the test bundle. Scanning the binary is slow, so it runs once.
  public private(set) lazy var allPreviews: [PreviewType] = FindPreviews.findPreviews(
    included: nil,
    excluded: nil
  )

  public init() {}

  /// The selected previews, numbered within their source file and sorted by file and index.
  public func findPreviews(_ selection: SnapshotSelection) -> [DiscoveredPreview] {
    guard selection != .none else {
      return []
    }

    let selected = allPreviews.filter { selection.includes(fileID: $0.fileID) }
    return PreviewNumbering
      .numberedByFile(
        selected,
        fileKey: { $0.fileID ?? ScreenshotFileName.unknownSource },
        line: \.line
      )
      .map { DiscoveredPreview(preview: $0.item, indexInFile: $0.indexInFile) }
  }

  /// Renders one preview in one color scheme.
  ///
  /// - Returns: `nil` when the preview has nothing to draw on this platform, for example
  ///   an iOS-only view whose macOS body is an empty placeholder. Skip it rather than fail.
  /// - Throws: Rendering errors from SnapshotPreviews, or `PreviewShotsError`.
  public func render(
    _ discovered: DiscoveredPreview,
    colorScheme: ColorScheme
  ) async throws -> RenderedScreenshot? {
    // A `#Preview` always holds exactly one preview. Legacy `PreviewProvider` types may
    // hold several; only the first is rendered.
    guard let preview = discovered.preview.previews.first,
          let image = try await strategy.render(preview: preview, colorScheme: colorScheme) else {
      return nil
    }

    let fileName = ScreenshotFileName.make(
      fileID: discovered.preview.fileID,
      displayName: preview.displayName,
      indexInFile: discovered.indexInFile,
      colorScheme: colorScheme
    )
    guard let pngData = PNGEncoding.pngData(from: image) else {
      throw PreviewShotsError.pngEncodingFailed(fileName: fileName)
    }
    return RenderedScreenshot(fileName: fileName, pngData: pngData)
  }
}
#endif
