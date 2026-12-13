# 2026-12-13 — Step B2b: docker-1 starts its NFS apps whenever TrueNAS comes back

**Who:** agent (Claude Code), asked by the owner  **Scope:** `docker-1`; TrueNAS (a test dataset, its NFS service, one reboot)  **Mode:** write
**Task:** owner: B2b, checked by restarting TrueNAS and `docker-1`  **Skill:** none

## What changed
- TrueNAS: dataset `imp/b2b-test` (1 GiB quota, throwaway) and its NFS share, `docker-1` only,
  root mapped to root.
- `docker-1` (`ansible/docker.yml`): `/usr/local/sbin/docker-reconcile` starts containers that have a
  restart policy and a start error; `nas-wait.service` runs it once TrueNAS's NFS port answers (at
  most 15 minutes); `docker-reconcile.timer` runs it every five minutes. Docker does not wait.
- Arcane probe: a second volume, a Docker NFS volume on the share (NFS 4.2, `hard`), deployed
  from the branch.
- No boot order set: XCP-ng's auto power-on ignores `order` on a single host (forum threads
  with tests by Vates staff); every VM still has order 0 and no delay.

## Snapshot / backup taken
None: a new dataset and share; the reboots wrote nothing.

## How it was verified
- TrueNAS rebooted (API, 12:32 UTC; back 12:36): the probe kept running, its writes paused on the
  hung mount and resumed by themselves, no restart. Immich, Jellyfin, Nextcloud and their SMB
  mounts on `gpu_docker`, Garage and BorgWarehouse all answered afterwards.
- `docker-1` booted with TrueNAS's NFS service stopped: MySpeed, AIOStreams, Homepage and Arcane
  started at once; the probe failed with `connection refused` on its NFS mount. NFS started at
  12:44:26; the NAS wait started the probe at 12:44:33; no error left, writes on NFS resumed.
- Found: with the NFS server down, `docker-1`'s shutdown hung on the `hard` mount (40 s sync,
  then about 3 minutes) before rebooting by itself.

## Still open
- The gate's cold boot of the whole host, with the owner.
- The timer's own run is not watched yet (the NAS wait did the start).
- After the merge, the probe's Git Sync back to `main`.
