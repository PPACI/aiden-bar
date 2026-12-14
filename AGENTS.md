# AidenBar agent rules

- Pure Swift / SwiftUI (macOS 14+), zero third-party dependencies unless explicitly approved.
- CLT-only build compatibility (no full Xcode required): use `ObservableObject` / `@StateObject` / `@ObservedObject` in SwiftUI views rather than SwiftUI `@State` macro (whose `SwiftUIMacros` plugin is absent from Command Line Tools).
- Keep secrets, personal device IDs, serial numbers, MAC addresses, and tokens out of tracked files and logs.
- Never persist user passwords; store only session tokens in macOS Keychain.
- Poll live telemetry every 2 seconds strictly while the monitoring view is visible; stop immediately on dismiss and never write telemetry history to disk.
- Update `CHANGELOG.md` (`## [Unreleased]`) in the same change for every user-facing feature or notable fix.
- Verification command: `swift build && swift run AidenCoreSelfTest`
