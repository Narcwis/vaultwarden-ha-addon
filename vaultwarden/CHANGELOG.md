# Changelog — Vaultwarden Add-on

## [1.12]

- Fixed disabling the admin panel when Vaultwarden has saved admin settings.
- Fixed the signup switch being overridden by saved Vaultwarden settings after restart.

## [1.10] — 2026-07-25

- Fixed data path — explicitly set `DATA_FOLDER=/data` so vaultwarden reads existing DB at `/data/db.sqlite3`

## [1.9] — 2026-07-25

- Added logo and icon to addon

## [1.8] — 2026-07-25

- Replaced jq with shell-based JSON parsing (avoids apk dependency)
- Fixed undefined VAULTWARDEN_VERSION in LABEL

## [1.7] — 2026-07-25

- Fixed env vars not being applied — entrypoint now reads `/data/options.json` directly via jq

## [1.6] — 2026-07-25

- Fixed web vault path — explicitly set `WEB_VAULT_FOLDER=/web-vault` in Dockerfile

## [1.5] — 2026-07-25

- Removed s6-overlay — switched to single-stage build from official vaultwarden/server image
- Addon options now passed as environment variables directly by HA supervisor
- Added `entrypoint.sh` wrapper for `disable_admin_panel` transformation
- Removed unused `map: config:rw` and `map: ssl` mounts

## [1.4] — 2026-07-25

- Addon version 1.4 (bundles Vaultwarden 1.37.0)
- Added `admin_token` to addon options with empty default
- Added `disable_admin_panel` option to toggle admin dashboard visibility

## [1.37.0] — 2025-07-24

- Updated Vaultwarden to v1.37.0
- Added configurable `port` option for internal web port
- Added configurable `notifications_port` option for WebSocket notifications
- Added `admin_token` option for admin panel access
- Exposed port 3012/tcp for WebSocket notifications
