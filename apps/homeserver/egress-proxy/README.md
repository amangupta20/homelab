# Egress proxy: 9router's traffic leaves from home

A plain forward HTTP proxy (Squid) on `proxy-1`, so 9router on the VPS
(`lab/inventory/services.md`, router9) reaches its model providers from the
home internet connection instead of the VPS's cloud address (the owner's
choice). It replaces a WireGuard tunnel container in the router9 stack,
whose far end was on the old Raspberry Pi and went away with it. Deployed by
the second play in `ansible/proxy.yml`.

**Status:** in use: 9router's provider calls go through it
and leave from the home address (`agents/journal/2026-12-04-9router-egress-via-home.md`).

## Address and access

`http://<proxy-1>:8888` on the LAN address only (`lab/inventory/network.md`).
No login: Squid accepts the home subnet and the tailnet range, and the tailnet
policy (kept in `homelab-private`) lets only the VPS node through, to this
port. HTTPS tunnels go to port 443 only; nothing is cached; no `Via` or
`X-Forwarded-For` header is added.

## Files

| File | What it is |
|---|---|
| `compose.yaml` | Canonical's Squid image, pinned by digest |
| `squid.conf` | who may connect, which ports, no cache, logs to `docker logs` |

## Data and backups

None: the proxy keeps no state, and the playbook rebuilds it.

How it was built and its gotchas: `NOTES.md`.
