# 2026-12-12 — Arcane's read-only agent on the Ansible hosts

**Who:** agent (Claude Code), asked by the owner  **Scope:** `proxy-1`, `cache-1`, `oob-1`, `agent-1`; Arcane  **Mode:** write
**Task:** owner: show the Ansible-managed hosts in Arcane read-only, until the central monitoring is up  **Skill:** none

## What changed
- New stack `apps/homeserver/arcane-agent/` on all four, by the new `ansible/arcane-agent.yml`:
  Arcane's agent v3.3.1 and a socket proxy (`wollomatic/socket-proxy` 1.13.2) that passes only
  GET and HEAD, both on the host's network, the proxy on loopback only.
- One-use enrollment tokens made through Arcane's API, kept in OpenBao `kv/homelab/arcane-agents`.
- `cache-1` pulls the agent from ghcr.io itself: it is the cache, and the first run failed
  pulling through itself (`connection refused` on its own port 443).

## Snapshot / backup taken
None: a new, separate Compose project on each host; no existing container or file changed.

## How it was verified
- Arcane lists all four as online over a WebSocket, with 2, 7, 10 and 3 containers.
- Arcane's restart of `traefik-goaccess-1` on `proxy-1` failed with "Method Not Allowed"; the
  proxy logged the blocked POST, and the container's uptime (4 days) did not change.
- A direct POST to the proxy answers 405 on all four hosts. A second run of the playbook:
  `changed=0` everywhere.

## Still open
- Remove these agents when the central monitoring is up (steps in the playbook's header).
