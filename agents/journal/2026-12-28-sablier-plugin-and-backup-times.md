# 2026-12-28 — Sablier plugin raised to v1.6.0, VPS backups spread out

**Who:** Claude Code (Opus 5.5)  **Scope:** Traefik and Dokploy backups on the remote Virtual Private Server, Garage, Hermes  **Mode:** write
**Task:** the owner asked to look into Langfuse's one failed Kener check, then agreed to the plugin upgrade, the backup times (`agents/plans/stagger-vps-backups.md`) and deleting old backup copies  **Skill:** none

## What changed

- **Traefik:** Sablier plugin `v1.4.0` → `v1.6.0` in `/etc/dokploy/traefik/traefik.yml`, Traefik restarted. Why:
  `apps/vps/sablier/NOTES.md`, "Wake-up redirects".
- **Dokploy:** 29 volume backups moved from `0 0 * * *` to one app every 5 minutes, 00:05–01:15 UTC (the plan's
  "Progress" table).
- **Garage:** deleted Sure's two copies in the old folder layout and Uptime Kuma's three oldest (11–13 Dec), which
  Dokploy's keep-14 no longer reaches: since v0.32.0 it writes to `<prefix>/<app>_<service>/`.
- **Hermes:** MCP server `sure` got `keepalive_interval: 86400`. Its default 180 s keepalive kept Sure awake: about
  40 requests an hour to `/mcp` from the VPS, and Sure up 3 days (Traefik's access log, `docker ps`).

## Snapshot / backup taken

`traefik.yml.bak-2026-12-28-sablier-v1.4.0` and `config.yaml.bak-2026-12-28-keepalive` (Hermes) beside the files.
The old backup schedules were all `0 0 * * *` (read from Dokploy's Postgres first).

## How it was verified

- Every VPS app checked answered after the restart; a cold wake of Blinko gave 200.
- Each new backup time read back through `volumeBackups.one`.
- `rclone lsf -R` of the Garage bucket before and after the deletions.

## Still open

- Hermes reads the new keepalive only after `/reload-mcp` (requests still every 3 minutes at 11:49 UTC).
- The first night of the new backup times, and the plan's restore tests (step 3).
- Whether Kener's wake failures stop; and the apps whose backups fail (`agents/decisions/open-questions.md`).
- `apps/vps/sablier/NOTES.md` held its content twice since commit 9edb6d2 (2026-12-25); fixed in this change.
