# 2026-12-13 — Deploy AIOStreams on docker-1, home network only

**Who:** agent (Claude Code), asked by the owner  **Scope:** AIOStreams on `docker-1`; home proxy; OpenBao; Arcane  **Mode:** write
**Task:** owner: AIOStreams up for now on the local network, public later through Pangolin  **Skill:** `agents/skills/migrate-a-home-app/` (steps 1, 3, 4, 6, 7; nothing to move)

## What changed
- OpenBao: new `kv/homelab/aiostreams` with `secret_key` and `auth`, generated, never printed.
- Arcane: three new secret variables from `ansible/docker.yml`: `LAB_ZONE`, `AIOSTREAMS_SECRET_KEY`,
  `AIOSTREAMS_AUTH`; a Git Sync of `apps/homeserver/aiostreams/` (fetch only), then the stack started.
- `proxy-1`: route `aiostreams.yml`, without forward-auth (Stremio cannot sign in through it).

## Snapshot / backup taken
None needed: a new app with no data, new variables and a new route; nothing existing changed.

## How it was verified
- Arcane lists the four variable names; the playbook run had no failures.
- The container reports healthy; its log shows the server on port 3000.
- Through the home proxy over HTTPS: the page, `manifest.json` and the configure page answer 200.
- Not yet: a config made by the owner and installed in Stremio; a backup restore of this
  volume (Arcane's nightly run picks it up; the method is tested, `2026-12-13-move-myspeed.md`).

## Still open
- Public address through Pangolin (plan step C1); every device reinstalls the add-on then.
- Point the Git Sync at `main` after the merge.

## Follow-up 2026-12-13

The owner hit the config-creation rate limit twice from one address (tailnet clients all reach the LAN through the router); a restart cleared it, since the limit is kept in memory. Then, at the owner's request, `AIOSTREAMS_AUTH_REQUIRED` was locked on in `compose.yaml` and deployed from its branch: the status reports the instance protected, creating a config without the login answers 401, and the configure page redirects to the login. The owner's one existing config must be saved again to carry the new access key.
