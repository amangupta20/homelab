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
| `apps/vps/pgadmin/` and `apps/vps/cloudbeaver/` | repo head, 2026-12-08 | `<app>.<zone>` tailnet-only `ipallowlist` + `cloudflare` wildcard cert; Authentik embedded-outpost forward-auth labels |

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
- **`uptime-kuma.<zone>`, tailnet-only.** Follows `apps/vps/pgadmin/` (`pgadmin.<zone>`), not `*.app.<zone>` (which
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

## Alerts (not configured yet)

Checked in `2.5.13` source (`server/notification-providers/` and `server/model/monitor.js`):

- **ntfy:** built-in `ntfy` provider supports server URL, topic, access token or basic auth, and priority.
- **Email (Resend):** built-in `smtp` provider (`nodemailer`) supports `smtp.resend.com`, port `465`, implicit TLS,
  username `resend`, and a scoped Resend API key (`apps/vps/authentik/NOTES.md`, "Email").
- **Once per problem:** monitor `resendInterval` defaults to `0`, notifying once on down and once on recovery.

## Phase 2 (after merge — not done yet)

1. **DNS:** create a DNS-only `A` record for `uptime-kuma.<zone>` pointing at the VPS's tailnet IP.
2. **Authentik (API or admin UI):** create proxy provider `uptime-kuma` (forward-auth, single-application mode, external
   host `https://uptime-kuma.<zone>`) and application `uptime-kuma` bound to `homelab-admins`, then add it to the
   embedded outpost.
3. **Dokploy:** create the Compose service from `main` (`apps/vps/uptime-kuma/compose.yaml`, auto-deploy off), map
   `UPTIME_KUMA_HOST` and `ZONE` from OpenBao (`kv/dokploy/uptime-kuma`), and add the project to the OpenBao
   provider's assignments (`lab/systems/openbao.md`).
4. **First start & verify:** complete Uptime Kuma's admin account creation behind Authentik, verify `403` from outside
   the tailnet, `302` to Authentik on `/` without a session, and `200`/`404` (not `302`) on `/api/push/` over the
   tailnet; configure ntfy + Resend SMTP channels (no monitors yet unless requested).
5. **Backups:** schedule `uptime-kuma-data` backup to Garage and verify with a restore test (`lab/systems/backups.md`);
   note SQLite consistency (either stop briefly during backup or snapshot with `sqlite3 .backup`).
