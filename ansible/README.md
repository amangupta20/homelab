# Ansible — after a machine boots

OpenTofu creates a machine (`iac/`), cloud-init gets it onto the tailnet once at first
boot, and Ansible configures everything inside it from then on. Pigsty is separate: it
has its own playbooks and `pigsty.yml`, and runs after `base.yml`
(`agents/plans/shared-postgres.md`).

When each playbook first ran, and what showed it worked: `NOTES.md`.

## Playbooks

- `base.yml` — Oracle Cloud machines (group `oci`): opens Tailscale's port in the
  image's own firewall and removes unused packages. Runs on `pigsty-1`.
- `oob.yml` — the out-of-band Raspberry Pi (group `oob`, `lab/systems/oob.md`). The Pi
  is not a tailnet machine of the main account, so it is reached by its LAN
  address, from outside through the router's subnet route.

- `common.yml` — every host: `htop` and `btop`. Runs on `xo-ce` and `cache-1`; not yet
  on `pigsty-1` or `oob-1`. It refreshes apt's package lists even under `--check`, because a dry run on a fresh VM
  that never fetched them fails with "No package matching 'htop'" (seen on `cache-1`).
- `xcpng.yml` — VMs on the XCP-ng host (group `xcpng`): the management agent
  `xe-guest-utilities`, a release `.deb` pinned by its SHA-256, so the host sees each VM's
  addresses and memory and Xen Orchestra can shut it down cleanly. Runs on `xo-ce` and
  `cache-1`. It also installs a native systemd unit for the agent (upstream's, with Debian's
  paths), because the `.deb` ships only a SysV script that systemd warns it will
  stop supporting; on both VMs the warning stopped and the agent kept reporting.
- `cache.yml` — `cache-1` only: Docker from Debian, then Artifact Keeper from
  `apps/homeserver/artifact-keeper/` with its secrets from OpenBao
  (`kv/homelab/artifact-keeper`; `agents/journal/2026-11-16-deploy-artifact-keeper.md`).
