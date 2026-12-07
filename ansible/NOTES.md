# Ansible — notes

When each playbook in `README.md` first ran, and what showed it worked.

## First runs

- `base.yml`: against `pigsty-1` on 2026-11-06. A second run changed nothing,
  and its firewall rule survived a reboot.
- `oob.yml`: first ran on 2026-11-14; a second run changed nothing, and its
  settings survived a power cycle.
- `common.yml`: on `xo-ce` and `cache-1` on 2026-11-16; a second run changed
  nothing.
- `xcpng.yml`: on `xo-ce` on 2026-11-16 (7.11.0 to 10.0.0; Xen Orchestra then
  reported agent 10.0.0-1 and the VM's addresses); a second run changed nothing.
  Also on `cache-1` right after it was built (2026-11-16); Xen Orchestra then
  reported agent 10.0.0-1 and its address.
- `cache.yml`: first ran on 2026-11-16
  (`agents/journal/2026-11-16-deploy-artifact-keeper.md`).
- `cache-client.yml`: first ran on `proxy-1` on 2026-11-18: `apt update` then
  fetched its lists from cache-1, a `docker pull` went through the mirror
  (cache-1's log), and a second run changed nothing. On `xo-ce` on 2026-12-07:
  `apt update` fetched Debian's three suites, both `Sources` indices and the
  NodeSource and yarn repositories from cache-1, a package downloaded twice
  went 3.8 MB/s then 16 MB/s, `-e lan_cache=` put it straight back on the
  internet and a normal run returned it, and a second run changed nothing
  (`agents/journal/2026-12-07-xo-ce-lan-cache.md`).
- `proxy.yml`: first ran on 2026-11-18
  (`agents/journal/2026-11-18-build-proxy-1-traefik.md`).
- `agent.yml`: first ran on `agent-1` on 2026-11-22: a full upgrade with one
  reboot, every tool answers `--version`, and a second run changed nothing
  (`agents/journal/2026-11-22-build-agent-1.md`). Its Orca server tasks first ran
  the same day: the server answered `ready` to the owner's paired Orca, an update
  from a release relabelled 1.4.268 to 1.4.269 went through, and a second run
  changed nothing (`agents/journal/2026-11-22-orca-server-agent-1.md`). The
  keyring and `agy` tasks ran the same day: `agy --version` answers 1.5.14 and a
  second run changed nothing (`agents/journal/2026-11-22-agy-agent-1.md`). The web-search
  tasks ran the same day too: pi and OpenCode 2 each answered a live search, and a
  second run changed nothing (`agents/journal/2026-11-22-web-search-agent-1.md`). The
  desktop and OpenBao CLI tasks ran the same day: a connection started the desktop, stopping
  the proxy stopped it, and a second run changed nothing
  (`agents/journal/2026-11-22-agent-1-desktop-orca.md`). The fleet toolchain tasks ran on
  2026-11-23: every tool answers `--version`, and a second run changed nothing
  (`agents/journal/2026-11-23-agent-1-fleet-toolchain.md`).
- Pigsty: `--check` against `pigsty.yml` passed on 2026-11-06.

## History

- The LAN cache check (`.githooks/check-cache-clients.py`) was added on
  2026-11-18, after `proxy-1` was built pulling straight from the internet.
- `~/.ssh/pigsty` was created on the owner's workstation on 2026-11-06.
