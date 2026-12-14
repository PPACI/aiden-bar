# Fellow Cloud API v2 notes

The Fellow Aiden does not expose a local LAN HTTP/MQTT API or runtime BLE control; it connects outbound to Fellow's cloud infrastructure (HTTPS `443` + AWS IoT MQTT/TLS `8883`).

- **Base URL**: `https://l8qtmnc692.execute-api.us-west-2.amazonaws.com/v2`
- **User-Agent**: `Fellow/5 CFNetwork/1568.300.101 Darwin/24.2.0`

## Authentication
First-party login (no third-party OpenID Connect / OAuth consent flow):
- `POST /auth/login` with `{"email", "password", "timezone"}` → returns HS256 JWT `accessToken` (~12 min TTL) + opaque `refreshToken`.
- `POST /auth/refresh-token` requires the expired `accessToken` in `Authorization: Bearer <accessToken>` and `{"refreshToken": "..."}` in JSON body → returns `HTTP 201 {"accessToken": "..."}`.

## Endpoints
| Method | Route | Notes |
| :--- | :--- | :--- |
| `GET` | `/devices?dataType=real` | Account device list and live shadow state. |
| `GET` | `/devices/{id}?dataType=real` | Full device state (64 fields) including embedded `Custom`/`Fellow` profiles and `schedules`. |
| `PATCH` | `/devices/{id}` | Updates device settings (`ibSelectedProfileId`, `ibWaterQuantity`, `chimeVolume`, etc.) → `HTTP 204`. |
| `PATCH` | `/devices/{id}/start?confirm=true` | Starts Instant Brew using `ibSelectedProfileId` + `ibWaterQuantity` (firmware ≥ `1.5.16`, `remoteBrewing` flag). |
| `GET`, `POST` | `/devices/{id}/profiles` | Lists all profiles (including Fellow Drops) or creates a custom profile. |
| `PATCH`, `DELETE` | `/devices/{id}/profiles/{pid}` | Updates or deletes a custom profile. |
| `GET`, `POST` | `/devices/{id}/schedules` | Lists or creates weekly schedules (Sunday-first 7-bool `days` array). |
| `PATCH`, `DELETE` | `/devices/{id}/schedules/{sid}` | Toggles or deletes a schedule. |

## Observed live telemetry quirks
- `brewingWaterTemperatureC` stays `null` during active brews (thermistor is not streamed in the cloud shadow).
- `state` (`null` when idle) is authoritative during brews (`value`: `b`, `p1`..`p10`, `d`, `pa`; `shower_head_present` may be `true` while top-level `showerHeadPresent` stays `false`).
- `heaterOn` and `pumpOn` toggle in lockstep for each water burst; shadow `version` increments by `+2` per transition.
- `totalWaterVolumeL` is returned in milliliters and increments at the final `drip_finish → idle` transition.
