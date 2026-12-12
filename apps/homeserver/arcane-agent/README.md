# Arcane agent: read-only view of the Ansible hosts

Arcane's agent on `proxy-1`, `cache-1`, `oob-1` and `agent-1`, so their containers
(status, logs, images) show in Arcane next to `docker-1`. Ansible stays the only thing
that deploys on these hosts: they run what Arcane itself depends on (the proxy, DNS,
the cache), so Arcane must not change them. Temporary, until the central monitoring is
up; removing it is in `ansible/arcane-agent.yml`'s header.

**Status:** running on all four, deployed by `ansible/arcane-agent.yml`
(`agents/journal/2026-12-12-arcane-read-only-agents.md`).

- **Read-only, enforced on the host:** the agent reaches Docker only through a socket
  proxy that passes GET and HEAD. Starting, stopping, deleting, exec and pulls are
  refused by the proxy (405), whatever Arcane's UI offers. Arcane's roles cannot do
  this: its admins are admins in every environment.
- **What it can still see:** everything Docker shows on a GET, which includes each
  container's environment, so any secret passed as an environment value. Arcane
  admins only (`apps/homeserver/arcane/`).
- **Network:** both containers use the host's network (the Pi's Docker has no NAT for
  bridge networks); the proxy listens on loopback, and the agent opens no port: it
  dials out to Arcane over a WebSocket through the home proxy.
- **Secrets:** a one-use enrollment token per host, in OpenBao `kv/homelab/arcane-agents`
  (one field per host), written to a root-only `.env`. After enrolling, the agent keeps
  its own credentials in its volume `arcane-agent-data`.
- **Backups:** none; nothing in it is worth restoring. A new token re-enrolls a host.
