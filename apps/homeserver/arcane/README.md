# Arcane: the home's container manager

Arcane is a web UI and API for Docker: it deploys Compose projects (also straight
from a git repository), shows containers, logs and images, and backs up volumes.
It replaces Portainer for the home (the owner's choice); step B3 of
`agents/plans/home-overhaul.md` checks it can deploy from git, give a stack a
secret from OpenBao, and back up and restore a volume.

**Status:** running on `docker-1`, deployed by `ansible/docker.yml`
(`agents/journal/2026-12-12-deploy-arcane.md`). Step B3's checks pass
(`agents/journal/2026-12-12-arcane-b3-checks.md`); what they showed is in `NOTES.md`.

- **Address:** `https://arcane.home.<zone>`, through the home proxy on `proxy-1`
  (`apps/homeserver/traefik/routes/arcane.yml.j2`). Port 3552 on `docker-1` is what the proxy reaches.
- **Sign-in:** Authentik only (OIDC, application `arcane`, members of
  `homelab-admins` and `homelab-agents`, who get Arcane's admin role). The built-in
  admin and local passwords are off; how to get in if Authentik is down is in `NOTES.md`.
- **Data:** a local volume `arcane-data` (its SQLite database and settings);
  projects in `/opt/stacks` on `docker-1`; volume backups in `/srv/arcane/backups`.
- **Secrets:** `kv/homelab/arcane` (`encryption_key`, `oidc_client_secret`), written to
  `/opt/arcane/.env` (root only) by the playbook. Fields: `.env.example`.
- **Backups:** nightly, encrypted: every volume on `docker-1`, and Arcane's own data, to
  `/srv/arcane/backups` and Garage (`dockploy/arcane/`), 14 kept; set by
  `ansible/docker.yml` (`lab/systems/backups.md`). The recovery key that opens them is in
  `kv/homelab/arcane`; without it they cannot be read.
