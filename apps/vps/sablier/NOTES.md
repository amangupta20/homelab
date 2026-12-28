# Sablier — notes

The sources, design choices and failure modes behind `README.md`.

## Derived from

| Source | Version read | What was taken |
|---|---|---|
| `sablierapp/sablier`: `examples/docker/socket-proxy.yml`, `docs/content/providers/docker.md` | `v1.19.1`, 2026-11-07 | both services, the proxy's flags, the internal network |
| `sablierapp/sablier-traefik-plugin`: `README.md` | `v1.4.0`, 2026-11-07 | the plugin block and the labels an app needs |
| `wollomatic/socket-proxy`: `README.md` | `1.13.2`, 2026-11-07 | the allow-rule syntax, `-allowfrom`, the health check |

Dokploy's template was not read. Choices that differ from the sources:

- No published port.
- `dokploy-network` instead of the Compose default network, because Traefik is on it.
- `--provider.reject-unlabeled-requests` and `--provider.verify-enabled-on-expiration`, so it only acts on labelled containers.
- wollomatic's socket proxy instead of upstream's example (LinuxServer's). That one needs `POST=1` for the wait call, and with it a
  request to create a container reached Docker (tried 2026-11-07). These rules allow only what the `stop` strategy calls.

## Upgrading Sablier

A new version may call a Docker endpoint the proxy does not allow. The call fails with 403 and a wake or stop fails, so after an upgrade
check the socket proxy's log for refused requests, and try a wake. The `pause` and `scale` strategies use other endpoints (`pause`,
`unpause`, `update` in Sablier's source); switching to one means new rules.

Inspecting a container returns its environment, so Sablier can read other apps' variables. No proxy rule can take that away while it
needs to inspect containers.

## What lives outside this stack

The plugin block is in `/etc/dokploy/traefik/traefik.yml` on the VPS, where Dokploy only writes the file if it is missing:

```yaml
experimental:
  plugins:
    sablier:
      moduleName: "github.com/sablierapp/sablier-traefik-plugin"
      version: "v1.6.0"
```

Traefik needs a restart to read it (about 13 s, 2026-11-07). Raised from v1.4.0 to v1.6.0 on 2026-12-28 (old file kept
beside it as `traefik.yml.bak-2026-12-28-sablier-v1.4.0`): from v1.5.1 the plugin waits a second before each
redirect to itself ("Wake-up redirects" below).

## Dokploy's Docker cleanup: the replacement schedule

`host/dokploy-schedule-docker-cleanup.sh` replaces it: the Dokploy schedule `docker-cleanup` (type `dokploy-server`, command
`bash ./script.sh`, daily 05:20 IST). It prunes stopped containers except those labelled `sablier.enable=true`, then unused images and
the build cache. Every container of a sleeping stack therefore needs that label, not only the one Traefik routes to. A change to the
script is pasted into the schedule by hand; Dokploy does not read it from this repo.

## After a deploy that recreates an app

Requests to it get 500 for up to 30 s: Sablier 1.19.1 keeps the temporary name Compose gives a replacement container, until its
30-second reconciliation corrects it (10 s for Blinko, 2026-11-07). Fixed upstream in issue #1136, not released yet. Do not restart
Sablier for it; it recovers on its own.

## If the plugin server is down

Traefik downloads the plugin from `plugins.traefik.io` on every start, even with a copy in the container. Tried on the workstation with
Traefik v3.6.7, 2026-11-07, with that host and then DNS made unreachable: Traefik answered after 12 s instead of 4 s, other routes worked,
and routes using the plugin returned 404. They stay that way until Traefik restarts with the server reachable.

## Dates

When the facts in `README.md` were true from, or were checked.

- Dokploy's Docker cleanup removed sleeping apps on 2026-11-08, -09, -10 and -12.

## Scheduled wakes

A check of a sleeping app wakes it for its idle time (20 minutes), so scheduled checks get their own slots, at
least an hour apart, and away from the VPS's busy minutes. Until 2026-12-28 every Dokploy volume and database
backup ran at 00:00 UTC, and that is where Blinko's check failed every day with "Maximum number of redirects exceeded" while its noon
check passed (Kener's `monitoring_data` and Dokploy's schedules, read 2026-12-25;
`agents/journal/2026-12-25-stagger-sleeping-checks.md`). A new sleeping app takes a free slot from this table.

| UTC | What | Wakes |
|---|---|---|
| 23:50 | Dokploy schedule `docker-cleanup` (05:20 IST, `NOTES.md`) | nothing |
| 00:00 | Dokploy's own database backup | nothing |
| 00:05–01:15 | the Dokploy volume backups, one app every 5 minutes, skipping 00:30 and 01:10 (`agents/plans/stagger-vps-backups.md`) | the containers they stop and start |
| 00:30 | Homepage's `sleeper-check` on `docker-1`, one app after another (`apps/homeserver/homepage/NOTES.md`) | Blinko, Langfuse, Sure |
| 01:10 | Dokploy volume backup of `sure-storage` (`apps/vps/sure/NOTES.md`, "Backups") | nothing: it does not stop Sure |
| 02:15, 14:15 | Kener `blinko` | Blinko |
| 03:45, 15:45 | Kener `langfuse` | Langfuse |
| 05:15, 17:15 | Kener `sure` | Sure |
| 07:22, 19:22 | Uptime Kuma `Blinko` | Blinko |
| 08:22, 20:22 | Uptime Kuma `Langfuse` | Langfuse |
| 09:22, 21:22 | Uptime Kuma `Sure` | Sure |
| 22:30 | Dokploy schedule `hermes-stack-update` (04:00 IST) | nothing |

Kener takes a cron, so its slots are exact. Uptime Kuma only takes an interval, counted from when the monitor last
started: pausing and resuming a monitor moves its slot to that moment, and so does a restart of Uptime Kuma
itself. After a restart, put the two monitors back in their slots by pausing and resuming each one at its time.

## Wake-up redirects

A check that wakes an app can fail with "Maximum number of redirects exceeded" (Blinko at 00:00 UTC daily until
2026-12-25, Langfuse once at 03:45 UTC on 2026-12-27; Kener's `monitoring_data`). With the blocking strategy, the
plugin answers `302` to the same URL whenever Sablier reports the group ready while Traefik has no server for it
yet: Traefik adds a container only once its health check passes, a little after Sablier calls it ready. Up to
v1.5.0 that redirect came at once, so a client could run through its redirect limit inside that gap (plugin
`main.go` at `v1.4.0`; release `v1.5.1`, "wait before redirecting a blocking request that found no backend yet",
upstream issue 72). Seen 2026-12-28 before the upgrade: a cold wake of Langfuse got one such `302`, then `200`
after 30 s (`curl -L`). Whether the upgrade ends these failures shows in the next weeks of Kener checks.
