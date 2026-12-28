# Uptime Kuma — notes

The sources, choices, and phase-2 deploy steps behind `README.md`.

## Derived from

| Source | Version read | What was taken |
|---|---|---|
| `louislam/uptime-kuma` `compose.yaml`, `docker/dockerfile`, `docker/debian-base.dockerfile` | tag `2.5.13`, 2026-12-08 | `2.5.13-rootless` image (`node` user, Chromium + `nscd` sudoers rule), `/app/data`, port `3001`, `extra/healthcheck` |
| `louislam/uptime-kuma` `server/setup-database.js`, `server/server.js`, `server/routers/api-router.js` | tag `2.5.13`, 2026-12-08 | `UPTIME_KUMA_DB_TYPE=sqlite` skips `/setup-database`; `/api/push/:pushToken` route; no built-in OIDC or reverse-proxy header auth |
| `louislam/uptime-kuma` `server/model/monitor.js`, `server/notification-providers/ntfy.js`, `smtp.js` | tag `2.5.13`, 2026-12-08 | built-in `ntfy` and `smtp` providers; `resendInterval` defaults to `0` (once per problem) |
| Dokploy template `blueprints/uptime-kuma` (`github.com/Dokploy/templates`) | commit `e59b9d7123b783bfe03399697fac0c57bb917cc0`, 2026-12-08 | `uptime-kuma-data:/app/data` volume name |
| `docker manifest inspect louislam/uptime-kuma:2.5.13-rootless` | 2026-12-08 | `linux/arm64` image published (VPS is ARM64) |
| `apps/vps/cloudbeaver/` | repo head, 2026-12-08 | `<app>.<zone>` tailnet-only `ipallowlist` + `cloudflare` wildcard cert; Authentik embedded-outpost forward-auth labels |

Choices that differ from the sources, and why:

- **`2.5.13-rootless`, pinned.** Newest stable 2.x release (`2.5.13`, published 2026-12-01; `3.0.0-beta.*` skipped).
  Runs as `node` instead of root; keeps the full base (not `-slim`) so Real Browser monitors work if tested during
  the trial.
- **No Docker socket.** Dokploy's template mounts `/var/run/docker.sock`, which gives root on the VPS, and AutoKuma
  is out of scope.
- **`restart: unless-stopped`,** not Dokploy template's `restart: always`.
- **No published port.** Traefik routes `3001` over `dokploy-network`.
- **SQLite on `uptime-kuma-data`,** with `UPTIME_KUMA_DB_TYPE=sqlite` so the first boot skips `/setup-database`.
- **No Sablier.** An uptime monitor must stay running continuously to run probes and accept push heartbeats.
- **`uptime-kuma.<zone>`, tailnet-only.** Follows `apps/vps/cloudbeaver/` (`cloudbeaver.<zone>`), not `*.app.<zone>` (which
  points at the VPS public IP and is not covered by the `*.<zone>` wildcard certificate).

## Sign-in and `/api/push/`

Uptime Kuma has no OIDC or reverse-proxy header provider of its own (`server/auth.js`), so Authentik's forward-auth
(already wired on Traefik for `apps/vps/cloudbeaver/`) sits in front of the UI and API, while Uptime Kuma keeps its
own login inside. Because Uptime Kuma does not trust proxy identity headers, it stays on `dokploy-network` rather than
needing an isolated network like CloudBeaver.

Three Traefik routers handle the host:

1. `uptime-kuma`: `Host(...)` with `uptime-kuma-tailnet` (`100.64.0.0/10`) then `uptime-kuma-authentik` (embedded
   outpost `compose-reboot-optical-matrix-gsjyeo-server-1:9000`).
2. `uptime-kuma-outpost`: `PathPrefix(/outpost.goauthentik.io/)` at priority `100` with `uptime-kuma-tailnet` to
   `authentik@docker`, handling sign-in callbacks and sign-out.
3. `uptime-kuma-push`: `PathPrefix(/api/push/)` at priority `100` with `uptime-kuma-tailnet` only, bypassing
   forward-auth so automated home backup jobs on the tailnet can send heartbeats using per-monitor push tokens.

## Alerts and monitors (configured 2026-12-08)

Checked in `2.5.13` source (`server/notification-providers/` and `server/model/monitor.js`) and configured via
Socket.IO (`apps/vps/uptime-kuma` container):

- **ntfy (default, all monitors):** built-in `ntfy` provider posting to `https://<ntfy-host>` topic `uptime-kuma`
  with the bearer token from `kv/general/ntfy` (`aman` admin user).
- **Email via Resend (critical monitors only):** built-in `smtp` provider (`nodemailer`) using `smtp.resend.com`,
  port `465`, implicit TLS, username `resend`, password `alert_smtp_password` from `kv/general/pigsty`, sender
  `Uptime Kuma <uptime-kuma@mail.<zone>>`, recipient `alert_email_to` from `kv/general/pigsty`.
- **Once per problem:** monitor `resendInterval` is `0`, notifying once on down and once on recovery.
- **Monitors:** Authentik (HTTPS `/`, critical: ntfy + email), OpenBao (HTTPS `:8200/v1/sys/health`, critical: ntfy +
  email), ntfy (HTTPS `/v1/health`, critical: ntfy + email), and VPS Technitium DNS (DNS `A` lookup against the VPS
  tailnet address port `53` for an authoritative `home.<zone>` record; ntfy only).
  - Why Technitium instead of pgAdmin: from inside `dokploy-network`, requests to Traefik-routed tailnet-only apps
    carry a Docker bridge IP and hit `403` from `ipallowlist` (`100.64.0.0/10`), and pgAdmin sleeps behind Sablier.
    For Technitium, querying an authoritative `home.<zone>` record works from `dokploy-network`, whereas recursive
    lookups return `EREFUSED` to the Docker IP.

## Phase 2 deploy (completed 2026-12-08)

Recorded in `agents/journal/2026-12-08-deploy-uptime-kuma.md`:

1. **DNS:** Cloudflare DNS-only `A` record for `uptime-kuma.<zone>` pointing at the VPS's tailnet IP.
2. **Authentik (API):** proxy provider `uptime-kuma` (forward-auth, single-application mode, external host
   `https://uptime-kuma.<zone>`) and application `uptime-kuma` bound to `homelab-admins`, added to the embedded
   outpost.
3. **Dokploy (API):** project and Compose service `uptime-kuma` from `main` (`apps/vps/uptime-kuma/compose.yaml`,
   `autoDeploy` false), `UPTIME_KUMA_HOST` and `ZONE` from OpenBao (`kv/dokploy/uptime-kuma`), and the project added
   to the `openbao` vault provider's assignments (`lab/systems/openbao.md`). Internal admin credentials (`admin_user`,
   `admin_password`) stored in `kv/dokploy/uptime-kuma`.
4. **Backups:** Dokploy volume backup `uptime-kuma-data-backup` (`turnOff: true`, `0 0 * * *`, since 2026-12-28 `55 0 * * *`, `keepLatestCount: 14`)
   to destination `garage`; manual backup and scratch restore from Garage verified 2026-12-08.
