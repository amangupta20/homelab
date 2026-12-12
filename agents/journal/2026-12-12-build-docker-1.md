# 2026-12-12 — Build docker-1, the home Docker host (plan step B2a)

**Who:** agent (Claude Code), with the owner  **Scope:** new VM `docker-1` on the XCP-ng host  **Mode:** write
**Task:** `agents/plans/home-overhaul.md`, step B2a  **Skill:** none (`ansible/README.md`, "Adding a host")

## What changed
- `iac/docker-vm.tf`: 4 vCPUs, 50 GB disk on `Nvme`, `.140`, from the Debian 13 template.
  `tofu plan` read by the owner ("1 to add, 0 to change, 0 to destroy"), then applied.
- Memory (owner, 2026-12-08 and 2026-12-12): dynamic 512 MiB to 4 GiB from OpenTofu; static
  512 MiB to 6 GiB set with `xe vm-memory-limits-set`, which refuses while the VM runs, so the
  new VM was shut down for it and started again.
- `ansible/inventory.yml`: in `xcpng` and `lan_cache_clients`. Ran `common.yml`, `xcpng.yml`,
  `cache-client.yml`, then the new `docker.yml` (Debian's Docker 26.1.5 and Compose 2.26.1).
- The GPU goes to a separate `gpu-1` later (owner, 2026-12-12, option A): a VM with a
  passed-through device must boot at its static maximum, and this one does not.

## Snapshot / backup taken
None needed: a new VM, and nothing else changed (`tofu plan`).

## How it was verified
- `xe vm-param-get`: static 512/6144 MiB, dynamic 512/4096 MiB. `tofu plan` afterwards: "No changes".
- `cloud-init status`: done. A second run of all four playbooks: `changed=0` on every play.
- `docker run hello-world` worked; `docker info` lists the cache as the registry mirror, and apt
  reads the cache's mirror lists.

## Still open
- The host has about 4 GiB free (Xen Orchestra REST API, 36 of 40 GiB used), so `docker-1` has
  little room to grow until apps leave `gpu_docker`.
- Step B2b (NAS wait, reconcile timer, boot order) after step B3, Arcane.
