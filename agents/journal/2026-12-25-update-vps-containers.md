# 2026-12-25 — updated the VPS containers, dropped pgAdmin

**Who:** Claude Code (Opus 5.6), on the owner's go-ahead  **Scope:** remote VPS, apps in Dokploy  **Mode:** write
**Task:** the owner: report the available updates for every container, then apply them  **Skill:** `update-hermes-webui` (second WebUI)

## What changed

- Apps in this repo, versions in its git history: Authentik, Kener, Langfuse, CloudBeaver, Sablier, `pg-proxy`, Sure's
  Redis, OpenBao (unsealed again by the owner), the second Hermes WebUI.
- Apps not in this repo: Hindsight, ntfy (its image is pinned now), 9router, the owner's Hermes, Pelican's panel and
  the VPS's Wings. Pelican's image moved from `ghcr.io/pelican-dev/panel`, which now refuses pulls, to `ghcr.io/pelican/panel`.
- The owner's Hermes: the WebUI started before the agent had migrated `state.db` and logged a missing table; a restart
  fixed that. Re-seeding the agent's volume removed `hindsight_client` again
  (`agents/journal/2026-11-08-hermes-hindsight-plugin-import.md`); it was copied back in.
- pgAdmin's service deleted from Dokploy (`compose.delete`), its volume kept.

## Snapshot / backup taken

- Hindsight: `pg_dump`, restored into a throwaway Postgres on agent-1 with the live row counts. One vector index did not
  build there (the container's shared memory was too small).
- OpenBao: a raft snapshot. Authentik, Kener, Langfuse, Sure: `pg_dump`, listed with `pg_restore -l`. Not restored.
- Both Hermes stacks, ntfy, 9router, CloudBeaver, pgAdmin, Pelican's panel, Langfuse's ClickHouse: `tar` with the
  container stopped, not restored.

## How it was verified

- Every updated container with a health check is healthy; Authentik, Sure, Kener, ntfy and Langfuse answer over HTTP.
- Hindsight: a recall returned results. The owner's Hermes: 501 sessions before and after, one chat turn used
  `hindsight_recall`. OpenBao: a secret read. Sablier woke Blinko, which was stopped, in 11 s.
- Pelican: no pending migrations, both servers listed; Wings loaded its one server, which was not started.
- Second WebUI: healthy, 11 sessions and 503 messages before and after, sign-in page up. Its database needed a
  manual step (`apps/vps/hermes-webui/NOTES.md`, "Upgrading"). The model plan had run out, so no chat was answered.

## Still open

- Not tried since the update: an Authentik sign-in, a chat from either Hermes WebUI, starting Pelican's game server.
- pgAdmin's Authentik application, DNS record and OpenBao entry still exist.

**Follow-up, same day:** Traefik 3.7.16 to 3.8.3 through Dokploy's API (`settings.toggleDashboard`, dashboard off); config
and certificates copied first; 14 sites answered the same before and after. pgAdmin's leftovers and volume deleted.
