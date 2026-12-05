# 2026-12-04 — 9router updated, and its provider traffic sent out through home

**Who:** Claude Code (Opus 5.5), asked by the owner  **Scope:** remote VPS (Dokploy project `router9`), `proxy-1`  **Mode:** write
**Task:** the owner: update 9router, check the Clef fix upstream, send 9router's LLM traffic through home again  **Skill:** none

## What changed

- **9router 0.5.116 to 0.5.123.** decolua/9router#5687 shows as closed: the maintainer merged it into master by hand on 2026-11-20 (their comment). 0.5.123 (2026-11-23) carries the unwrap, read in the compiled System One route of the npm package and of the running image. The hand patch of `2026-11-14-9router-clef-envelope.md` went with the old container and is no longer needed.
- **Why traffic left from the VPS.** router9's gluetun container dialled a WireGuard server on the old Raspberry Pi, gone with its wipe (unhealthy about two weeks), and 9router's own outbound-proxy setting was off.
- **New: `apps/homeserver/egress-proxy/`**, Squid on `proxy-1` port 8888, from the second play of `ansible/proxy.yml`. The tailnet policy (in `homelab-private`) gained one grant, the VPS node to that port only, with tests; the owner applied it.
- **router9's compose in Dokploy** (Dokploy's API, then a deploy): gluetun, its network entry and the WireGuard variables removed; `HTTP_PROXY`, `HTTPS_PROXY`, `NO_PROXY` and `NODE_USE_ENV_PROXY=1` added to 9router. Its stored outbound-proxy setting names the same proxy but does not take effect alone (`apps/homeserver/egress-proxy/NOTES.md`).

## Snapshot / backup taken

- 9router's data volume, tarred on the VPS before the update (10.7 MB, listed); its SQLite database, copied with SQLite's backup API into `db/backups/` before the setting changed.
- No snapshot of `proxy-1`: one stateless container, rebuilt by the playbook.

## How it was verified

- Requests shaped like Hindsight's reranker calls, from inside `hindsight-api`: Clef and Jev answer with `answers` at the top level; a chat call to the `hindsight-llm` combo answers.
- `fetch` inside 9router leaves from the home address; 9router holds connections only to the proxy and one Docker-internal address (`ss` in its namespace); Squid holds the matching tunnel to a provider on 443.
- Squid refuses CONNECT to port 22 (403); restart, recreate and `docker kill` all come back healthy; a second Ansible run changes nothing.

## Still open

- A Hindsight fallback from Jev to Clef was not exercised today; the owner saw it work before, and Clef's reply is unchanged.
- router9's compose reads `${ROUTER_DOMAIN}` for `BASE_URL`, but its environment defines `ROUTER_HOST`, so `BASE_URL` is likely blank. Not changed.
- router9 is still defined only in Dokploy, not under `apps/vps/`.

## Follow-up (2026-12-04)

The owner is happy with 0.5.123; the volume tarball and the database copy were deleted.
