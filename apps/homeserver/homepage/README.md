# Homepage

The one start page for every service, home and VPS: a link, a live status dot and, where
Homepage has one, a widget with the app's own numbers.

- **Runs on:** `docker-1`, deployed by Arcane (`apps/homeserver/arcane/`) through a Git
  Sync of this folder. Port 3010 on the LAN, for the home proxy.
- **Address:** `https://homepage.home.<zone>`, home network and tailnet only.
- **Sign-in:** Authentik forward-auth on the home proxy, members of `homelab-admins`
  (Authentik application `homepage-home`). The page names every service, so it is
  admin-only.
- **Config:** not in this repo, because it lists every address. Its source is the
  owner's private repo (`homepage/`), copied into the `config` volume by a script there.
  Agents keep it in step with `lab/inventory/services.md`.
- **Secrets:** widget keys reach Homepage as `HOMEPAGE_VAR_*` variables from Arcane,
  filled from OpenBao by `ansible/docker.yml`. Existing keys are reused (Arcane's,
  Portainer's, TrueNAS's, Authentik's); Homepage calls the APIs from the server, so no
  key reaches the browser.
- **Container status:** its own read-only socket proxy on `docker-1` (GET and HEAD only).
- **Sleeping VPS apps:** checked once a day by the stack's `sleeper-check`, not by
  Homepage, so the page never wakes them (`NOTES.md`).
- **Data:** volume `homepage_config`, backed up nightly by Arcane (`lab/systems/backups.md`).
- **Custom widgets:** for apps Homepage has no widget for, agents may build native ones in
  our own image (owner); none yet.
