# 2026-12-08 — deployed Uptime Kuma on the VPS (trial)

**Who:** Gemini 4 Hydrogen (High) (Orca worker)  **Scope:** remote VPS (Dokploy `uptime-kuma`), Cloudflare DNS, Authentik, OpenBao `kv/dokploy/uptime-kuma`, Garage backup  **Mode:** write
**Task:** Part 2 of the uptime-monitor trial (`apps/vps/uptime-kuma/`)  **Skill:** `agents/skills/deploy-on-dokploy/`, `agents/skills/back-up-a-service/`

## What changed

- **Cloudflare DNS:** DNS-only `A` record (`ttl: 300`, `proxied: false`) for `uptime-kuma.<zone>` pointing at the VPS's tailnet address, matching `apps/vps/pgadmin/`.
- **Authentik (REST API):** proxy provider `uptime-kuma` (`forward_single`, external host `https://uptime-kuma.<zone>`, default authorization and invalidation flows), application `Uptime Kuma` (slug `uptime-kuma`), policy binding for `homelab-admins`, and provider added to `authentik Embedded Outpost` (`apps/vps/cloudbeaver/NOTES.md`).
  - Note: when `PATCH`ing the embedded outpost, its websocket channel hit an `OperationalError` from `pg-proxy`'s 30-minute idle disconnect (`apps/vps/authentik/README.md`) and reconnected after its 300 s backoff (`13:44:34 UTC`), loading `uptime-kuma`.
- **Dokploy (REST API):** project and Compose service `uptime-kuma` (`appName: uptime-kuma-9ocb3i`) from this repo's `main` (`./apps/vps/uptime-kuma/compose.yaml`, `autoDeploy: false`, `isolatedDeployment: false`), environment `UPTIME_KUMA_HOST` and `ZONE` mapped from OpenBao (`kv/dokploy/uptime-kuma`), and the project added to the `openbao` vault provider's assignments (`vaultProvider.testConnection` returned `true`). Deployed `main` commit `d4d2214` (PR #168 merge).
- **Uptime Kuma setup, alerts, and monitors (Socket.IO against `127.0.0.1:3001`):**
  - Initialized internal admin user (`admin_user` and generated `admin_password` saved in OpenBao `kv/dokploy/uptime-kuma`).
  - Configured two alert channels: `ntfy (uptime-kuma)` (default, all monitors, publishing to topic `uptime-kuma` with the token from `kv/general/ntfy`) and `Resend Email (critical)` (SMTP `smtp.resend.com:465` implicit TLS, user `resend`, password `alert_smtp_password` from `kv/general/pigsty`, from `Uptime Kuma <uptime-kuma@mail.<zone>>`, to `alert_email_to` from `kv/general/pigsty`).
  - Configured four monitors (60 s interval, `maxretries: 3`, `resendInterval: 0`):
    - **Authentik** (HTTPS `GET` on its public login root, ntfy + email)
    - **OpenBao** (HTTPS `GET` on `:8200/v1/sys/health`, ntfy + email)
    - **ntfy** (HTTPS `GET` on `/v1/health`, ntfy + email)
    - **Technitium DNS (VPS)** (DNS `A` query against the VPS's tailnet IP port `53` for an authoritative `home.<zone>` record; ntfy only). Chosen with the owner over pgAdmin because Traefik's tailnet `ipallowlist` refuses `dokploy-network` bridge traffic with `403` and pgAdmin sleeps behind Sablier.
- **Dokploy volume backup:** `uptime-kuma-data-backup` on volume `uptime-kuma-9ocb3i_uptime-kuma-data` (`prefix: uptime-kuma`, `turnOff: true`, `0 0 * * *`, `keepLatestCount: 14`, destination `garage` `dockploy` bucket).

## Snapshot / backup taken

None before deploy: a new Compose service touching no existing app or volume, matching earlier new-service deploys (`agents/journal/2026-11-23-deploy-technitium-vps.md`).

After setup, a manual Dokploy volume backup (`turnOff: true`, stopping the container during capture for SQLite consistency) ran cleanly and uploaded `uptime-kuma-9ocb3i_uptime-kuma-data-2026-12-08T13-44-59-292Z.tar` to Garage (`dockploy` bucket).

## How it was verified

- **Tailnet access (`curl` from `agent-1`):** `https://uptime-kuma.<zone>/` returned `302` to Authentik's `/application/o/authorize/` with the `/outpost.goauthentik.io/callback` redirect; `/outpost.goauthentik.io/ping` returned `204`; `/api/push/nonexistent` returned `404` (bypassing forward-auth).
- **Public IP refusal (`curl --resolve` to the VPS public IP):** `/`, `/outpost.goauthentik.io/ping`, `/api/push/nonexistent`, and `/` with forged `X-Forwarded-For` / `X-Real-Ip` tailnet headers all returned `403`.
- **Authentik access check (`check_access` API):** the `homelab-admins` user passed (`passing: true`); `akadmin` and a non-admin user were denied (`passing: false`).
- **Dokploy state:** `compose.one` shows `composeStatus: done`, `customGitBranch: main`, `autoDeploy: false`, and deployment commit `d4d22144f3b5447013ad78ae76f74f93b5c41f70c`; container `uptime-kuma-9ocb3i-uptime-kuma-1` is `Up (healthy)`.
- **Test alerts:** `testNotification` returned `Sent Successfully.` for both channels; ntfy topic `uptime-kuma` returned the test message (`id: kfqCjKaN1d6F`), and Resend's API (`GET /emails`) reported the test email (`id: 01a255e5-4fc5-7068-8c92-2b0e99997109`) `delivered` to `alert_email_to`.
- **Monitors:** all four monitors recorded `UP` (`status: 1`) heartbeats (`200 - OK` for Authentik, OpenBao, ntfy; `Records: 10.22.33.138` for Technitium DNS).
- **Restore test (`lab/systems/backups.md`):** downloaded the Garage backup archive to a scratch directory on `agent-1` via `rclone`, extracted `kuma.db`, and ran Python `sqlite3` checks (`PRAGMA integrity_check` returned `ok`; `user`, `notification`, and `monitor` tables held the admin user, both channels, and all four monitors), then removed the scratch directory.

## Still open

- A full interactive browser sign-in through Authentik and Uptime Kuma's login by the owner is UNTESTED until the owner opens it in a browser.
