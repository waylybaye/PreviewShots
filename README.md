# PreviewShots

Render your SwiftUI `#Preview`s to PNG files from the command line, in light and dark mode,
on the iOS Simulator and on native macOS. Useful for agents and headless workflows that need
to look at a view without Xcode's canvas, and for CI jobs that post screenshots of the
previews a pull request touched.

PreviewShots builds on [SnapshotPreviews](https://github.com/getsentry/SnapshotPreviews) to find
the previews compiled into your app, and adds:

- **Light and dark** screenshots of every preview, with an opaque background, so dark mode is
  never white text on a transparent (white) image.
- **Stable names**: `<SourceFile>[_<displayName>]_<index>_<light|dark>.png`. The index counts
  previews within their source file by line, so two unnamed `#Preview`s in one file never
  overwrite each other.
- **Device-sized canvases**: scroll views are not expanded to their full content height.
- **macOS windows that look real**: previews with a navigation title or toolbar are captured
  with the window chrome, in the focused appearance, including Liquid Glass on macOS 26. On a
  machine without a GUI session it falls back to an offscreen render.

## Requirements

- iOS 17 or macOS 14 and later, Swift 6 toolchain. Developed with Xcode 27.
- A unit test target whose host application is your app, so the app's previews are linked in.

## Installation

Add the package and link **only `PreviewShotsTesting`, only to the test target**:

```swift
.package(url: "https://github.com/waylybaye/PreviewShots", from: "0.1.0")
```

Never link either product into the app itself: the macOS renderer calls private AppKit
selectors to draw an offscreen window as focused.

Then add one file to the test target:

```swift
import PreviewShotsTesting

final class ScreenshotsTests: PreviewShotsTestCase {}
```

## Usage

`xcodebuild` passes environment variables to the test process only with the `TEST_RUNNER_`
prefix:

```sh
TEST_RUNNER_SNAPSHOT_FILES="App/Screens/HomeScreen.swift App/Screens/SettingsScreen.swift" \
TEST_RUNNER_SNAPSHOT_OUTPUT_DIR="$PWD/screenshots" \
xcodebuild test \
  -project MyApp.xcodeproj -scheme MyApp \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro' \
  -only-testing:ScreenshotsTests/ScreenshotsTests \
  -parallel-testing-enabled NO
```

Use `-destination 'platform=macOS'` for macOS screenshots. Turning parallel testing off keeps
`xcodebuild` from cloning the simulator, which only costs time here.

| Variable | Meaning |
|---|---|
| `SNAPSHOT_FILES` | Source files whose previews to render, separated by whitespace. Paths are fine; only the file name is compared, and `.swift` may be omitted. `*` renders every preview. When unset, nothing is rendered, so running the whole test bundle stays fast. |
| `SNAPSHOT_OUTPUT_DIR` | Directory to write the PNG files to. When unset, screenshots are only attached to the test result. |

Every screenshot is attached to the xcresult either way. A preview that has nothing to draw
on the current platform (an iOS-only view whose macOS body is empty) is skipped, not failed.

### Customizing

Override `configuration` to pin the selection or the color schemes:

```swift
final class ScreenshotsTests: PreviewShotsTestCase {
  override var configuration: PreviewShotsConfiguration {
    var configuration = super.configuration
    configuration.colorSchemes = [.dark]
    return configuration
  }
}
```

`PreviewShotRenderer` can also be used directly to discover and render previews.

### macOS builds without code signing

With `CODE_SIGNING_ALLOWED=NO`, the `PreviewsSupport.framework` that SnapshotPreviews ships
loses its signature when copied, and macOS refuses to load it. Re-sign it ad hoc after
`build-for-testing` (the simulator does not check):

```sh
find "$DERIVED_DATA/Build/Products/Debug" -name PreviewsSupport.framework \
  -exec codesign --force --sign - {} \;
```

## Known limitations

- **Private API on macOS.** The focused window appearance and the Liquid Glass adjustments
  rely on private AppKit selectors and view class names. If a future macOS changes them,
  screenshots fall back to the inactive look; nothing crashes. Window server captures use
  `CGWindowListCreateImage`, looked up at run time because it is obsoleted in the macOS 15 SDK.
- **`NavigationView` on macOS** turns into a split view whose sidebar material cannot be
  captured offscreen. Use `NavigationStack` in previews.
- **Rendered views stay alive** until the test process exits. Releasing preview content on
  iOS 18 and macOS 15 can abort the process: an isolated `deinit` of a `@MainActor` class runs
  through the back-deployed `swift_task_deinitOnExecutorMainActorBackDeploy`. Work started by a
  preview's `.task` is not cancelled either; if it later creates and releases `@MainActor`
  objects, the same crash can still happen after the test has passed. Keep previews free of
  such work.
- **Legacy `PreviewProvider`s** carry no source file, so only `*` selects them. Only their
  first preview is rendered, named with the `Unknown` prefix.

## License

MIT. Portions of the rendering strategies are adapted from SnapshotPreviews by Emerge Tools,
also MIT; see [LICENSE](LICENSE).
