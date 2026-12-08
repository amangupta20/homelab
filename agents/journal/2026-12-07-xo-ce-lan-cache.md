# 2026-12-07 — xo-ce joined the LAN cache

**Who:** pi, a dispatched worker  **Scope:** VM `xo-ce` (Xen Orchestra), cache-1's remotes  **Mode:** write
**Task:** the owner stopped planning to replace `xo-ce`, so it should stop being the LAN cache's exception  **Skill:** `agents/skills/add-a-cache-remote/`

## What changed

- cache-1: two apt remotes, `nodesource-apt` and `yarn-apt` (15 GB cap, 20 idle days), made by
  `apps/homeserver/artifact-keeper/cache-remotes.sh` from `remotes.txt`.
- `xo-ce`, through `ansible/cache-client.yml` (in `lan_cache_clients` now): `/etc/apt/sources.list` written
  whole — it is a one-line file, not the deb822 `debian.sources` the other VMs have — pointing at the same
  `/etc/apt/mirrors/` lists through `mirror+file:`; NodeSource's and yarn's lists pointed at the cache from the
  new `lan_cache_vendor_apt` host var; `/etc/apt/apt.conf.d/proxy` (the old apt-cacher-ng) commented out —
  without that, every request went through `.254` whatever the source lines said.
- The mirror lists now mark cache-1 `priority:1` and Debian's own mirror `priority:2`, for every client: a list
  without priorities is a pool apt spreads downloads over, so Debian had been serving part of each update
  (`apps/homeserver/artifact-keeper/NOTES.md`, "Quirks"). `proxy-1` and `agent-1` were rerun with it.

## Snapshot / backup taken

None: the task forbade one. The old `/etc/apt/sources.list` and apt proxy file stay beside the new as
`<name>.<timestamp>~`; `-e lan_cache=` reverts the lot.

## How it was verified

- A full `apt-get update` after clearing `/var/lib/apt/lists` made 17 HTTP(S) requests, every one to
  `10.22.33.137` and none to `deb.debian.org` (`Debug::Acquire::http/https=1`, `Host:` headers counted), twice;
  `apt-get check` clean; `apt-get -s dist-upgrade` 0 to change; a package fetched twice went 3.8 then 16 MB/s.
- Fallback: `-e lan_cache=http://10.22.33.199` (no host) wrote a dead first mirror, and `apt-get update` then fetched Debian's InRelease from `deb.debian.org`, exit 0; a normal run put it back.
- `--check --diff` changed nothing on `xo-ce`, `proxy-1` and `agent-1` once all three had the new lists.
- Xen Orchestra: web UI `/signin` 200, `xo-server` and redis active, and the REST API listed 12 VMs including
  `xo-ce`, `cache-1`, `proxy-1` and `agent-1`, plus the host (`/rest/v0/vms?fields=name_label`, the token as the
  `authenticationToken` cookie, as `iac/templates/debian-13.sh` uses it).

## Still open

- `xo-ce` had rebooted at 15:10 UTC, before this work, and a snapshot `xo-ce before update 2026-12-07 (agent)`
  exists on the host, so someone else was updating that day. Neither was touched here.
- Xen Orchestra's updater (`xo-install.sh --update`) still clones `github.com/vatesfr/xen-orchestra` and fetches
  npm packages itself, which is not apt and not the cache's.
