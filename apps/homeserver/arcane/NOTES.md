# Arcane: notes

Sources, choices and gotchas behind `README.md`. Read or measured on 2026-12-12
unless a line says otherwise.

## Derived from

| Source | Version read | Taken |
|---|---|---|
| getarcane.app/docs: installation, environment variables, SSO, reverse proxy, backups, Git Sync | docs for v3.3.1 | the Compose shape (socket, `/app/data`, projects folder at the same path), the `ARCANE_*` variables |
| github.com/getarcaneapp/arcane releases | v3.3.1, published 2026-12-11 | the image tag; the digest from `docker buildx imagetools inspect` |

## Choices

- **Sign-in only through Authentik**, as for Kener: `ARCANE_DEFAULT_ADMIN_DISABLED`
  and `ARCANE_AUTH_LOCAL_ENABLED=false`. Checked: a local login gets 400 "Local
  authentication is disabled". The first sign-in of a `homelab-admins` member gets
  the admin role through `ARCANE_OIDC_ROLE_MAPPINGS`. Until someone signs in, the log
  shows "RBAC global admin guard failed": no user holds the admin role yet.
- **Getting in without Authentik:** set `ARCANE_DEFAULT_ADMIN_DISABLED` to `false` and
  `ARCANE_AUTH_LOCAL_ENABLED` to `true` in `/opt/arcane/compose.yaml` on `docker-1`, and
  `docker compose up -d`; the generated password is in the container's
  `/app/data/initial-admin-password`. **UNTESTED.** Put both back afterwards.
- **No forward-auth in front:** Arcane does its own OIDC, and its agent tunnel and
  WebSockets would need exceptions. The Authentik application binding keeps it to
  `homelab-admins` and, allowed by the owner on 2026-12-12, the agent group
  `homelab-agents`; both map to Arcane's admin role. The agent signs in headlessly
  once and keeps an API key in `kv/homelab/arcane`, field `api_key`.
- **The encryption key** is 32 random bytes given as `hex:<64 hex characters>`, so
  Arcane uses it as the key itself instead of deriving one from a passphrase.
- **Trusted proxies:** only `proxy-1`, so forwarded headers from anywhere else are ignored.
- **The projects folder** is mounted at the same path inside and outside
  (`/opt/stacks`), as the docs require, so relative paths in a project's Compose file
  mean the same to Arcane and to the Docker daemon.
- **The image** comes through the LAN cache's ghcr remote, pinned by digest.

## What step B3 showed (`agents/journal/2026-12-12-arcane-b3-checks.md`)

- **Deploy from git:** a Git Sync reads one folder of this public repo without credentials
  and runs `docker compose up` on change; polling, every 5 minutes for the probe.
- **Secrets:** no OpenBao support. `ansible/docker.yml` reads each value from OpenBao and
  writes it to Arcane as a secret global variable (list `arcane_secret_variables`); stacks
  use it as `${KEY}`. Arcane keeps it encrypted in its database but also writes every
  variable in plain text to `/opt/stacks/.env.global`, which is why `/opt/stacks` is
  owner-only. It cannot read a secret back, so the task writes every value on every run.
- **Volume backups:** encrypted rustic snapshots, here to `/srv/arcane/backups`; restore
  stops the stack, replaces the volume's files and starts it again. They need a recovery
  key, kept in OpenBao (`kv/homelab/arcane`, field `backup_recovery_key`); without it the
  backups cannot be read.
- **Helper images:** backups run in `ghcr.io/getarcaneapp/tools:latest` and
  `ghcr.io/rustic-rs/rustic:v0.12.0`, which Arcane pulls itself straight from ghcr.io. It
  prefers a local copy, so the playbook pulls both through the cache by digest and tags
  them with those names. Check both on every Arcane upgrade.
- **Garage:** Dokploy's Garage key (copied to `kv/homelab/arcane`), prefix `arcane/` in bucket
  `dockploy`. Volume backups land in `arcane-volume-backups/<id>/`, Arcane's own in
  `arcane-system-recovery/`; both are plain rustic repositories that the recovery key opens
  with the rustic CLI, without Arcane (tested 2026-12-12, `agents/journal/2026-12-12-backup-arcane.md`).
  The system policy covers `docker-1` only (`selectionMode: allowlist`, the other values are
  `all` and `blocklist`): the read-only hosts cannot run a backup. A volume policy needs
  `volumeNames` even when empty, and Arcane refuses its own read-only fields
  (`s3DestinationName`) when they are sent back.
- **API traps:** several POST endpoints need a query `action` (`?action=generate` for the
  recovery key, `?action=restore` for a volume restore, `?action=sync` for a sync); without
  it they answer 400 "invalid action". The full API is at `/api/openapi.json`.
- **Authentik's provider needs its grant types.** Created through the API without
  `grant_types`, the provider allowed none, and every sign-in came back "The request
  is otherwise malformed" (Authentik's log: "Invalid grant_type for provider"). Fixed
  with `["authorization_code", "refresh_token"]`, as Kener's provider has. Set it on
  any OAuth2 provider made through the API.
