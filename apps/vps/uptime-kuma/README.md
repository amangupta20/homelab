# Uptime Kuma

**Status:** running (`agents/journal/2026-12-08-deploy-uptime-kuma.md`, part of a one-month trial against a second uptime monitor on the remote VPS).
Runs on the VPS via Dokploy (`lab/systems/vps.md`), reachable from the tailnet only.

**Address:** `https://uptime-kuma.<zone>` (`UPTIME_KUMA_HOST`), with a DNS-only record pointing at the VPS's tailnet
address, the zone's wildcard certificate (`cloudflare` DNS-01), and Traefik's `ipallowlist` (`100.64.0.0/10`), matching
`apps/vps/pgadmin/`. Push heartbeats arrive at `/api/push/<token>` over the tailnet.

**Sign-in:** through Authentik's forward-auth on Traefik (`homelab-admins`, embedded outpost, application
`uptime-kuma`), matching `apps/vps/cloudbeaver/`, with Uptime Kuma's own admin login behind it (`admin_user` and
`admin_password` in OpenBao). Traefik routes `/api/push/` directly through the tailnet allowlist without forward-auth
so home backup jobs can check in.

**Data and backups:** SQLite database (`kuma.db`) and config live in the `uptime-kuma-data` volume (`/app/data`).
Daily Dokploy volume backup (`0 0 * * *`, `turnOff: true`, 14 retained) to Garage (`dockploy` bucket); restore tested
(`lab/systems/backups.md`).

**Monitors (12 active, `agents/journal/2026-12-10-uptime-kuma-monitors.md`):**
- **Critical (ntfy + Resend email, after 10 minutes down):** `Authentik`, `OpenBao`, `ntfy`, `pg-proxy` (TCP `pg-proxy:5432`;
  Postgres itself is watched by Pigsty's alerts), and `Home (proxy-1 egress)` (TCP `10.22.33.138:8888`).
- **Standard (ntfy only, 60 s, after 5 minutes down):** `Technitium DNS (VPS)`, `Dokploy`, `Hermes WebUI`, `Sablier` (`http://sablier:10000/health`), and `Kener` (`http://kener:3000/healthcheck`).
- **Sablier-managed (ntfy only, 12 h interval, 150 s timeout):** `Blinko`, `Langfuse` (`/api/public/health`) and `Sure` (`/up`), each in its own slot (07:22/19:22, 08:22/20:22 and 09:22/21:22 UTC); a restart of Uptime Kuma moves them (`apps/vps/sablier/NOTES.md`, "Scheduled wakes").
- **Not monitored:** `pgAdmin` and `CloudBeaver` (tailnet-only `ipallowlist` returns `403` to `dokploy-network` before Sablier can wake them).

**Secrets:** `kv/dokploy/uptime-kuma` in OpenBao (`lab/systems/openbao.md`, `.env.example`).

Everything else (sources, choices, notification support, and deploy steps) is in `NOTES.md`.
