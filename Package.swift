// swift-tools-version: 6.0

import PackageDescription

let package = Package(
  name: "PreviewShots",
  platforms: [
    // `#Preview` discovery in SnapshotPreviews needs iOS 17 / macOS 14.
    .iOS(.v17),
    .macOS(.v14),
  ],
  products: [
    // Discovery, rendering and file naming. Link it only into test targets:
    // the macOS renderer calls private AppKit selectors.
    .library(name: "PreviewShots", targets: ["PreviewShots"]),
    // The XCTest base class that app test targets subclass.
    .library(name: "PreviewShotsTesting", targets: ["PreviewShotsTesting"]),
  ],
  dependencies: [
    .package(url: "https://github.com/getsentry/SnapshotPreviews", from: "0.20.0"),
  ],
  targets: [
    .target(
      name: "PreviewShots",
      dependencies: [
        .product(name: "SnapshotPreviewsCore", package: "SnapshotPreviews"),
        // `.snapshotExpansion(false)` only takes effect when SnapshotPreferences
        // is linked into the process that renders the previews.
        .product(
          name: "SnapshotPreferences",
          package: "SnapshotPreviews",
          condition: .when(platforms: [.iOS])
        ),
      ]
    ),
    .target(
      name: "PreviewShotsTesting",
      dependencies: [
        "PreviewShots",
        .product(name: "SnapshotPreviewsCore", package: "SnapshotPreviews"),
      ]
    ),
    .testTarget(
      name: "PreviewShotsTests",
      dependencies: ["PreviewShots"]
    ),
  ]
)
