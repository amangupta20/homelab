# Kener

**Status:** running on the remote Virtual Private Server (VPS) (`agents/journal/2026-12-08-deploy-kener.md`), reachable from the tailnet only, being compared side by side with a second monitor before picking one.

- **Where:** remote VPS, deployed by Dokploy from `compose.yaml` here (`agents/skills/deploy-on-dokploy/`).
- **Address:** `https://kener.<zone>` over Tailscale only (Traefik `ipallowlist` on `100.64.0.0/10`, wildcard
  certificate from Traefik's `cloudflare` DNS-01 resolver as in `apps/vps/cloudbeaver/NOTES.md`). Heartbeat push check-ins
  from home backup jobs hit `/ext/heartbeat/<tag>/<secret>` over the tailnet; no public route is needed.
- **Sign-in:** native OpenID Connect (OIDC) through Authentik (`apps/vps/authentik/README.md`), configured in Kener's
  **Manage → OpenID Connect** UI (stored in PostgreSQL, not environment variables). Password login is off (`allow_local_login: false`, set by the owner's request after the first Authentik sign-in); `KENER_FORCE_LOCAL_LOGIN=true` turns it back on if Authentik is ever unreachable. Details in `NOTES.md`.
- **Database:** `kener` on the shared PostgreSQL cluster on `pigsty-1` through `pg-proxy:5432`
  (`apps/vps/pg-proxy/README.md`, `agents/plans/shared-postgres.md`). Redis runs inside the stack for BullMQ queues.
- **Monitors:** 14 active monitors on the Home page: Authentik, OpenBao, ntfy, Dokploy UI, Hermes WebUI (HTTPS checks), Uptime Kuma (`http://uptime-kuma:3001/` on `dokploy-network`), Sablier (`http://sablier:10000/health` on `dokploy-network`), VPS Technitium DNS (authoritative `home.<zone>` A lookup), `pg-proxy` (TCP on `pg-proxy:5432`), Home (`proxy-1` egress TCP on `10.22.33.138:8888`), plus Blinko, Langfuse and Sure (twice a day in their own slots, 02:15/14:15, 03:45/15:45 and 05:15/17:15 UTC, `/up` for Sure, 150 s timeout for Sablier wakeups; slots: `apps/vps/sablier/NOTES.md`, "Scheduled wakes"), and Warren (heartbeat from a timer on agent-1: degraded after 5 minutes without one, down after 10; `lab/systems/warren.md`, "Monitoring"). CloudBeaver is omitted because it sleeps under Sablier behind a tailnet-only Traefik `ipallowlist` (`403` from `dokploy-network`; CloudBeaver is also on an isolated network).
- **Alerts:** webhook trigger to ntfy (`kener` topic) for all alerts, plus Resend email trigger (`alert_email_to`) for critical monitors (`authentik`, `openbao`, `ntfy`, `pg-proxy`, `home`; 10 consecutive failures a minute apart). Standard always-on monitors (`technitium`, `dokploy`, `hermes-webui`, `sablier`, `uptime-kuma`) alert to ntfy after 5 failures; sleeping monitors (`blinko`, `langfuse`, `sure`) alert to ntfy after 1 failure (`agents/journal/2026-12-10-kener-monitors.md`). `warren` has no alert attached; Uptime Kuma alerts for it. Sent once on trigger and once on resolve (`NOTES.md`, "Alerting").
- **Secrets:** `kv/dokploy/kener` in OpenBao (`lab/systems/openbao.md`, `.env.example`).
- **Backups:** PostgreSQL holds monitors, incidents, images, users and settings, covered by the shared cluster's
  pgBackRest backups (`lab/systems/backups.md`). Redis holds transient queue state only; restoring Kener needs the
  PostgreSQL backup and `KENER_SECRET_KEY` from OpenBao.

Sources, choices, sign-in setup, alerting check and deploy steps: `NOTES.md`.
