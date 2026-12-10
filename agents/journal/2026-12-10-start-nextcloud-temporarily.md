# 2026-12-10 — Start Nextcloud again, for now, on the home network only

**Who:** agent (Claude Code), asked by the owner  **Scope:** Nextcloud AIO on `gpu_docker`; home DNS  **Mode:** write
**Task:** owner: bring Nextcloud up for now, local is fine, old links must work  **Skill:** none

## What changed
- Moved `custom_apps/files_archive` (the app that broke the upgrade to 35) out of the
  `nextcloud_aio_nextcloud` volume, kept as a tar file in the owner's home folder on `gpu_docker`.
- Started the containers through AIO's mastercontainer with no backup and no image update
  (`/daily-backup.sh` with `DAILY_BACKUP=0 START_CONTAINERS=1 AUTOMATIC_UPDATES=0`). Nextcloud
  upgraded itself from 34.0.5 to 35.0.2. The daily backup stays off.
- Home DNS answers the old public name with Nginx Proxy Manager's LAN address: a one-record
  Technitium zone in the cluster catalog, added through Technitium's API (not in `ansible/oob.yml`,
  as it is temporary), and the name added to the router's DNS rebind exceptions (`uci`).

## Snapshot / backup taken
XO snapshot `gpu_docker before Nextcloud start 2026-12-10`. The last good Nextcloud backup is the
2026-11-13 Borg archive (plan, "Nextcloud recovered").

## How it was verified
- `occ status`: version 35.0.2, not in maintenance; all ten running containers healthy.
- `dig` against the Pi, the VPS node and the router: all three answer the LAN address.
- `status.php` loads over HTTPS with a valid certificate through Nginx Proxy Manager.
- The owner opened it in a browser (after clearing the browser's own DNS): "looks good for now".

## Still open
- No backup while it runs: the daily backup is off, and the last run failed on the damaged file
  in `imp`. Changes since 2026-11-13 exist only on the live system.
- Not reachable from outside home: the public route to home does not answer. Not looked into yet.
- Remove the DNS zone and the rebind exception when Nextcloud moves (plan step 4).
