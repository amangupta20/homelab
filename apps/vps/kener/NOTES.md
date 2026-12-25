# Kener — notes

The sources, choices, checks and deploy steps behind `README.md`.

## Derived from

| Source | Version read | What was taken |
|---|---|---|
| `rajnandan1/kener` `docker-compose.yml`, `Dockerfile`, `knexfile.ts`, `docker-entrypoint.sh` | tag `v4.2.2`, 2026-12-08 | `rajnandan1/kener:4.2.2` (Alpine variant, port `3000`), `/healthcheck`, `KENER_SECRET_KEY`, `ORIGIN`, `REDIS_URL`, `DATABASE_URL`, UTC default |
| `rajnandan1/kener` v4 docs (`oidc.md`, `setup/database-setup.md`, `setup/redis-setup.md`, `setup/email-setup.md`, `setup/environment-variables.md`, `monitors/heartbeat.md`, `alerting/*.md`) | tag `v4.2.2`, 2026-12-08 | OIDC callback `/account/oidc/callback` and UI-stored config, `postgresql://` support and Knex pool split, `RESEND_API_KEY` + `RESEND_SENDER_EMAIL`, `$VAR_NAME` secret substitution in webhook triggers, `/ext/heartbeat/{tag}/{secret}` endpoint |
| `rajnandan1/kener` runtime source (`oidcController.ts`, `alertingQueue.ts`, `email_notification.ts`, `webhook_notification.ts`, `signin/+page.server.ts`, `images.ts`) | tag `v4.2.2`, 2026-12-08 | verified OIDC settings are read from DB (`site_data`), email uses Resend SDK when `SMTP_*` is unset, alerts fire once per `TRIGGERED`/`RESOLVED` transition, uploaded images live in Postgres (`images` table) |
| `Dokploy/templates` (`blueprints/kener/docker-compose.yml`, `template.toml`) | commit `1d47fa16e483e154f93543ea6a646466d22d9a13` (2026-08-06), read 2026-12-08 | checked and not copied as is (uses SQLite, legacy `/app/uploads` bind mount, public domain, and an older 4.1.1 tag) |
| `rajnandan1/kener:4.2.2` and `redis:7.4.7-alpine` on Docker Hub | 2026-12-08 | `linux/arm64` image manifests verified with `docker manifest inspect` |

Choices that differ from the sources:

- **Shared Postgres instead of SQLite or a bundled Postgres container.** Connects to `pg-proxy:5432`
  (`apps/vps/pg-proxy/`) like the other VPS apps (`apps/vps/blinko/`, `apps/vps/authentik/`, `apps/vps/langfuse/`),
  so monitor history, incidents, images, users and settings share the cluster's tested backups
  (`agents/plans/shared-postgres.md`). Kener's `knexfile.ts` splits web (`DATABASE_POOL_MAX=10`) and background worker
  (`DATABASE_WORKER_POOL_MAX=5`) pools with `min: 0`, TCP keepalive on, and 15 s timeouts.
- **No `/app/database` or `/app/uploads` volume.** With `DATABASE_URL=postgresql://...`, SQLite is unused and
  `src/lib/server/db/repositories/images.ts` stores uploaded images in the `images` Postgres table rather than disk.
- **Tailnet only (`kener.<zone>`), matching `apps/vps/cloudbeaver/`.** Traefik's `ipallowlist` allows `100.64.0.0/10` only
  and serves the zone's DNS-01 wildcard certificate (`cloudflare` resolver). No public route is needed because push
  heartbeats from home backup jobs come over the tailnet.
- **Always on (no Sablier).** Uptime monitors run scheduled checks continuously and receive tailnet heartbeat pushes,
  so stopping the stack when no UI tab is open would halt monitoring (`apps/vps/sablier/README.md`).
- **Redis isolated on a stack-local `kener` network** with `--requirepass` and `--maxmemory-policy noeviction` (matching
  `apps/vps/langfuse/compose.yaml`), kept off `dokploy-network` so other containers cannot reach it.
- **UTC timezone kept.** Kener's Dockerfile and `setup/environment-variables.md` set `TZ=UTC` for consistent server
  timestamp comparisons; UI display timezone is configured per user/site in the dashboard.
- **Health check on `127.0.0.1:3000/healthcheck`** instead of `localhost` so Alpine DNS/IPv6 resolution does not interfere.
- **Resend and ntfy via env.** Uses Kener's native `RESEND_API_KEY` + `RESEND_SENDER_EMAIL` (initially reusing the
  existing Resend alert key from `kv/general/pigsty` field `alert_smtp_password` for the verified `mail.<zone>` domain;
  can be replaced with a dedicated `kener`-scoped Resend key later) and exposes `NTFY_URL` / `NTFY_TOKEN` for `$VAR_NAME`
  substitution in webhook triggers.

