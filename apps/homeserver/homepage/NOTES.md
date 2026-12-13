# Homepage: notes

## Derived from

| Source | Version read | Taken |
|---|---|---|
| gethomepage.dev, installation (Docker) | docs for v2.10.0, read 2026-12-13 | port 3000, `/app/config`, `HOMEPAGE_ALLOWED_HOSTS` |
| gethomepage.dev, widgets for Arcane, Portainer, TrueNAS, Authentik, MySpeed | read 2026-12-13 | each widget's fields |
| Research by two agents (owner's private repo, `research/dashboards-2026-12-13/`) | 2026-12-13 | the choice: Homepage first, Homarr second |

Differs from the docs: Docker is reached through a read-only socket proxy instead of the
socket itself, and the config is a named volume filled from a private repo.

## Quirks

- **Allowed hosts.** Homepage answers 400 for any other Host header, so a direct check
  needs `Host: homepage.home.<zone>`.
- **Tailnet names need Technitium.** The home router's resolver drops answers that point
  at tailnet addresses, so the container asks Technitium on `oob-1` first (`dns:` in
  `compose.yaml`); with the router alone, Kener, Uptime Kuma (VPS) and OpenBao showed down.
- **A new forward-auth provider takes about a minute** to reach the home outpost; until
  then the address answers 400 instead of 302.
- **Sleeping apps** (pgAdmin, CloudBeaver, Blinko) have no status check: a check would
  wake them.
