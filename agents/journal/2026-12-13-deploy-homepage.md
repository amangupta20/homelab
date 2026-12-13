# 2026-12-13 — Deploy Homepage on docker-1, every service on one page

**Who:** agent (Claude Code), asked by the owner  **Scope:** Homepage on `docker-1`; Authentik; home proxy; Arcane; owner's private repo  **Mode:** write
**Task:** owner: the start page from scratch, with everything in the repo  **Skill:** `agents/skills/migrate-a-home-app/` (steps 1–4, 6, 7; nothing to move)

## What changed
- `docker-1`: stack `homepage` (Homepage v2.10.0 and a read-only socket proxy), from
  `apps/homeserver/homepage/` through an Arcane Git Sync.
- Its config, written fresh: 40 services in four groups (media and apps, home infrastructure,
  VPS, VPS apps), from `lab/inventory/services.md` and the addresses read from the home
  routes, Dokploy's domains and the VPS's Traefik. Kept in the owner's private repo,
  copied into the `homepage_config` volume by its script. Left out: idle Dokploy projects,
  Ollama (it listens on `gpu_docker` only) and services without an address.
- Arcane: four variables for widget keys, reused from OpenBao (Arcane, Portainer, TrueNAS,
  Authentik), through `ansible/docker.yml`.
- Authentik: proxy provider and application `homepage-home`, `homelab-admins` only, on the
  outpost `home`. `proxy-1`: route `homepage.yml`.

## Snapshot / backup taken
None needed: a new app; existing services only gained a reader.

## How it was verified
- Through the home proxy: 302 to Authentik when not signed in (after about a minute; 400
  before the outpost loaded the provider).
- Rendered in headless Chromium on `agent-1` against `docker-1`: the widgets for MySpeed,
  TrueNAS (pools, uptime, alerts), Arcane, Portainer and Authentik show live numbers; the
  container status of AIOStreams and MySpeed shows; every status check is green except Kimai
  (its root answers 404).
- Kener, Uptime Kuma (VPS) and OpenBao first showed down: the router's resolver drops answers
  pointing at tailnet addresses. With Technitium first in the container's DNS, all three
  answer from inside the container.

## Still open
- Widgets that need new keys (Immich, Jellyfin, Technitium, Uptime Kuma, Nextcloud) and
  custom widgets for apps Homepage lacks.
- Docker status for the other hosts: their socket proxies listen on loopback only.
- Retiring the old Homepage on `gpu_docker` (the owner's call); the Git Sync to `main`.
