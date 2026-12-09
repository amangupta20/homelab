# 2026-12-08 — deployed Kener (uptime-monitor trial, part 2)

**Who:** Antigravity (Gemini 4 Hydrogen High), for the owner  **Scope:** `pigsty-1` (`kener` role and database), Cloudflare DNS, Authentik (`kener` OpenID Connect client), Dokploy project `kener` on the remote Virtual Private Server (VPS), `ansible/pigsty/pigsty.yml.template`, `apps/vps/kener/`, `lab/inventory/services.md`  **Mode:** write
**Task:** Part 2 of the uptime-monitor trial (deploy `apps/vps/kener/` from `main`)  **Skill:** `agents/skills/deploy-on-dokploy/` (steps 6–9, Verify, Afterwards)

## What changed

- **OpenBao:** `kv/general/pigsty` gained `pg_user_kener` (copied from `kv/dokploy/kener` field `pg_password`).
- **Pigsty (`pigsty-1`):** added the `kener` role (`pgbouncer: true`, `pool_mode: session`, `roles: [dbrole_admin]`), added `kener` to `dbuser_owner`'s `roles`, and added the `kener` database (`revokeconn: true`) in `ansible/pigsty/pigsty.yml.template`. `render.sh --check` matched before the edit; after `render.sh`, `bin/pgsql-user pg-meta kener`, `bin/pgsql-db pg-meta kener` and `bin/pgsql-user pg-meta dbuser_owner` each completed with `failed=0`.
- **Cloudflare DNS:** added a DNS-only `A` record for `kener.<zone>` pointing at the VPS's tailnet address (same pattern as `apps/vps/pgadmin/`).
- **Authentik (REST API on the tailnet admin host):** created confidential OAuth2 provider `kener` (`authorization_code` and `refresh_token`, strict redirect URI `https://kener.<zone>/account/oidc/callback`, scopes `openid`, `email`, `profile`), application `kener`, and a policy binding for `homelab-admins`.
- **Dokploy (REST API):** created project and Compose service `kener` pulling `apps/vps/kener/compose.yaml` from this repo's `main` (`autoDeploy` off), mapped all nine variables from `kv/dokploy/kener` (`apps/vps/kener/.env.example`), added the project to the `openbao` vault provider assignments (`lab/systems/openbao.md`), and deployed `main` commit `d4d2214`.
- **Kener configuration (via `/manage/api`):**
  - Created initial local fallback admin (`kener-local@mail.<zone>`, distinct from Authentik user emails so OIDC login will not hit `email_conflict`), configured Authentik OIDC (`https://<authentik domain>/application/o/kener/`, `auto_create_users: true`, `groups_claim: groups`), and mapped `homelab-admins` to `admin`. Local login remains enabled until the owner signs in once via Authentik.
  - Removed the two seeded sample monitors (`earth`, `kener`) and set `siteURL` to `https://kener.<zone>`.
  - Added two alert triggers: webhook `ntfy (kener)` targeting `$NTFY_URL` with `$NTFY_TOKEN` and `"topic": "kener"` in the JSON payload; email `Email (Resend critical)` sending to `alert_email_to` (`kv/general/pigsty`) via `RESEND_API_KEY` and `RESEND_SENDER_EMAIL`.
  - Added four active monitors on the Home page: `authentik` (`https://<authentik domain>/`, HTTP GET following redirects), `openbao` (`https://<bao domain>:8200/v1/sys/health`), `ntfy` (`https://<ntfy domain>/`), and `technitium` (UDP DNS `A` lookup for `cache.home.<zone>` against the VPS's tailnet port 53).
  - Created two alert rules: `CRITICAL` on `authentik`, `openbao`, and `ntfy` (attaching both `ntfy` and `email` triggers); `WARNING` on `technitium` (attaching `ntfy` only).

## Snapshot / backup taken

- None of the VPS: a new service that touches nothing existing (`agents/journal/2026-11-10-deploy-langfuse.md`).
- Before the Pigsty change, checked `sudo -u postgres pgbackrest --stanza=pg-meta info` on `pigsty-1`: status `ok`, full backup `20261207-010002F` (2026-12-07 01:00:02+05:30) and latest incremental `20261207-010002F_20261208-010002I` (2026-12-08 01:00:02+05:30).
- Kener's persistent data (monitors, incidents, images, users, OIDC and alert settings) lives in the shared `pg-meta` PostgreSQL cluster (`kener` database), so its backup is the cluster's pgBackRest backup rather than a separate one (`lab/systems/backups.md`); Redis holds transient BullMQ queue state only.

## How it was verified

- **Dokploy and containers:** deployment finished (`composeStatus=done`, status `done`) on `main` commit `d4d22144f3b5447013ad78ae74645e9aea76f70c`; both `kener` and `redis` containers are `Up (healthy)` (`sudo docker ps` on the VPS).
- **Tailnet vs outside (`curl`, `openssl s_client`):**
  - Over Tailscale: `GET https://kener.<zone>/healthcheck` and `GET https://kener.<zone>/` both returned `200`, serving the Let's Encrypt wildcard certificate (`*.<zone>`).
  - From outside (`--resolve` to the VPS public address): `403`, and `403` with forged `X-Forwarded-For` and `X-Real-Ip` set to a tailnet IP.
- **Authentik OIDC:** `testOidcConnection` succeeded against `https://<authentik domain>/application/o/kener/`. Following `https://kener.<zone>/account/oidc/login` initially failed with `Invalid grant_type for provider` because the new provider's `grant_types` defaulted to `[]`; patching `grant_types` to `['authorization_code', 'refresh_token']` fixed it, and `/account/oidc/login` then redirected (`302`) to Authentik's authorize endpoint (`redirect_uri=https://kener.<zone>/account/oidc/callback`, `scope=openid profile email`) and landed (`200`) on `default-authentication-flow`. Authentik's `check_access` passed for the `homelab-admins` user and failed for a non-member user and `akadmin`.
- **Monitors:** `testMonitor` passed (`UP`) for all four targets, and the first scheduled minute run recorded `UP` (`REALTIME`) in `monitoring_data` for `authentik` (379 ms), `openbao` (20 ms), `ntfy` (83 ms), and `technitium` (36 ms). Technitium is checked via an authoritative `home.<zone>` lookup rather than recursion because `recursionNetworkACL` (`ansible/oob.yml`) returns `REFUSED` to Docker bridge IPs, whereas the synced `home` zone answers authoritatively.
- **Test alerts:** `testTrigger` on `ntfy (kener)` returned HTTP `200`, and message ID `KgbIMkIxgV9V` (`[WARNING] test-monitor TRIGGERED`) was confirmed by polling `https://<ntfy domain>/kener/json?poll=1`. `testTrigger` on `Email (Resend critical)` returned Resend email ID `01a255e9-eb26-7064-9e7b-c6c3ff0e1fe2`, and Resend's API (`GET /emails/...`) confirmed `last_event: delivered` to `alert_email_to`.

## Still open

- Full interactive browser sign-in through Authentik by the owner (`allow_local_login` stays enabled until confirmed).
- Separate restore test of `kener`'s database is not run yet; cluster-level B2 restore is already verified (`agents/journal/2026-12-05-restore-test-pigsty-b2.md`).
