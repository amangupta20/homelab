# VPS apps

Compose stacks that Dokploy deploys on the remote VPS (`lab/systems/vps.md`).
This is the public-facing side: set up `secret-scan.local.toml` with your
domains before writing anything here (`agents/review/secret-scanning.md`).

| Folder | What it does |
|---|---|
| `openbao/` | the secret store (`lab/systems/openbao.md`) |
| `authentik/` | single sign-on for the lab |
| `langfuse/` | trace viewer of the retired hosted AI reviewer |
| `hermes-webui/` | a public chat page for someone without lab access |
| `blinko/` | note-taking app, the test app for the shared Postgres |
| `pg-proxy/` | one address for the shared Postgres on the VPS |
| `cloudbeaver/` | web UI for the shared Postgres, tailnet only |
| `technitium/` | the home DNS cluster's secondary node and fallback resolver, tailnet only |
| `sablier/` | stops idle apps and starts them on the next request |
| `kener/` | uptime monitor and status page on trial, tailnet only |
| `uptime-kuma/` | uptime monitor on trial, tailnet only (`agents/journal/2026-12-08-deploy-uptime-kuma.md`) |

Each folder's README says its state and how you sign in. Only `hermes-webui/`
is known to deploy from this repo's `main`; how Dokploy pulls the rest is in
`agents/decisions/open-questions.md`. Apps still only on Dokploy move in later
(`agents/decisions/remote-vps-in-scope.md`, `lab/inventory/services.md`).