## Sign-in

Kener v4 configures OIDC in **Manage → OpenID Connect** and stores it in Postgres (`site_data` key `oidcSettings`), not
in environment variables (`src/lib/server/controllers/oidcController.ts`). Also, OIDC users and local users are kept
separate: if a local account already exists with the same email, OIDC login fails with `email_conflict`
(`src/routes/(account)/account/signin/+page.server.ts`).

For part 2 (after merge):

1. In Authentik (on the tailnet admin hostname or via API): create an OAuth2/OpenID provider and application with slug
   `kener`, confidential client, grant types `authorization_code` and `refresh_token`, scopes `openid`, `email`, `profile`,
   and redirect URI `https://kener.<zone>/account/oidc/callback` (strict). Authentik's default `profile` scope exposes
   the `groups` claim (`apps/vps/hermes-webui/NOTES.md`, "Sign-in"). Bind `homelab-admins` if access should be restricted.
2. On first visit to `https://kener.<zone>`, create the initial local admin account using a separate local admin email
   that does **not** match your Authentik account's email, so it does not collide with OIDC later.
3. In **Manage → OpenID Connect**: enable OIDC, set Issuer URL `https://<authentik domain>/application/o/kener/`, Client
   ID, Client Secret, scopes `openid profile email`, Groups Claim Name `groups`, and map `homelab-admins` → `admin`.
   Enable **Auto-create users on first login** and test the connection before disabling local login. If Authentik is ever
   unreachable while local login is off, set `KENER_FORCE_LOCAL_LOGIN=true` temporarily to recover access.

## Alerting

Checked against `src/lib/server/queues/alertingQueue.ts`, `email_notification.ts` and `webhook_notification.ts`
(tag `v4.2.2`, 2026-12-08):

- **Everything to ntfy:** create a `webhook` trigger pointing at `$NTFY_URL/<topic>` (or `$NTFY_URL` with `"topic"` in
  the JSON body) and header `[{"key":"Authorization","value":"Bearer $NTFY_TOKEN"}]`. Attach it to every alert config.
- **Only critical by email (Resend):** create an `email` trigger (uses `RESEND_API_KEY` + `RESEND_SENDER_EMAIL` directly
  via the `resend` SDK when `SMTP_*` is unset) and attach it only to `CRITICAL` alert configurations.
- **Once per problem (with one caveat):** `alertingQueue.ts` tracks active `TRIGGERED` alerts per `(config_id,
  monitor_tag)`. It sends notifications once when consecutive failures reach `failure_threshold`, does not repeat while
  still down, and sends once when consecutive passes reach `success_threshold` (`RESOLVED`). Note that Kener always calls
  `sendAlertNotifications` on both `TRIGGERED` and `RESOLVED`—there is no `send_resolved: false` per-trigger switch
  like Alertmanager's.

## Deploying (part 2, after merge)

1. **Pigsty:** add `pg_user_kener` (copying `pg_password` from `kv/dokploy/kener`) to `kv/general/pigsty`, add the `kener`
   role (`pgbouncer: true`, `pool_mode: session`, `roles: [dbrole_admin]`), add `kener` to `dbuser_owner`'s `roles`, and
   add the `kener` database (`revokeconn: true`) in `ansible/pigsty/pigsty.yml.template`. Run `ansible/pigsty/render.sh`,
   then on `pigsty-1`: `bin/pgsql-user pg-meta kener`, `bin/pgsql-db pg-meta kener`, and
   `bin/pgsql-user pg-meta dbuser_owner`.
2. **Cloudflare DNS:** add a DNS-only `A` record for `kener.<zone>` pointing at the VPS's tailnet address.
3. **Dokploy:** create a Compose service from this repo's `main`, path `apps/vps/kener/compose.yaml`, `autoDeploy` off,
   no Dokploy domain (Traefik labels handle routing), map `.env.example` variables to OpenBao
   `${{vault.<provider>.dokploy/kener:<field>}}`, and enable the OpenBao provider on the project
   (`lab/systems/openbao.md`).
4. **Post-deploy:** verify `https://kener.<zone>/healthcheck` over the tailnet (200) and from the public IP (403), set
   up Authentik OIDC (above), configure alert triggers, and record the deploy in `lab/inventory/services.md` and
   `agents/journal/`.
