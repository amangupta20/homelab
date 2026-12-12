# 2026-12-12 — Arcane's backups to Garage, and a restore off the host

**Who:** agent (Claude Code), asked by the owner  **Scope:** Arcane on `docker-1`; Garage bucket `dockploy`  **Mode:** write
**Task:** owner: Arcane's backups to Garage before the pilot  **Skill:** `agents/skills/back-up-a-service/`

## What changed
- OpenBao `kv/homelab/arcane`: a copy of Dokploy's Garage key (owner: reuse a key that works),
  read from Dokploy's API and never printed.
- Arcane, set by `ansible/docker.yml`: S3 destination `garage` (bucket `dockploy`, prefix
  `arcane/`); nightly volume backups of every volume on `docker-1` (02:30, containers stopped
  for the snapshot) and of Arcane itself (02:15, `docker-1` only), each to local and Garage,
  14 kept. Tier 1 only: the owner has not named Arcane for B2.

## Snapshot / backup taken
None needed: new settings in Arcane and new objects under a new prefix; nothing existing changed.

## How it was verified
- Arcane's own S3 test passed. One run of each: volume and system backups `succeeded`, to
  `local_s3`; `rclone` lists `arcane-volume-backups/` and `arcane-system-recovery/` in Garage.
- Restore off the host, on `agent-1`, with only OpenBao: the volume repository copied from Garage,
  opened by rustic with the recovery key, `check --read-data` clean, `restore latest`: the
  secret's hash equals OpenBao's value, and all 66 ticks from 14:36:26 are there.
- The system backup opens with the same key and holds `arcane.db`. Not restored into a
  running Arcane: that is still untested.
- A second run of the playbook: `changed=0`. Scratch copies and the key copy deleted.

## Still open
- Restoring Arcane itself from its system backup into a throwaway instance.
