# 2026-12-13 — Move MySpeed to docker-1, the pilot

**Who:** agent (Claude Code), asked by the owner  **Scope:** MySpeed: `gpu_docker` → `docker-1`; Authentik; home proxy  **Mode:** write
**Task:** owner: the pilot (plan step B5) with MySpeed  **Skill:** none yet; this move wrote `agents/skills/migrate-a-home-app/`

## What changed
- `docker-1`: stack `myspeed` from `apps/homeserver/myspeed/`, deployed by Arcane through a
  Git Sync (fetch only, then started by hand); volume `myspeed_data` copied from `gpu_docker`.
- `gpu_docker`: container `MySpeed` stopped, restart policy `no`; its volume `myspeed` kept.
- Authentik: proxy provider `myspeed-home` (forward-auth, copied from `dns-home`), application
  `myspeed-home` bound to `homelab-admins`, added to the outpost `home`.
- `proxy-1`: route `myspeed.yml` rendered by `ansible/proxy.yml`. The same run re-rendered
  `arcane.yml`, whose comment had changed in the repo since it was deployed.

## Snapshot / backup taken
A copy of the volume (`tar`) on `agent-1`, taken from the running container before the move,
plus the old volume itself, untouched. Both kept until the restore below worked.

## How it was verified
- Before: 700 tests from 2026-11-13 16:00 to 2026-12-12 19:00 UTC, `PRAGMA integrity_check` ok.
- Copy (old app stopped 19:29 UTC): `storage.db` SHA-256 identical on both sides.
- After start: settings and the newest test (19:00) through MySpeed's API on `docker-1`. The
  first start took about two minutes: it downloads its speedtest programs, and one download
  timed out on a GitHub address no home machine reached; Docker restarted it and it worked.
- The address answers 302 to Authentik, the API included, when not signed in.
- Arcane's volume backup run by hand: `succeeded` to `local_s3`. On `agent-1`, the repository
  copied from Garage: `rustic check --read-data` clean, snapshot of `myspeed_data` restored,
  integrity ok, 700 tests, same first and last. Scratch copy and key file deleted.
- 20:00 UTC: the hourly test ran on `docker-1` as #3594, after #3593 on `gpu_docker`.

## Still open
- Point the Git Sync at `main` after the merge.
- Retiring the old container and volume on `gpu_docker`: the owner's call (plan step B1).

## Follow-up 2026-12-13

PR #177 merged; the Git Sync now follows `main` (`PATCH` on the sync, not `PUT`, which answers 404), synced at the merge commit without recreating the container.
