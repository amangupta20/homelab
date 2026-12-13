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
- **Sleeping apps** (Langfuse, pgAdmin, CloudBeaver, Blinko; Sablier on the VPS) have no
  status check: Homepage checks every 30 seconds while the page is open
  (`src/components/services/site-monitor.jsx`, read 2026-12-13), with no per-service
  interval, and each check would keep the app awake. Langfuse had one and stayed up.
  Instead `sleeper-check` in this stack checks each once a day at 00:30 UTC (150 s
  timeout, for the wake-up) and keeps the result in volume `sleeper-results`; the app's
  widget and status dot read it (`http://sleeper-check:8080/<name>`: 200 when the last
  check found it up, 503 otherwise). A new sleeping app goes in its `SLEEPERS`.
  CloudBeaver is not in it: Authentik's forward-auth runs before Sablier on its route, so
  a check without a sign-in reaches only Authentik (0.5 s, never woke it, 2026-12-13). The script sits in `command` as `python -c` because Arcane copies only
  `compose.yaml` to the host and refused an inline `configs:` entry ("`file` is the sole
  supported option", 2026-12-13).
