# 2026-12-31 — Warren: settings backed up, monitors, and the hosted reviewer cleaned up

**Who:** Claude Code (Opus)  **Scope:** Warren on `pigsty-1`, OpenBao, Uptime Kuma, Kener, a timer on agent-1, GitHub  **Mode:** write
**Task:** finish what `2026-12-31-install-warren.md` left open; the owner: "old reviewer just clean it up"  **Skill:** none

## What changed

- **Backup:** Warren's settings, keys, systemd files and AppArmor profile are in OpenBao, `kv/homelab/warren-config`, so they
  go to Garage and B2 with OpenBao's nightly snapshot.
- **Monitors:** Uptime Kuma (alerts to ntfy) and Kener have a `Warren` heartbeat monitor. The VPS and `pigsty-1` cannot reach
  what they would need for a direct check, so a systemd user timer on agent-1 (`warren-heartbeat`) opens the page through the
  home proxy every minute and reports to both. If agent-1 is down, Warren shows as down too.
- **Homepage** has a Warren entry.
- **Update:** Warren went from rc38 to rc39 the same night, and its settings were saved again afterwards.
- **Hosted reviewer:** 15 open lesson pull requests closed, its Actions secrets and variable removed from this repository,
  `prime-reviewer` and `prime-reviewer-action` archived (read-only, not deleted).

## Snapshot / backup taken

Before the clean-up, copies on agent-1 of both repositories with all pull requests, and of the reviewer's B2 bucket
(1,284 files, 73 MB; `rclone check --size-only` found no difference). The bucket itself is untouched.

## How it was verified

- **Backup:** read back from OpenBao on agent-1 and unpacked: 16 files, every SHA-256 equal to the live file. OpenBao's own
  restores from Garage and B2 were tested before (`lab/systems/backups.md`).
- **Monitors:** both list Warren as up from the timer's reports; with a wrong address the check fails and reports nothing.

## Still open

- No Warren was started from the saved settings, and its bucket at OVHcloud has no second copy.
- An alert for a stopped Warren was not provoked. In Kener the monitor has no alert attached: its API has no call for that.
- The old bucket: Langfuse's importer still reads it, and it is the only source to rebuild Langfuse's traces from. For the owner.
