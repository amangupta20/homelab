# Homeserver apps

Compose stacks on home machines. Ansible deploys each from this folder.

| Folder | What it does | Deployed by |
|---|---|---|
| `artifact-keeper/` | the LAN's apt and container image cache, on `cache-1` | `ansible/cache.yml` |
| `traefik/` | the reverse proxy for `<app>.home.<zone>`, on `proxy-1` | `ansible/proxy.yml` |
| `egress-proxy/` | a forward proxy so 9router on the VPS reaches its providers from the home connection, on `proxy-1` | `ansible/proxy.yml` |
| `arcane-agent/` | Arcane's read-only view of `proxy-1`, `cache-1`, `oob-1` and `agent-1` (temporary) | `ansible/arcane-agent.yml` |
| `arcane-probe/` | a test stack for Arcane's checks, on `docker-1` | Arcane (Git Sync) |
| `arcane/` | the home's container manager, on `docker-1` | `ansible/docker.yml` |
| `technitium/` | the home's DNS resolver with ad and tracker blocking, on `oob-1` (the Raspberry Pi, not a VM) | `ansible/oob.yml` |

The other home stacks still live only inside Portainer and move here one at a
time (`agents/plans/home-overhaul.md`). Arcane deploys from this folder,
starting with `arcane-probe`, since step B3 of that plan checked it (the owner's choice).
