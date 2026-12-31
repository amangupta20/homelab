# 2026-12-31 — Warren installed on pigsty-1 to review pull requests

**Who:** Claude Code (Opus 5.6), the owner  **Scope:** `pigsty-1`, the Prime reviewer's GitHub App  **Mode:** write
**Task:** the owner: replace the stopped Prime reviewer with Warren, Claude and Prime reviewing independently  **Skill:** none

## What changed

- **Why now:** the Prime reviewer's last ten finished runs on pull requests failed. The latest one because its OpenCode Go
  subscription had ended (run log, 2026-12-29).
- **Installed:** Warren (private test version rc37, updated to rc38 the same evening), Node.js 26.15.1, Claude Code and Prime Agent 0.10.5, plus the packages
  `bubblewrap` and `libatomic1`. `apt-get` upgraded nothing.
- **Kept apart from Postgres:** its own user, the slice `warren.slice` and a 20 GB volume (`lab/systems/warren.md`, "Rules").
- **Two review automations** for this repository, `prime` and `claude`.
- **GitHub App:** the owner gave it write access to commit statuses and read access to checks and actions, and renamed it: it
  posts for both reviewers now.
- **Web address:** a route on the home reverse proxy, a socket on `pigsty-1` that only the home router can reach, and an
  Authentik application for `homelab-admins`. Authentik reports every e-mail address as unverified and Warren refuses those,
  so this application has a mapping of its own that vouches for them.
- **The hosted reviewer is retired:** its workflow is removed, and `ai review` is no longer a required check on `main`
  (GitHub ruleset "protect main"). The other three checks and the one approval stay required.

## Snapshot / backup taken

A full pgBackRest backup before the first change (12:57 IST, reported `ok`; restored only after the install, in full: `2026-12-31-restore-test-pigsty-b2.md`). The cluster kept one full backup, so
this one expired the older full and incremental backups, and pgBackRest can no longer restore to a point before it. Their files
are only hidden in B2 for 7 days (`agents/plans/shared-postgres.md`); recovering them is untested. It keeps two for now: set by hand in the live `pgbackrest.conf`, no playbook run.

## How it was verified

- **Bucket:** writes with a condition were refused as they should be, 6 of 6 tries. Warren needs that to keep its data safe.
- **Limits:** three busy loops got one core together, a memory hog was stopped at 4 GB, a 25 GB file did not fit. Small Postgres
  queries took 0.2 ms at the median before and during, and Postgres did not restart.
- **Warren:** `warren doctor --root / --bucket` printed no `fail`. It listens on the loopback address only (`ss`).

## Still open

- A backup of `/etc/warren`, and a restore test of it.
- Monitors and a Homepage entry.
- When a Warren status becomes a required check, and whether a clean review approves a pull request.
- What the hosted reviewer left on GitHub: its Actions secrets, its Actions policy and its two repositories.
