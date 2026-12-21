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

- **Two kinds of settings.** The bootstrap variables and the sign-in limits come from the
  environment; everything else lives in the database and is edited in the dashboard.
  Setting one of those as a variable locks it read-only in the dashboard (`.env.sample`).
- **`SECRET_KEY` is for life.** Changing it makes every stored config unreadable. It is
  in OpenBao, and its Raft snapshots are backed up.
- **Auth required is off for now** (owner, 2026-12-13; `compose.yaml`): anyone who can
  reach the configure page may create a config. Turn `AIOSTREAMS_AUTH_REQUIRED` back on
  before AIOStreams goes public (step C1). When on, AIOStreams generates a config access
  key on first start, keeps it in its database and embeds it in each config; a config
  made while it was off has to be saved once again to carry the key. Rotating the key
  (`CONFIG_ACCESS_KEY`) breaks every config until each is saved again.
- **Sign-in limits are per address**, and every home and tailnet device comes from the
  router's, so one person's mistakes lock out everyone. Raised to 30 tries in 5 minutes
  (`compose.yaml`); the block is kept in memory, so a restart lifts it.
- **A forgotten config password cannot be reset.** Saving a config to the operator
  account reopens it without the password (docs, "Saved configurations").
- **`BASE_URL` is in each install link** Stremio gets. Going public changes it, so every
  device reinstalls the add-on then.

## The Anime Sequels add-on

- **What it lists:** sequels of anime the user completed on AniList, finished or airing,
  that are on none of their lists (so not planned ones either), without music videos and
  adult titles. The same rule as the "Sequels You Missed" row in the owner's desktop anime
  app. AniList is asked again at most every 15 minutes, when the catalog is opened.
- **The AniList user is in the URL**, so it is not in this repo, and the list must be public.
- **Reachable only inside the stack.** AIOStreams fetches it over the stack's network, which
  needs its setting "Allow private addresses" (`ALLOW_PRIVATE_URLS`), on by default in
  v2.39.1. If that is turned off before AIOStreams goes public, this add-on's URL is refused:
  it is set in a user config, and only addresses in a server setting or environment variable
  stay allowed (its source, `private-addresses.ts`).
- **Depends on** AniList's public API and the Anime Kitsu add-on (`anime-kitsu.strem.fun`),
  which gives the Kitsu ids and episode lists. If AniList fails, the last catalog stays until
  a refresh succeeds. If Kitsu fails, titles it has not resolved yet keep their AniList ids,
  and episode lists do not load.
- **Tested** 2026-12-20 on `agent-1`, with this compose file and a throwaway config: the
  catalog, metadata and episodes through AIOStreams's Stremio and Jellyfin addresses. The
  first load took 4.4 s, later ones come from memory. Not tested: finding and playing a stream.
