# AidenBar

Native macOS menu bar app (SwiftUI, macOS 14+, native macOS 26+ Liquid Glass) to monitor and control a **Fellow Aiden** precision coffee maker directly via the Fellow Cloud API v2.

![AidenBar showcase — Infuser, Profils, and Direct tabs](docs/screenshots/showcase.png)

## Install (Homebrew)

Prebuilt universal binary (`arm64` + `x86_64`, macOS 14+):

```bash
brew install --cask ppaci/tap/aidenbar
```

On Homebrew 7+, tap & trust the cask first if prompted:

```bash
brew tap ppaci/tap
brew trust --cask ppaci/tap/aidenbar
brew install --cask ppaci/tap/aidenbar
```

Because AidenBar is ad-hoc signed (not Apple-notarized), if macOS Gatekeeper blocks the first launch, run:

```bash
xattr -dr com.apple.quarantine /Applications/AidenBar.app
```

## Features
- **Remote Instant Brew**: pick any brew profile, dial water volume (`150–1500 ml`) on the rainbow OLED wheel with live coffee weight, check hardware safety sensors (basket, lid, water tank), and start brewing remotely (`firmware >= 1.5.16`).
- **Visual Profile Editor**: view, create, duplicate, edit, and delete custom brew profiles with a live step-down thermal curve and client-side validation matching Fellow's API rules.
- **Live Brew Telemetry**: Grafana-inspired temperature, phase, heater, and pump charts polled every **2 seconds** strictly while the `Direct` tab is open (in-memory rolling buffer, no disk history, zero background traffic when closed).
- **Native macOS Menu Bar**: borderless Liquid Glass floating panel (`.glassEffect` on macOS 26+, `.ultraThinMaterial` fallback on macOS 14–15) plus right-click menu (`Actualiser`, `Déconnexion`, `Quitter`).
- **Local-only Security**: talks directly from your Mac to Fellow's API with no intermediate server. Passwords are never persisted; session tokens live in the macOS Keychain.

## Build, test & package from source (no Xcode required)

Only Apple Command Line Tools (`swift` 6+) are needed:

```bash
swift build
swift run AidenCoreSelfTest
./scripts/bundle-app.sh
open dist/AidenBar.app
```

Build a universal release archive (`arm64` + `x86_64`) with SHA-256:

```bash
./scripts/bundle-app.sh --universal --zip
```

Regenerate Retina 2× showcase screenshots from the compiled SwiftUI views (demo data, zero network calls):

```bash
swift run AidenBar --render-showcase docs/screenshots
```

## Documentation
- [Fellow API v2 notes](docs/fellow-api-v2.md)
- [Changelog](CHANGELOG.md)
