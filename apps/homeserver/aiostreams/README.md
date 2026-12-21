# AIOStreams

One Stremio add-on that gathers streams from many add-ons and debrid services (the owner's
TorBox among them), filters and sorts them, and hands Stremio one list.

- **Runs on:** `docker-1`, deployed by Arcane (`apps/homeserver/arcane/`) through a Git
  Sync of this folder. Port 3000 on the LAN, for the home proxy.
- **Address:** `https://aiostreams.home.<zone>`, home network and tailnet only for now.
  Public once Pangolin is up (`agents/plans/home-overhaul.md`, step C1).
- **Sign-in:** its own. The operator login (`AIOSTREAMS_AUTH`) opens the dashboard, and
  not the configure page: anyone who can reach it may create a config (the owner's
  choice for now, to be revisited before it goes public; `compose.yaml`). Each
  config has its own password. No Authentik in front:
  Stremio fetches the add-on itself and cannot sign in through it.
- **Secrets:** OpenBao `kv/homelab/aiostreams`: `secret_key` (encrypts every stored
  config; it can never change) and `auth` (`owner:<password>`). `ansible/docker.yml`
  hands them, and the zone for `BASE_URL`, to Arcane as secret variables.
- **Data:** volume `aiostreams_data`: `db.sqlite` (configs, encrypted with the secret
  key, including the debrid API keys inside them) and disk caches.
- **Backups:** Arcane's nightly volume backup, to `docker-1` and Garage, 14 kept
  (`lab/systems/backups.md`). A restore needs the secret key too.
- **Settings:** everything beyond the variables in `compose.yaml` is set in its
  dashboard and stored in the database. The sign-in limits are set in `compose.yaml`,
  so the dashboard shows them read-only (`NOTES.md`).
- **Anime Sequels:** a small add-on of ours in the same stack (`anime-sequels` in
  `compose.yaml`): one catalog, "Sequels You Missed", from a public AniList list. To use
  it, open your config's Addons page, add a **Custom** add-on with the manifest URL
  `http://anime-sequels:8080/<AniList user>/manifest.json`, and save (`NOTES.md`).