- `cache-client.yml` — group `lan_cache_clients`: apt's Debian mirrors and Docker's
  registry mirror pointed at cache-1, with Debian's own mirror and Docker Hub as the
  fallback when it is down; `lan_cache: ""` switches a host back to the internet.
  Both apt source forms read one pair of files: the deb822 `debian.sources` on the VMs
  built from code, and the one-line `/etc/apt/sources.list` an older image left, which
  `xo-ce` still has, use the `mirror+file:` lists in `/etc/apt/mirrors/`. Those lists
  mark cache-1 `priority:1` and Debian's own mirror `priority:2`, because a mirror list
  without priorities is a pool apt spreads downloads over — Debian would serve a share
  of every update. A host's apt repositories besides Debian's are pointed at the cache
  from its `lan_cache_vendor_apt` host var (`xo-ce`'s NodeSource and yarn lists).
  An `Acquire::http` proxy in `apt.conf.d` is commented out first, because it would
  send cache-1's own requests past it; on `xo-ce` the old apt-cacher-ng on `apt-cache`
  was set that way and hid the cache completely.
- `proxy.yml` — `proxy-1` only: Docker from Debian, then Traefik from
  `apps/homeserver/traefik/` with the Cloudflare token and the zone from OpenBao
  (`kv/general/cloudflare`; `agents/journal/2026-11-18-build-proxy-1-traefik.md`).
- `agent.yml` — `agent-1` only: a full upgrade, the owner's user `aman`, Docker, Chromium, gh, Tailscale
  (installed, not joined) and mise, which installs Node and the coding-agent harnesses through the LAN cache
  (`files/agent/mise-config.toml`; `agents/journal/2026-11-22-build-agent-1.md`); and Orca's server-only build as
  the owner's user service, which `files/agent/orca-server-update.sh` keeps on Orca's latest release
  (`agents/journal/2026-11-22-orca-server-agent-1.md`); and the Antigravity CLI (`agy`) with an unencrypted
  keyring for its sign-in, kept current by `files/agent/agy-update.sh`
  (`agents/journal/2026-11-22-agy-agent-1.md`); and free web search for the harnesses that lack one of
  their own: pi's `pi-web-access` and OpenCode 2's built-in search on `random`
  (`files/agent/opencode.json`; `agents/journal/2026-11-22-web-search-agent-1.md`); the OpenBao CLI; and a
  TigerVNC and Xfce desktop that starts when someone connects to port 5901
  (`agents/journal/2026-11-22-agent-1-desktop-orca.md`); and the owner's fleet research toolchain
  (`agents/journal/2026-11-23-agent-1-fleet-toolchain.md`).
- `arcane-agent.yml` — the `arcane_agents` group: Arcane's agent behind a read-only socket proxy, so
  those hosts show in Arcane without Arcane deploying there; temporary (`apps/homeserver/arcane-agent/`).
- `docker.yml` — `docker-1` only: Docker and Compose from Debian
  (`agents/journal/2026-12-12-build-docker-1.md`).

## Adding a host

For a home VM built from code, in this order and in the same change that builds it:

1. `iac/<name>-vm.tf`, `./run.sh plan`, the owner reads it, `./run.sh apply`
   (`iac/README.md`).
2. Add the host to `inventory.yml` under `xcpng` **and** to `lan_cache_clients`. Only a
   host that must not use the cache goes in `lan_cache_exempt` instead, with the reason
   as a comment.
3. `ansible-playbook common.yml xcpng.yml cache-client.yml -l <name>`.
4. Then the host's own playbook. Its packages and images now come through cache-1; an
   upstream the cache does not have yet is added first (`agents/skills/add-a-cache-remote/`).

**The LAN cache rule** (owner; `apps/README.md`, `agents/plans/home-overhaul.md` step B00):
every home VM downloads through cache-1, so a package or image leaves home once.
`.githooks/check-cache-clients.py` enforces step 2: the pre-commit hook and CI fail when
a host in `xcpng` is in neither group (`mise run check:cache-clients`). Why it exists:
`NOTES.md`.

## Use

Run from this folder on a machine on the tailnet. `mise install` provides Ansible.

```bash
ansible-playbook base.yml --check --diff   # read this first
ansible-playbook base.yml
```

## Pigsty

`pigsty/pigsty.yml.template` is the config on `pigsty-1` with its secrets and address
replaced by placeholders. `pigsty/render.sh` fills it from `kv/general/pigsty` and writes it
to the node, and applies `pigsty/patch-node.sh` and the alert receiver, for what Pigsty has no
setting for. `--check` compares `pigsty.yml` without changing anything (passed: `NOTES.md`).
A full rebuild from it is **UNTESTED**. Change the template, not the file on the node, then run the
Pigsty playbook for that part. Changing a password means updating OpenBao, rendering and
running the playbook; that was done once, for HAProxy's, with
`./node.yml -l all -t haproxy_config,haproxy_reload`.

## The XCP-ng host

`xcp-ng-host/deploy.sh` installs `smartd`'s config and alert script on the hypervisor itself
(`lab/systems/xcp-ng.md`, "Disk health"). A script, not a playbook: the host's Python is 3.6,
older than ansible-core supports. `--check` says which files differ, `--test` sends one test
alert. Ran once, for the setup (`agents/journal/2026-12-07-smartd-xcp-host.md`).

## Rules

- The inventory names tailnet machines by short name only, so the tailnet's name and
  addresses stay out of this public repo. LAN machines use their LAN address
  (`lab/inventory/network.md`).
- No secrets in this folder. Anything secret is read from OpenBao when it runs.
- Private SSH keys stay on the machine that runs this; the public keys the
  playbooks install are in `files/`. `~/.ssh/pigsty` exists only on the
  owner's workstation (no passphrase, no copy).
- CI checks only the LAN cache rule in `inventory.yml` (above); it does not run or lint
  the playbooks.
