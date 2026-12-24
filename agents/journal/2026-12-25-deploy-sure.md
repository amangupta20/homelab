# 2026-12-25 — Sure deployed on the VPS

**Who:** Claude Code (Opus 5.5)  **Scope:** remote Virtual Private Server (Dokploy `sure`), `pigsty-1`, Authentik, OpenBao `kv/dokploy/sure`, Garage, Kener, Uptime Kuma, Homepage  **Mode:** write
**Task:** the owner picked Sure (`apps/vps/sure/`) after a trial of four finance apps; deploy it behind Sablier with its database on Pigsty, monitors and Homepage; the reviewer was down, so a self-review and an admin merge  **Skill:** `agents/skills/deploy-on-dokploy/`

## What changed

- **Pigsty:** role and database `sure`, as `apps/vps/sure/NOTES.md`, "Deploying", step 1 (all three `bin/pgsql-*` `OK`).
- **OpenBao:** `kv/dokploy/sure`, generated on agent-1 and never printed; `pg_user_sure` in `kv/general/pigsty`.
- **Authentik (API):** provider and application `sure`, bound to `homelab-admins` only (NOTES, "Sign-in").
- **Dokploy (API):** project and Compose service `sure` from `main`. The first deploy failed right after the clone:
  the new project was not in the `openbao` provider's assignments (`lab/systems/openbao.md`); added, then it came up.
- **In Sure:** price providers set from a Rails runner (NOTES, "Settings made in the app").
- **Backups, monitors, Homepage:** NOTES, "Backups"; `apps/vps/sablier/NOTES.md`, "Scheduled wakes".

## Snapshot / backup taken

Before the Pigsty change: the newest pgBackRest backup of `pg-meta`, incremental `20261221-010003F_20261225-010003I`
(`pgbackrest info`). Every other step made something new.

## How it was verified

- A login as `sure` through `pg-proxy:5432`; after the deploy, 166 tables, 522 migrations and `pgcrypto`.
- All three containers healthy or up; Sablier's log shows group `sure` started and ready.
- Public domain: `/up` 200; `/` and `/registration/new` redirect to sign-in (sign-up closed); Authentik button shown.
- **Restore test (`lab/systems/backups.md`):** a probe file written into `/rails/storage`, the volume backup run by
  hand, the archive pulled from Garage to agent-1 and unpacked: the probe was there, same content. Both removed after.

## Still open

- The owner's first sign-in through Authentik, then super-admin from a Rails console (NOTES, "Sign-in"). UNTESTED.
- Hermes over MCP: waits for that account, since the static token acts as `mcp_user_email`.
- The first scheduled runs: volume backup 01:10, Kener 05:15, Uptime Kuma 09:22 (UTC).

## Follow-up

The owner signed in through Authentik; the account came up as super-admin by itself. Then
`DRY_RUN=false bin/rails security:backfill_encryption` (0 failures; its start-up warning gone) and Hermes's MCP server
`sure` (NOTES, "Hermes"). A read-back printed the first token into this session's output, so it was rotated at once
(OpenBao, Hermes, Sure redeployed): the old one now gets 401, the new 200, and `hermes mcp test sure` lists the tools.
