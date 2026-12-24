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
      version: "v1.4.0"
```

Traefik needs a restart to read it (about 13 s, 2026-11-07).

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

- Dokploy's Docker cleanup removed sleeping apps on 2026-11-08, -09, -10 and -12.# Sablier — notes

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
      version: "v1.4.0"
```

Traefik needs a restart to read it (about 13 s, 2026-11-07).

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
least an hour apart, and away from the VPS's busy minutes. Every Dokploy volume and database backup runs at 00:00
UTC, and that is where Blinko's check failed every day with "Maximum number of redirects exceeded" while its noon
check passed (Kener's `monitoring_data` and Dokploy's schedules, read 2026-12-25;
`agents/journal/2026-12-25-stagger-sleeping-checks.md`). A new sleeping app takes a free slot from this table.

| UTC | What | Wakes |
|---|---|---|
| 23:50 | Dokploy schedule `docker-cleanup` (05:20 IST, `NOTES.md`) | nothing |
| 00:00 | every Dokploy volume and database backup | the containers they stop and start |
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
