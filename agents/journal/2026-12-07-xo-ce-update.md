# 2026-12-07 — xo-ce updated: Debian packages, Xen Orchestra 5.214.2

**Who:** Gemini 4 Hydrogen (High), at the owner's request  **Scope:** Virtual Machine (VM) `xo-ce` (Xen Orchestra)  **Mode:** write
**Task:** routine update of Xen Orchestra and OS packages  **Skill:** none

## What changed

- 42 Debian packages upgraded (`apt-get full-upgrade`) and 1 installed (`linux-image-6.12.121+deb13-amd64`), moving Linux kernel `6.12.117+deb13-amd64` to `6.12.121+deb13-amd64` and Node.js `v24.22.3` to `v24.23.0`; `apt-get clean` cleared downloaded archives.
- Xen Orchestra updated with `/opt/XenOrchestraInstallerUpdater/xo-install.sh --update` (branch `master`): `xo-server` `5.213.0` (`c8d016d8b`) to `5.214.2` (`55df3735b2`, build `xen-orchestra-202612071458`); output logged to `/var/log/xo-update-2026-12-07.log` on the VM.
- Did not remove the oldest build (`xen-orchestra-202509191510`, `1.4G`) because `/opt/xo/xo-proxy` points to it (`xo-proxy.service` is disabled and inactive); the installer removed `xen-orchestra-202606271505` (`1.6G`) and kept the three newest builds (`202610201625`, `202611161435`, `202612071458`).
- Rebooted onto kernel `6.12.121+deb13-amd64` after confirming no pending tasks or running backup jobs via the Representational State Transfer (REST) Application Programming Interface (API).

## Snapshot / backup taken

Xen Orchestra snapshot `xo-ce before update 2026-12-07 (agent)`, taken beforehand and verified in `/rest/v0/vm-snapshots` before and after the update. Remove through the Xen Orchestra web user interface (UI) once stable (`lab/systems/xcp-ng.md`).

## How it was verified

- Before and after reboot: `systemctl is-active xo-server` reported `active`, `/opt/xo/xo-server/package.json` showed `5.214.2`, the web UI returned HTTP `200` (followed redirect), and `/rest/v0/vms` returned HTTP `200` listing all 12 VMs.
- After reboot: `uname -r` `6.12.121+deb13-amd64`, `node --version` `v24.23.0`, `xe-linux-distribution` `active`, and Xen Orchestra's REST API reported `xo-ce`'s IPv4 address (`10.22.33.100`) and new kernel.

## Still open

- Root disk is 85% full (`4.5G` free on `/` per `df -h /`): four builds remain under `/opt/xo/xo-builds/` due to the `xo-proxy` symlink, and `/usr/local/share/.cache/yarn` holds `7.4G` (`du -sh`).
- Snapshot `xo-ce before update 2026-12-07 (agent)` (and `2026-11-16`, still listed) to be removed through the Xen Orchestra web UI once no longer needed.

## Follow-up (2026-12-07)

yarn's cache on `xo-ce` cleared at the owner's request (`yarn cache clean` as root): `/` went from 85% to 58% used
(12 GB free); `xo-server` stayed active and the REST API answered 200 afterwards.
