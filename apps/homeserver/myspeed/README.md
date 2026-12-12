# MySpeed

Runs an internet speed test every hour and keeps the history, so a slow line can be
shown with numbers. The first home app moved to `docker-1`, as the pilot of
`agents/plans/home-overhaul.md` (step B5).

- **Runs on:** `docker-1`, deployed by Arcane (`apps/homeserver/arcane/`) through a Git
  Sync of this folder. Port 5216 on the LAN, for the home proxy.
- **Address:** `https://myspeed.home.<zone>`, home network and tailnet only.
- **Sign-in:** Authentik forward-auth on the home proxy, members of `homelab-admins`
  (Authentik application `myspeed-home`); MySpeed's own password is not set.
- **Data:** volume `myspeed_data`: `storage.db` (SQLite: settings and every test) and
  the server lists. Moved from `gpu_docker` (`NOTES.md`).
- **Secrets:** none.
- **Backups:** Arcane's nightly volume backup, to `docker-1` and Garage, 14 kept
  (`lab/systems/backups.md`). Restore tested (`NOTES.md`).
- **Settings:** in its web UI (test schedule, Ookla server); they live in `storage.db`.
