---
name: migrate-a-home-app
description: Use when moving a home app from the old Docker hosts (gpu_docker, the Portainer VM) to docker-1 under Arcane — an app whose data is in local Docker volumes. Pins the image, writes the stack under apps/homeserver/, adds sign-in and the home proxy route, copies the volume with the old app stopped, deploys through Arcane's Git Sync, and proves the move with a backup and an off-host restore.
---

# Move a home app to docker-1

**Status:** UNTESTED as a whole. Every step ran once, for MySpeed on 2026-12-13
(`agents/journal/2026-12-13-move-myspeed.md`); the next move (Homepage) tests it.
**Touches:** the old host (stops the app), `docker-1` (a new volume and stack),
Authentik, the home proxy on `proxy-1`, and this repo.

## When to use / when not to

- An app whose data is in **local Docker volumes** (`agents/plans/home-overhaul.md`,
  B1: apps on NFS wait for their dataset).
- Not for apps that need the GPU (they wait for `gpu-1`), public apps (they wait for
  Pangolin, step C), or apps with a Postgres database (step D).

## Before you start

- Read what runs today, read-only: `docker inspect <container>` on the old host —
  image and digest, ports, environment, mounts, restart policy. Note every volume
  and bind mount. A bind mount is data too.
- Look at the data without touching it: copy the volume out with the app running
  (`docker run --rm -v <vol>:/d:ro busybox tar -C /d -cf - .`) and read it on
  `agent-1`. For SQLite: `PRAGMA integrity_check` and a row count you can compare later.
- The app's newest release: if it is newer than what runs, move first, upgrade later.
- Secrets in the old environment: put them in OpenBao (`kv/homelab/<app>`) and hand
  them to Arcane as secret variables through `ansible/docker.yml`
  (`apps/homeserver/arcane/NOTES.md`).

## Steps

1. **Write the stack** in `apps/homeserver/<app>/`: `compose.yaml` with `name: <app>`,
   the image pinned by tag and digest (Docker Hub images resolve through the cache's
   mirror on `docker-1`; other registries go through `10.22.33.137/<remote>/…`, see
   `agents/skills/add-a-cache-remote/`), the port published for the proxy, and the
   data in a named volume. Then `README.md` and `NOTES.md` (`apps/README.md`).
   `docker compose -f apps/homeserver/<app>/compose.yaml config -q`.
2. **Sign-in.** An app with OIDC: an Authentik OAuth2 provider (set `grant_types`,
   `apps/homeserver/arcane/NOTES.md`). Without: a `forward_single` proxy provider
   copied from an existing home one (`dns-home`), an application `<app>-home` bound
   to `homelab-admins` (normal apps: the `everyone-but-agents` policy,
   `apps/vps/authentik/NOTES.md`), and the provider added to the outpost `home`.
3. **Route.** `apps/homeserver/traefik/routes/<app>.yml.j2`, copied from
   `myspeed.yml.j2` (forward-auth) or `arcane.yml.j2` (app's own sign-in).
4. **Commit and push to a branch**, then in Arcane create a Git Sync of that branch
   with `autoSync: false` and `redeployPolicy: never`: it fetches the files into
   `/opt/stacks/<app>` and starts nothing. — expect: no container, no volume yet.
5. **Move the data**, the only downtime: on the old host `docker stop <c>` and
   `docker update --restart=no <c>`; stream the volume over
   (`ssh old 'docker run --rm -v <vol>:/d:ro busybox tar -C /d -cf - .' | ssh docker-1
   'sudo docker volume create --label com.docker.compose.project=<app>
   --label com.docker.compose.volume=<name> <app>_<name> && sudo docker run --rm -i
   -v <app>_<name>:/d busybox tar -C /d -xf -'`). The labels stop Compose from
   complaining that it did not create the volume. — expect: the same SHA-256 for
   the main data file on both sides.
6. **Start it** through Arcane: `POST /api/agents/0/projects/<projectId>/deploy?action=up`
   (the project id is in the Git Sync's answer). — expect: the app's own data, read
   through its UI or API, the same as on the old host.
7. **Proxy:** `ansible-playbook ansible/proxy.yml`, run from `ansible/`. — expect: the
   address answers 302 to Authentik when not signed in.
8. **Backup and restore:** Arcane's volume policy covers every volume on `docker-1`;
   run it now (`POST /api/backups/volumes/run`). Then restore off the host on `agent-1`:
   copy `dockploy/arcane/arcane-volume-backups/<id>/` from Garage with rclone, and
   with rustic and the recovery key from OpenBao run `snapshots`, `check --read-data`
   and `restore <snapshot>` into a scratch folder (`agents/journal/2026-12-12-backup-arcane.md`).
   — expect: the same rows as before the move. Delete the scratch copy and key file.
9. **Monitors and start page:** a check in Uptime Kuma (VPS) and in Kener, and an entry in
   Homepage (its services live in the private companion repo, `homepage/`). — expect: all three
   green. **UNTESTED** as a step.
10. **Docs:** the app's row in `lab/inventory/services.md`, the plan, and
   `agents/journal/YYYY-MM-DD-move-<app>.md`, committed first and alone.
11. **Merge, then point the Git Sync at `main`** (`PATCH` the sync with `branch: main`; `PUT` answers 404)
    and sync once. — expect: the same commit as the merge, the container not recreated.

## Stop if

- The data hashes or row counts differ after the copy: start the old container again
  (`docker update --restart=unless-stopped` and `docker start`) and look.
- The app needs something on the old host besides its volumes (a device, a host path,
  another container on the same network).

## Afterwards

- The old container stays stopped, with its volume, as the way back. Deleting it is
  the owner's call (plan step B1).
- If a step here was wrong, fix it in this file (`agents/skills/write-a-skill/`).
