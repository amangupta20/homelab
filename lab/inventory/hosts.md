---
type: inventory
tags:
  - inventory
  - hosts
  - infrastructure
---

# Hosts — every machine

This file owns the host list. IPs live in `network.md`; services in
`services.md`.

**Source:** every row is from the docs and is not verified against the live
lab, unless its State says `verified: …`. The read-only recon pass fills in
names, sizes and the unknowns.

| Host | Kind | Runs on | Role | OS | State |
|---|---|---|---|---|---|
| XCP-ng host | bare-metal server (Gigabyte B450M DS3H, AMD Ryzen 5 1600, 40 GB RAM; `lab/systems/xcp-ng.md`, "Hardware") | — | hypervisor for every VM | XCP-ng | hardware verified by the owner at the console; role and OS in docs, not verified |
| TrueNAS VM | VM `aaTruenas-core`, 4 CPU / 8 GB; data disks are the two physical disks passed through whole (`lab/systems/truenas.md`) | XCP-ng host | storage; Garage and BorgWarehouse as TrueNAS apps | TrueNAS 25.10.4 | running — verified: TrueNAS API |
| Xen Orchestra | VM `xo-ce`, 2 CPU / 4 GB, 30 GB disk | XCP-ng host | manages VMs and backups (Xen Orchestra built from source) | Debian 13 | running — verified: Xen Orchestra's REST API and SSH |
| cache-1 | VM, 2 CPU, dynamic memory 256 MiB–1.5 GiB, 100 GB disk on `Nvme`; built by OpenTofu (`iac/cache-vm.tf`) | XCP-ng host | the LAN's package and image cache, Artifact Keeper (`apps/homeserver/artifact-keeper/`) | Debian 13 | running — verified: SSH and Xen Orchestra (`agents/journal/2026-11-16-build-cache-1.md`) |
| proxy-1 | VM, 1 CPU, dynamic memory 512 MiB–2 GiB, 25 GB disk on `Nvme`; built by OpenTofu (`iac/proxy-vm.tf`) | XCP-ng host | the home reverse proxy, Traefik (`apps/homeserver/traefik/`) | Debian 13 | running — verified: SSH (`agents/journal/2026-11-18-build-proxy-1-traefik.md`) |
| agent-1 | VM, 4 CPUs, dynamic memory 256 MiB–8 GiB, static maximum 10 GiB, 200 GB disk on `Nvme`; built by OpenTofu (`iac/agent-vm.tf`) | XCP-ng host | coding agents and Orca workers, the owner's AI-assisted development (`agents/plans/home-overhaul.md`, step B0); being set up | Debian 13 | running — verified: Xen Orchestra REST API and SSH (`agents/journal/2026-11-23-agent-1-disk-200.md`) |
| docker-1 | VM, 4 CPUs, dynamic memory 512 MiB–4 GiB, static 512 MiB–6 GiB, 50 GB disk on `Nvme`; built by OpenTofu (`iac/docker-vm.tf`) | XCP-ng host | the home Docker host for every app that does not need the GPU (`agents/plans/home-overhaul.md`, step B2a); runs Arcane and the apps listed for it in `lab/inventory/services.md` | Debian 13 | running — verified: `xe vm-param-get` and SSH (`agents/journal/2026-12-12-build-docker-1.md`) |
| Remote VPS | VPS (Oracle Cloud, Ampere ARM64, 4 CPU / 23 GiB) | Oracle Cloud | always-on, shared and overflow apps via Dokploy; OpenBao and SSO planned (`lab/systems/vps.md`) | Ubuntu 24.04.4 | running — verified: SSH |
| pigsty-1 | VPS (Oracle Cloud, Ampere ARM64, 3 CPU / 18 GB, 150 GB disk, separate account from the Remote VPS) | Oracle Cloud | the second VPS: Pigsty node, and Warren (`lab/systems/warren.md`) (`agents/plans/shared-postgres.md`, `iac/oci/`) | Ubuntu 24.04.5 | running — verified: SSH (`agents/journal/2026-11-06-install-pigsty.md`) |
| Home router | router (Jio AirFiber indoor unit JIDU6411, 4 cores / 512 MB) | — | gateway, DHCP, DNS and Wi-Fi for the home subnet (`lab/systems/router.md`) | OpenWrt (community snapshot build) | running — verified: SSH |
| oob-1 | Raspberry Pi 3 Model B Plus, 1 GB RAM | — | out-of-band way into the home LAN: subnet router on a second Tailscale account; also the home's primary DNS resolver, Technitium (`lab/systems/oob.md`, `apps/homeserver/technitium/`) | Raspberry Pi OS Lite 64-bit (Debian 13) | running — verified: SSH (`agents/journal/2026-11-14-rebuild-oob-pi.md`) |
| gpu_docker | VM, 8 CPU / 6 GB, 200 GB disk, NVIDIA GTX 1050 Ti passed through; hostname `dockergpu` | XCP-ng host | Docker host for the GPU apps and most home apps: Nextcloud AIO, Immich, Jellyfin | Ubuntu 24.04.4 | running — verified: Xen Orchestra's REST API and SSH |
| portainer instance | VM, 3 CPU / 1.5 GB, 40 GB disk | XCP-ng host | Portainer server; Uptime Kuma, wg-easy | Ubuntu 24.04.4 | running — verified: Xen Orchestra's REST API, SSH and the Portainer API |
| NPM-set | VM, 2 CPU / 0.7 GB, 40 GB disk | XCP-ng host | Nginx Proxy Manager, Fail2Ban | Debian 12 | running — verified: Xen Orchestra's REST API, SSH and the Portainer API |
| adguard-docker | VM, 2 CPU / 0.6 GB, 20 GB disk | XCP-ng host | AdGuard Home | Debian 13 | running — verified: Xen Orchestra's REST API, SSH and the Portainer API |
| apt-cache | VM, 2 CPU / 1 GB, 40 GB disk | XCP-ng host | apt-cacher-ng on port 3142; no Docker | Debian 13 | running — verified: Xen Orchestra's REST API and SSH |
| Stopped VMs | `arkserver` (6 CPU / 24 GB) and `zorin os test` (6 / 8 GB), both kept (owner), and one `XOA` (2 / 2 GB). `Minecraft` was deleted (`agents/journal/2026-12-07-delete-minecraft-vm.md`); `Dokploy` and a second `XOA` were already gone | XCP-ng host | not running | various | halted — verified: `xe vm-list` over SSH |

When each row was checked: `lab/inventory/notes/hosts.md`.
