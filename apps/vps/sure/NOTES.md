# Sure — notes

## Derived from

| Source | Version read | Taken |
|---|---|---|
| `we-promise/sure` `compose.example.yml` | `main`, 2026-12-25 | web + Sidekiq worker + Redis, `/rails/storage`, the Rails environment, `SECRET_KEY_BASE` and the three encryption keys |
| `we-promise/sure` `docs/hosting/docker.md` | `main`, 2026-12-25 | `RAILS_ASSUME_SSL` behind a TLS proxy, `APP_DOMAIN` and `ALLOWED_HOSTS`, `/up` exempt from the Host check |
| `we-promise/sure` `docs/hosting/oidc.md` | `main`, 2026-12-25 | `OIDC_*`, `AUTH_LOCAL_LOGIN_ENABLED=false` with `AUTH_LOCAL_ADMIN_OVERRIDE_ENABLED=true` (its example 4.3) |
| `we-promise/sure` `docs/hosting/mcp.md` | `main`, 2026-12-25 | `/mcp` endpoint, `MCP_API_TOKEN` + `MCP_USER_EMAIL` |
| Dokploy template `blueprints/sure/docker-compose.yml` | `main`, 2026-12-25 | the `/up` health check with `X-Forwarded-Proto: https` |
| `ghcr.io/we-promise/sure` | `2026.12.9` (stable, released 2026-12-10) | amd64 and arm64 in the manifest list |

## Choices that differ from the sources

- **Postgres on the shared cluster**, not a `db` service in the stack (and no `db-version-check`): backups,
  monitoring and restores come from Pigsty, and only the app sleeps under Sablier. Session pooling in PgBouncer,
  because Rails uses prepared statements. `pgcrypto` is a trusted extension, so the database owner creates it
  during the first migration.
- **Redis with a password and `noeviction`**, on a network of its own (as Langfuse's).
- **No `dns:` override.** Upstream pins public DNS servers for an IPv6 problem reaching Yahoo Finance; not seen here yet.
- **Sure's own backup services are left out**: Pigsty backs up Postgres, and Dokploy backs up `sure-storage`.
- **AI features off** (no `OPENAI_*`): Hermes is the owner's assistant.
- **Traefik labels in the compose file** instead of a Dokploy domain, so the Sablier middleware is in code (as Langfuse).

## Sign-in

Authentik: an OAuth2/OpenID provider and an application with slug `sure`, redirect URI
`https://sure.app.<zone>/auth/openid_connect/callback`, scopes `openid email profile`, bound to the owner's
group only. The first account Sure makes is super-admin by itself (seen 2026-12-25), so no console step was
needed. Sign-up is closed (`ONBOARDING_STATE=closed`): Sure's sign-up page checks only that setting, not
`AUTH_LOCAL_LOGIN_ENABLED` (`app/controllers/registrations_controller.rb`, `main`, 2026-12-25), and an account
made through Authentik skips it (`oidc_accounts_controller.rb`). The first sign-in creates the owner's account (`AUTH_JIT_MODE=create_and_link`); then make it
super-admin in a Rails console (`User.find_by(email: ...).update!(role: :super_admin)`, `docs/hosting/oidc.md`
§3.5), which also allows the local-password fallback.

## Settings made in the app (not in code)

- Securities providers `yahoo_finance,mfapi` (Indian mutual-fund NAVs) and exchange rates from `yahoo_finance`:
  the default was Twelve Data, which needs a key. Set 2026-12-25 with `bin/rails runner` in the web container
  (`Setting.securities_providers = "yahoo_finance,mfapi"`, `Setting.exchange_rate_provider = "yahoo_finance"`); also
  in Settings → Self-hosting.
- AI chat stays off.

## Hermes

Hermes (`hermes-agent` on the VPS) has an MCP server `sure` in its `config.yaml`: the public `/mcp` URL, so a call
wakes Sure through Sablier, `connect_timeout: 150` for that wake, and `Authorization: Bearer ${MCP_SURE_API_KEY}`,
with the token in Hermes's own `.env` (same value as `kv/dokploy/sure`, `mcp_api_token`). Written with Hermes's
`_save_bearer_auth_token` and `_save_mcp_server` (`hermes_cli/mcp_config.py`), as `hermes mcp add --auth header`
does. Do not print `_get_mcp_servers()`: it returns the headers with the token filled in. `hermes mcp test sure`
lists the tools; a running Hermes picks them up after `/reload-mcp` or in a new session.

To rotate the token: a new value in `kv/dokploy/sure` and in Hermes's `.env`, then redeploy Sure in Dokploy.

## Monitors

Kener `sure` and Uptime Kuma `Sure` check `https://sure.app.<zone>/up` twice a day, 150 s timeout, in Sure's slots
(`apps/vps/sablier/NOTES.md`, "Scheduled wakes"). Homepage reads the `sleeper-check` (`sure` in its `SLEEPERS`).

## Backups

- Postgres: Pigsty's `pg-backup` schedule covers the `sure` database like the others.
- `sure-storage`: Dokploy volume backup `sure-storage-backup` to the Garage destination, `10 1 * * *` UTC (outside
  the 00:00 minute when every other Dokploy backup runs), 14 kept, **`turnOff: false`**: stopping the app for the
  capture would wake it, and the volume holds only uploaded files. In Garage it is under
  `dockploy/sure/sure-skzavb_web/` (`<prefix>/<app name>_<service>/`) since Dokploy v0.32.0 (updated itself
  2026-12-25 11:34 UTC; `docker service ls`); the first two copies, from v0.31.0, are under
  `dockploy/sure-skzavb_web/sure/`. Listed with `rclone lsf -R` on 2026-12-28.
  Restore tested 2026-12-25 from Garage on agent-1 (`agents/journal/2026-12-25-deploy-sure.md`).

## Deploying

1. **Pigsty:** `pg_user_sure` in `kv/general/pigsty` (same value as `kv/dokploy/sure` `pg_password`); the `sure`
   role and database in `ansible/pigsty/pigsty.yml.template`; `sure` in `dbuser_owner`'s roles. Run
   `ansible/pigsty/render.sh`, then on `pigsty-1`: `bin/pgsql-user pg-meta sure`, `bin/pgsql-db pg-meta sure`,
   `bin/pgsql-user pg-meta dbuser_owner`.
2. **OpenBao:** every field of `.env.example` at `kv/dokploy/sure`.
3. **Authentik:** the provider and application above.
4. **Dokploy:** a Compose service from this repo's `main`, path `apps/vps/sure/compose.yaml`, auto-deploy off,
   no Dokploy domain, environment as `${{vault.<provider>.dokploy/sure:<field>}}`.
   A new Dokploy project must also be added to the `openbao` provider's assignments (`lab/systems/openbao.md`), or
   the deploy fails right after the clone.
5. **After the first start:** sign in, make the account super-admin, set the providers above, add the monitors
   and Homepage entry, and run the volume backup once.
