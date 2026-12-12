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
- **Authentik's provider needs its grant types.** Created through the API without
  `grant_types`, the provider allowed none, and every sign-in came back "The request
  is otherwise malformed" (Authentik's log: "Invalid grant_type for provider"). Fixed
  with `["authorization_code", "refresh_token"]`, as Kener's provider has. Set it on
  any OAuth2 provider made through the API.
