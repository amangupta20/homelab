# 2026-12-31 — Warren installed on pigsty-1 to review pull requests

**Who:** Claude Code (Opus 5.6), the owner  **Scope:** `pigsty-1`, the Prime reviewer's GitHub App  **Mode:** write
**Task:** the owner: replace the stopped Prime reviewer with Warren, Claude and Prime reviewing independently  **Skill:** none

## What changed

- **Why now:** the Prime reviewer's last ten finished runs on pull requests failed. The latest one because its OpenCode Go
  subscription had ended (run log, 2026-12-29).
- **Installed:** Warren (private test version rc37), Node.js 26.15.1, Claude Code and Prime Agent 0.10.5, plus the packages
  `bubblewrap` and `libatomic1`. `apt-get` upgraded nothing.
- **Kept apart from Postgres:** its own user, the slice `warren.slice` and a 20 GB volume (`lab/systems/warren.md`, "Rules").
- **Two review automations** for this repository, `prime` and `claude`.
- **GitHub App:** the owner gave it write access to commit statuses and read access to checks and actions.

## Snapshot / backup taken

A full pgBackRest backup before the first change (12:57 IST, reported `ok`, not restored). The cluster keeps one full backup, so
this one removed the older full and incremental backups: Postgres cannot be restored to a point before it.

## How it was verified

- **Bucket:** writes with a condition were refused as they should be, 6 of 6 tries. Warren needs that to keep its data safe.
- **Limits:** three busy loops got 100% of one core together; a process that kept taking memory was stopped at 4 GB; a 25 GB file
  did not fit. Forty small Postgres queries took 0.2 ms at the median before and during the CPU and memory tests, and
  Postgres did not restart.
- **Warren:** `warren doctor --root / --bucket` printed no `fail`. It listens on the loopback address only (`ss`).
- **Models:** both answered a one-word question from the server.

## Still open

- A backup of `/etc/warren`, and a restore test.
- Monitors for Warren and its Homepage entry.
- Whether to keep two full Postgres backups instead of one.
- When a Warren status replaces `ai review` as the required check.
