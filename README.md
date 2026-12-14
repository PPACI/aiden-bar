# AidenBar

Native macOS menu bar app (SwiftUI, macOS 14+) to monitor and control a **Fellow Aiden** precision coffee maker directly via the Fellow Cloud API v2.

## Features
- **Remote Brew**: pick any brew profile and water volume (`150–1500 ml`), check live hardware safety sensors (lid, basket, carafe, water), and trigger Instant Brew (`firmware >= 1.5.16`).
- **Profile Manager**: view, create, edit, and delete custom brew profiles with client-side validation matching Fellow's API rules.
- **Live Sensor Monitor**: polls every **2 seconds** strictly while the monitoring screen is open (in-memory rolling chart, no disk history, zero background traffic when closed).
- **Local-only Security**: communicates directly from your Mac to Fellow's API with no intermediate server. Passwords are never persisted; session tokens are stored in the macOS Keychain.

## Build, test & package (no Xcode required)

Only Apple Command Line Tools (`swift` 6+) are needed:

```bash
swift build
swift run AidenCoreSelfTest
./scripts/bundle-app.sh
open dist/AidenBar.app
```

## Documentation
- [Fellow API v2 notes](docs/fellow-api-v2.md)
- [Changelog](CHANGELOG.md)
