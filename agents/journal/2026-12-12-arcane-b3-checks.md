# 2026-12-12 — Arcane's three checks (plan step B3)

**Who:** agent (Claude Code), asked by the owner  **Scope:** Arcane on `docker-1`, Authentik  **Mode:** write
**Task:** `agents/plans/home-overhaul.md`, step B3: deploy from git, a secret from OpenBao, a volume backup and restore  **Skill:** none

## What changed
- Authentik: `homelab-agents` bound to the `arcane` application (owner); Arcane maps the group
  to its admin role. The agent signed in headlessly once and keeps an API key in OpenBao.
- Arcane: the repo as a Git repository (public, no credentials), a Git Sync of
  `apps/homeserver/arcane-probe/` (every 5 minutes), the secret variable `PROBE_SECRET`, and a
  backup recovery key (OpenBao `kv/homelab/arcane`, field `backup_recovery_key`).
- `ansible/docker.yml`: Arcane's two backup helper images through the LAN cache (it had pulled
  them from ghcr.io, one unpinned); OpenBao values written into Arcane's variables;
  `/opt/stacks` owner-only, since Arcane writes secret variables there in plain text.

## Snapshot / backup taken
None: only new things on a new VM; the probe's data is a test.

## How it was verified
- Git: the sync deployed the probe at the branch's commit `9453ef5`; a sync by hand worked again.
- Secret: the SHA-256 the probe wrote equals the SHA-256 of the value in OpenBao.
- Backup and restore: a backup of `probe-data`, then its files deleted and emptied, then
  Arcane's restore: the hash and the first tick (`14:36:26`) came back, and Arcane restarted the probe.
- A later backup used the cached helper image ("strategy=tools-local") and pulled nothing.
  A second run of `docker.yml`: `changed=0`.

## Still open
- The backups are on `docker-1` only. This restore proves Arcane's mechanism, not a backup
  tier: an S3 destination in Garage, and a restore off the host, are still needed.
- The probe syncs from this pull request's branch; switch it to `main` after the merge.

**Follow-up, 2026-12-12:** after the merge the probe's Git Sync moved to `main`; a sync by hand deployed `ed7089c`.
