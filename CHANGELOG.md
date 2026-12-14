# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

## [0.1.1] - 2026-12-14

### Changed
- Localized the entire UI, tooltips, right-click menu, error messages, and showcase screenshots to English (`Brew`, `Profiles`, `Live`).
- Migrated Homebrew Cask to dedicated [`PPACI/homebrew-tap`](https://github.com/PPACI/homebrew-tap) (`brew install --cask ppaci/tap/aidenbar`).

## [0.1.0] - 2026-12-14

### Added
- Homebrew Cask (`Casks/aidenbar.rb`) and universal (`arm64` + `x86_64`) release packaging (`scripts/bundle-app.sh --universal --zip`) so users can install `AidenBar.app` via `brew tap PPACI/aiden-bar https://github.com/PPACI/aiden-bar && brew install --cask PPACI/aiden-bar/aidenbar`.
- Built-in headless Retina 2× showcase & 16:9 social-card renderer (`--render-showcase`, `--render-twitter`) rendering the compiled SwiftUI views with realistic anonymized demo data (`docs/screenshots/showcase.png` embedded in `README.md`).
- Full **Variation F (Fellow Round Rainbow × macOS Liquid Glass × Grafana)** SwiftUI menu bar UI:
  - Interactive circular Fellow OLED dial with full-spectrum rainbow gradient ring (`150–1500 ml`), pill volume presets, live hardware safety icons with instant hover tooltips, and remote Instant Brew start.
  - Borderless floating `NSPanel` (`FloatingGlassPanel`) backed by native macOS 26+ Liquid Glass (`.glassEffect`) with `.ultraThinMaterial` fallback on macOS 14–15, plus native right-click menu (`Actualiser`, `Déconnexion`, `Quitter`).
  - Inline brew profile viewer, creator, duplicator, and editor with real-time luminous rainbow step-down temperature curve and Fellow API validation.
  - Grafana-inspired live 2-second monitoring screen (`Température` phase ribbon + rainbow glow trace, `Activité` dual glowing heater/pump step-area traces, synchronized hover crosshair + tooltip) polling strictly while the `Direct` tab is open with in-memory rolling buffer only.
  - Standalone `.app` bundler (`scripts/bundle-app.sh`, `LSUIElement = true`), compilable via Apple Command Line Tools without Xcode.
- Swift Package (`AidenCore` + `AidenBar`) targeting macOS 14+ with zero third-party dependencies.
- `FellowAPIClient` implementing Fellow Cloud API v2 authentication (including expired-Bearer `POST /auth/refresh-token`), resilient decoding of nullable pulse fields (`Light Roast`, `Medium Roast`, `Cold Brew`), device telemetry, profile CRUD, schedule management, and safety-checked remote Instant Brew start.
- `KeychainSessionStore` persisting only JWT/refresh tokens in the macOS Keychain (never passwords).
- 5-suite `AidenCoreSelfTest` covering realistic Fellow API v2 fixtures, nullable profiles, validation, remote-start safety checks, and `URLProtocol` HTTP client tests (login, 401 refresh, startBrew).
- Public Fellow API v2 reference notes (`docs/fellow-api-v2.md`).
