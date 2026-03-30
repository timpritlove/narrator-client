---
name: share-to-sourceror project
overview: Create a multi-platform Apple app (iOS, iPadOS, macOS, visionOS 26+) with a Share Extension that lets users share URLs to a web server via HTTP POST, using XcodeGen for text-based project configuration and pure SwiftUI.
todos:
  - id: scaffold
    content: Create directory structure, .gitignore, and empty Assets.xcassets
    status: completed
  - id: project-yml
    content: Write project.yml with both targets, supportedDestinations, info plists, and extension config
    status: completed
  - id: main-app
    content: Write ShareToSourcerorApp.swift and ContentView.swift (minimal placeholder UI)
    status: completed
  - id: shared-code
    content: Write ServerConfig.swift and ShareService.swift (form-encoded HTTP POST)
    status: completed
  - id: share-extension
    content: Write ShareViewController.swift (platform bridge) and ShareView.swift (SwiftUI share sheet)
    status: completed
  - id: generate-build
    content: Run xcodegen generate and xcodebuild to verify the project compiles
    status: completed
isProject: false
---

# share-to-sourceror

## Project Structure

```
~/src/timpritlove/share-to-sourceror/
├── project.yml                          # XcodeGen project spec (the single source of truth)
├── .gitignore
├── ShareToSourceror/                    # Main app target
│   ├── ShareToSourcerorApp.swift        # @main entry point
│   ├── ContentView.swift                # Placeholder UI (app name + share hint)
│   └── Assets.xcassets/
│       └── AppIcon.appiconset/
│           └── Contents.json
├── ShareExtension/                      # Share extension target
│   ├── ShareViewController.swift        # Platform VC bridging to SwiftUI
│   └── ShareView.swift                  # SwiftUI share sheet (URL field, notes, buttons)
└── Shared/                              # Compiled into both targets
    ├── ServerConfig.swift               # Hardcoded server URL constant
    └── ShareService.swift               # async HTTP POST (form-encoded)
```

## Build System: XcodeGen

All project configuration lives in `project.yml`. The `.xcodeproj` is generated and gitignored.

Workflow:

- `xcodegen generate` produces `ShareToSourceror.xcodeproj`
- `xcodebuild` builds from the command line

## XcodeGen Configuration (project.yml)

Key decisions:

- Use `supportedDestinations: [iOS, macOS, visionOS]` on both targets for a single multi-platform build (iPadOS is covered by iOS)
- Main app target embeds the share extension via a `dependencies` entry with `embed: true`
- Extension's `Info.plist` uses `NSExtensionActivationSupportsWebURLWithMaxCount: 1` as the activation rule (limits to web URLs, max 1 at a time)
- Extension point: `com.apple.share-services`
- Principal class: `$(PRODUCT_MODULE_NAME).ShareViewController`
- Bundle IDs: `com.timpritlove.ShareToSourceror` (app) and `com.timpritlove.ShareToSourceror.ShareExtension` (extension)

## Main App (Minimal)

`ShareToSourcerorApp.swift` - standard `@main App` with a single `WindowGroup`.

`ContentView.swift` - centered VStack showing:

- App name "Share to Sourceror" as a title
- Explanatory text: "Use the Share Sheet in any app to share URLs with Sourceror."
- Styled cleanly with SwiftUI, no interactive elements

## Share Extension

### ShareViewController.swift

Platform bridge using conditional compilation:

- **iOS / visionOS** (`#if canImport(UIKit)`): subclass `UIViewController`, embed `ShareView` via `UIHostingController` as a child VC
- **macOS** (`#else`): subclass `NSViewController`, embed `ShareView` via `NSHostingView`

Responsibilities:

- Extract the shared URL from `extensionContext?.inputItems` via `NSItemProvider.loadItem(forTypeIdentifier:)` using `UTType.url`
- Pass the URL string and a dismiss callback to `ShareView`

### ShareView.swift (pure SwiftUI, cross-platform)

Layout:

- Navigation-bar-style header with "Cancel" (leading) and "Send" (trailing) buttons
- `TextField` for the URL (pre-filled, editable)
- `TextField` for notes (initially empty, optional)
- Send triggers `ShareService.send(url:notes:)`, shows brief activity indicator, then dismisses
- Cancel dismisses immediately
- Basic error handling: if the POST fails, show an inline alert before dismissing

## Shared Code

### ServerConfig.swift

```swift
enum ServerConfig {
    static let endpoint = URL(string: "https://example.com/share")!
}
```

Single place to change the target URL (rebuild required).

### ShareService.swift

```swift
enum ShareService {
    static func send(url: String, notes: String) async throws { ... }
}
```

- Builds a `URLRequest` with method POST to `ServerConfig.endpoint`
- Content-Type: `application/x-www-form-urlencoded`
- Body: `url=<percent-encoded>&notes=<percent-encoded>`
- Uses `URLSession.shared.data(for:)` for the request
- Throws on non-2xx status codes

## Build and Run

```bash
cd ~/src/timpritlove/share-to-sourceror
xcodegen generate
xcodebuild -project ShareToSourceror.xcodeproj -scheme ShareToSourceror -destination 'generic/platform=iOS' build
```

## Notes

- **No App Group needed** for now since the server URL is hardcoded and compiled into both targets. If the URL becomes configurable from the main app later, an App Group will be added.
- **No authentication** for now (can be layered in later).
- **Swift 6 concurrency**: code will use `async/await` and `Sendable` types. The share service is a stateless enum with a static async function, which is concurrency-safe.
- The `.gitignore` will exclude `*.xcodeproj`, `build/`, `DerivedData/`, and `.DS_Store`.

