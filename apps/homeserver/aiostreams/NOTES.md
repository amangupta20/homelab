# AIOStreams: notes

## Derived from

| Source | Version read | Taken |
|---|---|---|
| github.com/Viren070/AIOStreams `compose.yaml` | `main`, read 2026-12-13 | port 3000, data at `/app/data` |
| github.com/Viren070/AIOStreams `.env.sample` | `main`, read 2026-12-13 | the bootstrap variables: `BASE_URL`, `SECRET_KEY`, `DATABASE_URI`, `AIOSTREAMS_AUTH` |
| GitHub releases | v2.39.1 (2026-12-12) | the pinned image |

Differs from the sources: the image is pinned by tag and digest through the LAN cache
(upstream uses `latest`), the variables come from Arcane instead of an `.env` file, and
the data is a named volume instead of `./data`.

## Quirks

- **Two kinds of settings.** Only the bootstrap variables come from the environment;
  everything else lives in the database and is edited in the dashboard. Setting one of
  those as a variable locks it read-only in the dashboard (`.env.sample`).
- **`SECRET_KEY` is for life.** Changing it makes every stored config unreadable. It is
  in OpenBao, and its Raft snapshots are backed up.
- **Auth required is off for now** (owner, 2026-12-13; `compose.yaml`): anyone who can
  reach the configure page may create a config. Turn `AIOSTREAMS_AUTH_REQUIRED` back on
  before AIOStreams goes public (step C1). When on, AIOStreams generates a config access
  key on first start, keeps it in its database and embeds it in each config; a config
  made while it was off has to be saved once again to carry the key. Rotating the key
  (`CONFIG_ACCESS_KEY`) breaks every config until each is saved again.
- **A forgotten config password cannot be reset.** Saving a config to the operator
  account reopens it without the password (docs, "Saved configurations").
- **`BASE_URL` is in each install link** Stremio gets. Going public changes it, so every
  device reinstalls the add-on then.
