# 2026-12-07 — xo-ce joined the LAN cache

**Who:** pi, a dispatched worker  **Scope:** VM `xo-ce` (Xen Orchestra), cache-1's remotes  **Mode:** write
**Task:** the owner stopped planning to replace `xo-ce`, so it should stop being the LAN cache's exception  **Skill:** `agents/skills/add-a-cache-remote/`

## What changed

- cache-1: two apt remotes, `nodesource-apt` and `yarn-apt` (15 GB cap, 20 idle days), made by
  `apps/homeserver/artifact-keeper/cache-remotes.sh` from `remotes.txt`.
- `xo-ce`, through `ansible/cache-client.yml` (in `lan_cache_clients` now): `/etc/apt/sources.list` rewritten
  whole — it is a one-line file, not the deb822 `debian.sources` the other VMs have — cache-1 first, Debian's own
  mirror second, for `trixie`, `trixie-updates` and `trixie-security`, `deb` and `deb-src`; NodeSource's and
  yarn's lists pointed at the cache from the playbook's new `lan_cache_vendor_apt` host var; and
  `/etc/apt/apt.conf.d/proxy` (`Acquire::http { Proxy "http://10.22.33.254:3142"; }`, the old apt-cacher-ng)
  commented out — without that, every request went to `.254` whatever the source lines said. `daemon.json` too,
  which nothing reads: no Docker on the VM.

## Snapshot / backup taken

None: the task forbade one. The old `/etc/apt/sources.list` stays beside the new as `sources.list.<timestamp>~`
and the apt proxy file as `proxy.<timestamp>~`; `-e lan_cache=` reverts the lot.

## How it was verified

- `apt-get update` fetched all three Debian suites, both `Sources` indices and both vendor repositories from
  `10.22.33.137`; `apt-get check` clean; `apt-get -s dist-upgrade` had 0 to change.
- One package twice: 535 kB at 3.8 MB/s, then 16 MB/s from the cache. Fallback: a throwaway sources file with an
  unreachable mirror first and Debian's own second fetched from Debian, exit 0 with one warning.
- `-e lan_cache=` put it back on the internet and a normal run returned it; a run after that changed nothing.
- Xen Orchestra: `xo-server` and redis active, `/signin` answered 200 "Xen Orchestra", the REST API answers, and
  xo-server holds an established xapi session to the pool (`ss -tn`). Listing VMs through the API was blocked by
  the token, below.

## Still open

- The XO token in `kv/homelab/xo` no longer authenticates: `agents/decisions/open-questions.md`.
- `xo-ce` had rebooted at 15:10 UTC, before this work, and a snapshot `xo-ce before update 2026-12-07 (agent)`
  exists on the host, so someone else was updating it that day. Neither was touched here.
