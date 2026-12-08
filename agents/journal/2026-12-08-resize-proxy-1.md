# 2026-12-08 — proxy-1 resized; Traefik failed to start after the reboot

**Who:** Claude (Opus), with the owner  **Scope:** `proxy-1`, Traefik and Resolvr  **Mode:** write
**Task:** owner: raise `proxy-1`'s disk to 25 GB and its memory, for the home uptime monitor
(`agents/plans/home-overhaul.md`, "Uptime monitoring").  **Skill:** none

## What changed

- `iac/proxy-vm.tf`: dynamic memory 512 MiB to 2 GiB (was 256 MiB to 1 GiB), disk 25 GB (was 10 GB).
  `tofu plan`: 1 to change in place, 0 to add or destroy. The apply restarted the VM; cloud-init grew the
  root partition to fill the disk on boot (`lsblk`, `df -h /`: 23 GB, 14% used).
- **Incident:** after that restart, home routing was down for about four minutes. The Traefik container
  stayed stopped with "Address already in use" (`docker inspect`, `.State.Error`), though nothing listened
  on 80 or 443 (`ss -ltnp`). Traefik has a fixed address, `172.31.250.2`, on the `resolvr` network; Resolvr
  had none, started first at boot and was given `.2` (`docker network inspect traefik_resolvr`). Any
  reboot of `proxy-1` would have done this; it had been up 20 days.
- Recovered by stopping Resolvr, starting Traefik, starting Resolvr. Fixed for good by giving Resolvr a
  fixed address, `172.31.250.3`, in `apps/homeserver/traefik/compose.yaml`, deployed with
  `ansible-playbook proxy.yml` (`--check --diff` first: only the compose file changed).

## Snapshot / backup taken

XO snapshot `proxy-1 before resize 2026-12-08`, taken through the REST API before the apply.

## How it was verified

- The provider's apply raised the maximum but left the dynamic minimum at 256 MiB, while reporting success
  (XO REST API, `memory.dynamic`); the next `tofu plan` still wanted 512 MiB. Set on the host with
  `xe vm-memory-dynamic-range-set min=512MiB max=2GiB`; `tofu plan` then: "No changes". `free -m` on the
  VM: 1965 MB total.
- Rebooted `proxy-1` again after the fix: Resolvr started before Traefik and took `.3`, Traefik kept `.2`,
  every container came up, and `cache.home.<zone>` answered 200, `dns.home.<zone>` 302 to the sign-in.

## Still open

- The XO provider may not set `memory_min` on an update: check `tofu plan` after any apply that changes it.
- The pre-resize snapshot: delete it through the XO UI once the owner is happy.
