# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Changed
- Replaced `MenuBarExtra` / `NSPopover` with a borderless floating `NSPanel` (`FloatingGlassPanel`) backed directly by native macOS 26+ Liquid Glass (`.glassEffect(.regular.tint(...))` on the outer panel and `.glassEffect(.clear)` on inner cards/pills) plus native **right-click menu** (`Status`, `Actualiser`, `Déconnexion`, `Quitter`).
- Replaced sensor text pills with bare flat Fellow geometric vector icons (`SensorIcons.swift`: green cone / blue 3-stream flat basket, sealed/hinged lid, water droplet) visually separated from clickable pills, with instant `.onHover` tooltips.
- Streamlined UI microcopy across all screens (100 % minimalist French, removed reassuring/dev copy and Shadow Sparkline clutter, added `.help(...)` tooltips on errors, truncated titles, and controls).
- Switched pulse temperature steppers to a fixed 2-column grid with non-wrapping numeric values (`lineLimit(1)` + `fixedSize`) and lightened Liquid Glass card tints for authentic translucency.

### Fixed
- Resilient decoding of nullable pulse fields (`ssPulsesNumber`, `ssPulsesInterval`, `ssPulseTemperatures`, `batchPulses*`) returned by Fellow `Light Roast`, `Medium Roast`, and `Cold Brew` profiles.
- Expanded `AidenCoreSelfTest` with realistic Fellow API v2 fixtures (all 4 profile archetypes) and `URLProtocol` HTTP client tests covering login, expired-Bearer `401` token refresh, and safety-checked `startBrew`.

### Added
- Built-in headless Retina 2× showcase & 16:9 social-card renderer (`--render-showcase`, `--render-twitter`) rendering the compiled SwiftUI views with realistic anonymized demo data (`docs/screenshots/showcase.png` embedded in `README.md`).
- Full **Variation F (Fellow Round Rainbow × macOS Liquid Glass × Grafana)** SwiftUI menu bar UI:
  - Interactive circular Fellow OLED dial with full-spectrum rainbow gradient ring (`150–1500 ml`), pill volume presets, live hardware safety chips, and remote Instant Brew start.
  - Inline brew profile viewer, creator, duplicator, and editor with real-time luminous rainbow step-down temperature curve and Fellow API validation.
  - Grafana-inspired live 2-second monitoring screen (`Thermal & Phase Ribbon`, dual glowing `heaterOn`/`pumpOn` step-area traces, AWS IoT Shadow sparkline, synchronized hover crosshair + tooltip) polling strictly while the Live tab is visible with in-memory rolling buffer only.
  - Native macOS 26+ Liquid Glass (`glassEffect`) with `.regularMaterial` fallback on macOS 14–15, compilable via Command Line Tools without Xcode.
  - `scripts/bundle-app.sh` to build and sign a standalone `dist/AidenBar.app` menu bar bundle (`LSUIElement = true`).
- Swift Package (`AidenCore` + `AidenBar`) targeting macOS 14+ with zero third-party dependencies.
- `FellowAPIClient` implementing Fellow Cloud API v2 authentication (including expired-Bearer `POST /auth/refresh-token`), device telemetry, profile CRUD, schedule management, and safety-checked remote Instant Brew start.
- `KeychainSessionStore` persisting only JWT/refresh tokens in the macOS Keychain (never passwords).
- `LiveMonitor` in-memory 2-second telemetry sampler active strictly while the monitor view is open.
- Unit test suite (`AidenCoreTests`) covering v2 payload decoding, profile validation, and remote-start safety checks.
- Public Fellow API v2 reference notes (`docs/fellow-api-v2.md`).
