# 2026-12-10 — added VPS service and home monitors to Uptime Kuma

**Who:** Gemini 4 Hydrogen (Medium) (Orca worker)  **Scope:** remote Virtual Private Server (VPS) (`uptime-kuma-9ocb3i-uptime-kuma-1` via Socket.IO)  **Mode:** write
**Task:** add monitors for the lab's documented VPS services and home egress to Uptime Kuma  **Skill:** none

## What changed

Added eight monitors to Uptime Kuma (`apps/vps/uptime-kuma/`) via Socket.IO against `127.0.0.1:3001` inside `uptime-kuma-9ocb3i-uptime-kuma-1`, alongside the four existing monitors (`Authentik`, `OpenBao`, `ntfy`, `Technitium DNS (VPS)`). All new monitors use `resendInterval: 0` (notify once on down and once on recovery) and route to `ntfy (uptime-kuma)`; `pg-proxy (Postgres)` and `Home (proxy-1 egress)` also route to `Resend Email (critical)`:

- **Dokploy (`Dokploy`):** HTTPS `GET` on Dokploy's public UI root, 60 s interval, 3 retries (60 s apart), 48 s timeout, ntfy only.
- **Hermes WebUI (`Hermes WebUI`):** HTTPS `GET` on the public WebUI root (following redirect to `200`), 60 s interval, 3 retries (60 s apart), 48 s timeout, ntfy only (`apps/vps/hermes-webui/`).
- **Blinko (`Blinko`):** HTTPS `GET` on Blinko's public root, 12-hour (`43200` s) interval, 150 s timeout (exceeding Sablier's 2-minute blocking timeout), 3 retries (60 s apart), ntfy only (`apps/vps/blinko/`).
- **Langfuse (`Langfuse`):** HTTPS `GET` on `/api/public/health`, 12-hour (`43200` s) interval, 150 s timeout, 3 retries (60 s apart), ntfy only (`apps/vps/langfuse/`).
- **pg-proxy (`pg-proxy (Postgres)`):** PostgreSQL query (`SELECT 1`) as `kener` against `pg-proxy:5432/kener` on `dokploy-network` (proving `pg-proxy`, PgBouncer on `pigsty-1:5433`, and PostgreSQL answer), 60 s interval, 3 retries (60 s apart), 48 s timeout, ntfy + email (`apps/vps/pg-proxy/`).
- **Sablier (`Sablier`):** HTTP `GET` on `http://sablier:10000/health` over `dokploy-network`, 60 s interval, 3 retries (60 s apart), 48 s timeout, ntfy only (`apps/vps/sablier/`).
- **Kener (`Kener`):** HTTP `GET` on `http://kener:3000/healthcheck` over `dokploy-network` (since Kener's Traefik router is tailnet-only and returns `403` to Docker bridge traffic, while Kener stays running continuously), 60 s interval, 3 retries (60 s apart), 48 s timeout, ntfy only (`apps/vps/kener/`).
- **Home (`Home (proxy-1 egress)`):** TCP check to `proxy-1`'s egress port `10.22.33.138:8888`, 60 s interval, 5 retries (60 s apart, alerting after ~5 minutes down), 48 s timeout, ntfy + email.

### Left out

- **pgAdmin (`apps/vps/pgadmin/`) and CloudBeaver (`apps/vps/cloudbeaver/`):** left out because no check from inside `uptime-kuma-9ocb3i-uptime-kuma-1` can prove they work without changing their Traefik `ipallowlist` (`100.64.0.0/10`). Both sleep under Sablier (`Exited` when idle) behind `ipallowlist` middlewares that run before Sablier: `curl` from inside `uptime-kuma-9ocb3i-uptime-kuma-1` to their Traefik hosts returned `403`, and direct container access cannot wake Sablier (nor is `cloudbeaver` on `dokploy-network`).

## Snapshot / backup taken

None before this change: only monitor rows in Uptime Kuma's SQLite database (`kuma.db`) were added; existing monitors, notification channels, and daily Dokploy volume backups (`uptime-kuma-data-backup`) were left untouched.

## How it was verified

- **All 12 monitors green (Socket.IO `heartbeatList`):** every monitor returned `status=1` (`UP`). `Blinko` initially hit `Maximum number of redirects exceeded` while waking under Sablier; pausing and resuming it once awake returned `200 - OK` (`41` ms). `Langfuse` woke under Sablier in `31516` ms and returned `200 - OK`. `pg-proxy (Postgres)` returned `status=1` (`18` ms).
- **Forced home failure and recovery:** temporarily pointed `Home (proxy-1 egress)` at closed port `10.22.33.138:9999` with `maxretries: 0`, observed `status=0` (`Connection failed`), then restored port `8888` and `maxretries: 5` and observed recovery (`status=1`, `11` ms / `15` ms).
- **Alert delivery verified:**
  - `ntfy` topic `uptime-kuma` received both the `Down` (`9rCpwN3OAK90`, `Lx3sD7ztQPHA`) and `Up` (`QBBAV31TDOLd`, `EDexmwsVs4MN`) messages.
  - Resend API (`GET /emails`) reported `delivered` for both `[Home (proxy-1 egress)] [🔴 Down] Connection failed` (`01a26045-f9f0-75b4-8d30-dd08270bb0c5`) and `[Home (proxy-1 egress)] [✅ Up] 15 ms` (`01a26046-0f7c-7705-a274-c9b933ecaee4`).

## Still open

- `pgAdmin` and `CloudBeaver` remain unmonitored from Uptime Kuma unless an external tailnet check or push heartbeat is added later.

**Follow-up, same day (orchestrator, owner's request):** critical monitors alert after 10 minutes down, standard ones after 5; pg-proxy is a plain TCP check on `pg-proxy:5432` with no database login (Postgres health is Pigsty's alerts). All 12 green afterwards.
