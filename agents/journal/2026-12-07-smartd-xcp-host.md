# 2026-12-07 — smartd on the XCP-ng host, alerts to ntfy and email

**Who:** Claude Code (Opus 5.5) with the owner  **Scope:** XCP-ng host  **Mode:** write
**Task:** `agents/plans/home-overhaul.md`, step A6  **Skill:** none

## What changed

- Root on the host got three public keys: the homelab VM key, breakglass and workstation.
  Added through a password login read from OpenBao; nothing was removed.
- `smartd` was already running with `DEVICESCAN -H` and no alerts. It now runs
  `ansible/xcp-ng-host/smartd.conf`, installed by `ansible/xcp-ng-host/deploy.sh` with the alert
  script and a root-only settings file, which holds the ntfy token and Resend's SMTP key (both
  reused from OpenBao). It found 5 disks: the two TrueNAS hard disks, two SATA SSDs and the
  NVMe drive.
- Starting with the new config also turned on attribute autosave on every disk, and automatic
  offline testing on the two hard disks (the SSDs do not support it).

## Snapshot / backup taken

No snapshot exists for the host's own system. The old config is kept beside it as
`/etc/smartmontools/smartd.conf.before-homelab`.

## How it was verified

- `smartd -q showtests` parsed the new config on the host before it replaced the old one, and
  `deploy.sh --check` then reported all three files the same as the repo.
- `/var/log/daemon.log`: "Monitoring 4 ATA/SATA, 0 SCSI/SAS and 1 NVMe devices". `/dev/sda`
  started at 49 °C, logged as over the 45 °C mark.
- `deploy.sh --test`, then once more with `smartd -d`: "Test of /usr/local/sbin/smartd-alert to
  root: successful", and no `smartd-alert` delivery failure in the host's logs.
- `smartctl -H -A` on both hard disks: PASSED, no new errors (`lab/systems/notes/truenas.md`).

## Still open

- The owner has not yet confirmed the two test alerts arrived on ntfy and by email.
- The SSD at 49 °C: watch whether it climbs (alert at 55 °C).

## Follow-up (2026-12-07)

The owner confirmed both test alerts arrived, on ntfy and by email.
