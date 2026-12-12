# 2026-12-12 — Deploy Arcane on docker-1 (plan step B3, first half)

**Who:** agent (Claude Code), asked by the owner  **Scope:** `docker-1`, `proxy-1`, Authentik  **Mode:** write
**Task:** `agents/plans/home-overhaul.md`, step B3: Arcane, reachable at home  **Skill:** none

## What changed
- `apps/homeserver/arcane/`: Arcane v3.3.1, pinned by digest, through the LAN cache's
  ghcr remote; deployed by `ansible/docker.yml` with a root-only `.env` from OpenBao.
- OpenBao `kv/homelab/arcane`: a new encryption key and OIDC client secret, generated
  on agent-1 and never printed.
- Authentik: OAuth2 provider and application `arcane` (settings copied from Kener's),
  bound to `homelab-admins` only.
- `proxy-1`: route `arcane.home.<zone>` to `docker-1` port 3552 (`ansible/proxy.yml`).

## Snapshot / backup taken
None: a new app on a new, empty VM; the two Ansible runs added files and changed no
existing ones (`proxy.yml`: `changed=1`, the new route).

## How it was verified
- `docker ps`: healthy. The home address answers 200; `/api/oidc/status` names Authentik.
- A local password login answers 400 "Local authentication is disabled".

## Still open
- The owner's first sign-in, which makes the first admin.
- Step B3's three checks: a stack from git, a secret from OpenBao, a volume backup and restore.
