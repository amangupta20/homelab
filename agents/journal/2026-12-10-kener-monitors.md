# 2026-12-10 — added VPS and home monitors to Kener

**Who:** Antigravity (Gemini 4 Hydrogen Medium, Orca worker)  **Scope:** Kener on the remote Virtual Private Server (`apps/vps/kener/`)  **Mode:** write
**Task:** Add monitors for the lab's documented VPS services and the home egress check to Kener, configure alert rules, and verify with a forced failure  **Skill:** none

## What changed

- **Added 8 monitors via `/api/v4/monitors` and added them to the Home status page (`PATCH /api/v4/pages/~home`):**
  - `dokploy`: HTTPS `GET` on Dokploy's web UI (`* * * * *`, 10 s timeout, follow redirects).
  - `hermes-webui`: HTTPS `GET` on Hermes WebUI (`* * * * *`, 10 s timeout, follow redirects).
  - `pg-proxy`: TCP check on `pg-proxy:5432` over `dokploy-network` (`* * * * *`, 5 s timeout).
  - `sablier`: HTTP `GET` on `http://sablier:10000/health` over `dokploy-network` (`* * * * *`, 5 s timeout).
  - `uptime-kuma`: HTTP `GET` on `http://uptime-kuma:3001/` over `dokploy-network` (`* * * * *`, 10 s timeout, follow redirects; bypasses Traefik's tailnet allowlist because Uptime Kuma is always on and shares `dokploy-network`).
  - `home`: TCP check on `10.22.33.138:8888` (`proxy-1` egress proxy, `* * * * *`, 5 s timeout).
  - `blinko`: HTTPS `GET` on Blinko's root (`0 */12 * * *`, 150 s timeout to outlast Sablier's 2-minute blocking start, follow redirects).
  - `langfuse`: HTTPS `GET` on Langfuse's `/api/public/health` (`0 */12 * * *`, 150 s timeout for Sablier's 2-minute blocking start, follow redirects).
- **Left out `pgadmin` and `cloudbeaver`:** both sleep under Sablier behind a tailnet-only Traefik `ipallowlist` (`100.64.0.0/10` runs before `sablier`), so requests from Kener on `dokploy-network` receive `403` before reaching Sablier, and direct container requests fail while the containers are stopped (`cloudbeaver` is also on an isolated Docker network, not `dokploy-network`).
- **Updated alert rules via `/manage/api` (`updateMonitorAlertConfig`, `createMonitorAlertConfig`; all with `success_threshold: 1`):**
  - **Rule 1 (`CRITICAL`, ntfy + email):** `failure_threshold: 10` (10 minutes down) on `authentik`, `openbao`, `ntfy`, `pg-proxy`, and `home`.
  - **Rule 2 (`WARNING`, ntfy only):** `failure_threshold: 5` (5 minutes down) on `technitium`, `dokploy`, `hermes-webui`, `sablier`, and `uptime-kuma`.
  - **Rule 3 (`WARNING`, ntfy only):** `failure_threshold: 1` on `blinko` and `langfuse` (12-hour check interval).
- **Docs:** updated `apps/vps/kener/README.md` with the 12 monitors and updated alert rules.

## Snapshot / backup taken

- None taken: Kener's configuration lives in the shared `pg-meta` PostgreSQL cluster (`kener` database), which is backed up by pgBackRest (`agents/journal/2026-12-08-deploy-kener.md`). No infrastructure outside Kener was changed.

## How it was verified

- **All 12 monitors green (`monitoring_data` on `pigsty-1`):** after creation and after the drill, `SELECT DISTINCT ON (monitor_tag) ... FROM monitoring_data` showed `UP` (`REALTIME`) for all 12 monitors (`authentik` 423 ms, `blinko` 60 ms, `dokploy` 195 ms, `hermes-webui` 90 ms, `home` 11.3 ms, `langfuse` 59 ms, `ntfy` 79 ms, `openbao` 22 ms, `pg-proxy` 14.4 ms, `sablier` 15 ms, `technitium` 17 ms, `uptime-kuma` 11 ms).
- **Forced-failure drill on `home`:** temporarily set Rule 1 `failure_threshold` to `1` and pointed `home` at closed port `10.22.33.138:59999` via `PATCH /api/v4/monitors/home`. After two `DOWN` checks (`5001 ms` / `5000 ms` timeout), Kener fired `TRIGGERED` (`monitor_alerts_v2` id `1`), confirmed in ntfy (`rIrLtOzYGPTs`) and Resend (`01a26068-6dab-73ab-89c0-d73c5feb67fa`, `last_event: delivered`). Restored `home` to `10.22.33.138:8888` and Rule 1 `failure_threshold` to `10`; `home` returned `UP` (`11.3 ms`) and Kener delivered `RESOLVED` to ntfy (`cuaI9WQavrMz`) and Resend (`01a26069-e058-74de-9f4d-8ee965eaa98b`, `last_event: delivered`).

## Still open

- `pgadmin` and `cloudbeaver` remain unmonitored from Kener because no check from a container on `dokploy-network` can wake and verify them without changing their Traefik allowlists.
