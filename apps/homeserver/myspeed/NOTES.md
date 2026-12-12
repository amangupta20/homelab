# MySpeed: notes

## Derived from

| Source | Version read | Taken |
|---|---|---|
| The container that ran on `gpu_docker` (`docker inspect`) | image `germannewsmaker/myspeed`, digest `sha256:3a3e774b…`, release 1.0.9 | image, port 5216, the one volume at `/myspeed/data` |
| github.com/gnmyt/myspeed, latest release | v1.0.9 (2024-05-21), read 2026-12-13 | that 1.0.9 is still the newest, so the move changes no version |

Changed from the old container: the image is pinned by tag and digest (it was the bare
name, so `latest`), and the volume is `myspeed_data`, the name Compose gives the
`data` volume of project `myspeed`.

## Quirks

- **First start takes about two minutes.** MySpeed downloads the Ookla and LibreSpeed
  command-line programs into `/myspeed/bin`, inside the container, not the volume,
  and only listens on its port once both are there (`server/index.js`,
  `util/loadCli.js` in the image). A recreated container downloads them again, so it
  needs `install.speedtest.net` and GitHub's release downloads.
  A failed download crashes it and Docker starts it again: on the first start one of
  GitHub's download addresses timed out (it answered from none of the home machines,
  while the other three did), and the second try worked.
- **It rewrites a setting at start** (the network interface), so `storage.db`'s hash
  changes on every start even when no test ran. Compare test rows, not file hashes.
- **The API pages results**, 10 per call; count rows in `storage.db` instead.

## The move from gpu_docker (2026-12-13)

How it was done, step by step, is `agents/skills/migrate-a-home-app/`; what was seen
is `agents/journal/2026-12-13-move-myspeed.md`. The old container is stopped with its
restart policy off, and its volume kept, as the way back until the owner retires it.
