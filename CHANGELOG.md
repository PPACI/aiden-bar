# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## [Unreleased]

### Added
- Swift Package (`AidenCore` + `AidenBar`) targeting macOS 14+ with zero third-party dependencies.
- `FellowAPIClient` implementing Fellow Cloud API v2 authentication (including expired-Bearer `POST /auth/refresh-token`), device telemetry, profile CRUD, schedule management, and safety-checked remote Instant Brew start.
- `KeychainSessionStore` persisting only JWT/refresh tokens in the macOS Keychain (never passwords).
- `LiveMonitor` in-memory 2-second telemetry sampler active strictly while the monitor view is open.
- Unit test suite (`AidenCoreTests`) covering v2 payload decoding, profile validation, and remote-start safety checks.
- Public Fellow API v2 reference notes (`docs/fellow-api-v2.md`).
