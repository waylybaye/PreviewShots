//
//  PreviewShotsTestCase.swift
//  PreviewShotsTesting
//
//  Created by Baye Wayly on 2026/12/17.
//

#if os(iOS) || os(macOS)
import Foundation
import PreviewShots
import SwiftUI
import XCTest

/// Renders the `#Preview`s selected by `SNAPSHOT_FILES` to PNG, in light and dark.
///
/// Subclass it in a unit test target hosted by your app:
///
/// ```swift
/// import PreviewShotsTesting
///
/// final class ScreenshotsTests: PreviewShotsTestCase {}
/// ```
///
/// Every screenshot is attached to the test result. When `SNAPSHOT_OUTPUT_DIR` is set, it is
/// also written there, so scripts and CI can collect PNG files without parsing the xcresult.
/// Pass both variables through `xcodebuild` with the `TEST_RUNNER_` prefix.
@MainActor
open class PreviewShotsTestCase: XCTestCase {
  public let renderer = PreviewShotRenderer()

  /// The run configuration. Read from the environment by default; override to pin it.
  open var configuration: PreviewShotsConfiguration {
    PreviewShotsConfiguration(environment: ProcessInfo.processInfo.environment)
  }

  open func testScreenshots() async throws {
    // XCTest also runs this base class itself; render only in subclasses so every
    // screenshot is produced once.
    guard type(of: self) != PreviewShotsTestCase.self else {
      return
    }

    let configuration = configuration
    guard configuration.selection != .none else {
      print("PreviewShots: \(PreviewShotsConfiguration.filesVariable) is not set, rendering nothing")
      return
    }

    XCTAssertFalse(
      renderer.allPreviews.isEmpty,
      "No #Preview found in the test bundle. Host this test target in the app so the previews are linked in."
    )

    let previews = renderer.findPreviews(configuration.selection)
    guard !previews.isEmpty else {
      let available = Set(renderer.allPreviews.compactMap(\.fileID)).sorted()
      print("PreviewShots: no previews match \(configuration.selection). Files with previews: \(available)")
      return
    }
    print("PreviewShots: rendering \(previews.count) previews")

    var renderedCount = 0
    for discovered in previews {
      for colorScheme in configuration.colorSchemes {
        do {
          if try await renderAndSave(discovered, colorScheme: colorScheme, to: configuration.outputDirectory) {
            renderedCount += 1
          } else {
            print("PreviewShots: skipped \(discovered.label) (\(colorScheme)), nothing to draw on this platform")
          }
        } catch {
          XCTFail("Rendering \(discovered.label) (\(colorScheme)) failed: \(error)")
        }
      }
    }

    print("PreviewShots: generated \(renderedCount) screenshots")
  }

  /// Renders one screenshot, attaches it and writes it to `outputDirectory` when given.
  /// - Returns: `false` when the preview has nothing to draw on this platform.
  @discardableResult
  open func renderAndSave(
    _ discovered: DiscoveredPreview,
    colorScheme: ColorScheme,
    to outputDirectory: URL?
  ) async throws -> Bool {
    guard let screenshot = try await renderer.render(discovered, colorScheme: colorScheme) else {
      return false
    }

    let attachment = XCTAttachment(
      uniformTypeIdentifier: "public.png",
      name: screenshot.fileName,
      payload: screenshot.pngData,
      userInfo: nil
    )
    attachment.lifetime = .keepAlways
    add(attachment)

    if let outputDirectory {
      try FileManager.default.createDirectory(at: outputDirectory, withIntermediateDirectories: true)
      try screenshot.pngData.write(to: outputDirectory.appendingPathComponent(screenshot.fileName))
    }

    print("PreviewShots: generated \(screenshot.fileName)")
    return true
  }
}
#endif
