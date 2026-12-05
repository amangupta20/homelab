# 2026-12-05 — restore test: the whole shared Postgres from B2, off the node

**Who:** Claude Code (Opus), owner's choice of machine  **Scope:** a throwaway ARM64 container on agent-1; a named restore point on `pigsty-1`  **Mode:** write
**Task:** prove the full backup taken after the DNS fix (`2026-12-05-pigsty-backups-failed-dns.md`)  **Skill:** none

## What changed

Nothing lasting. `pigsty-1` got a named restore point, `restore-drill-20261205` (a WAL record, no data), and a WAL switch.

## Snapshot / backup taken

None taken. The restore used the only backup on B2, full `20261205-125631F`, plus the WAL archived after it.

## The steps

1. On the live cluster: `pg_create_restore_point`, then an exact `count(*)` of every table in `authentik`, `blinko`,
   `langfuse` and `meta`, then `pg_switch_wal` until the file holding the restore point was archived.
2. On agent-1 (x86_64), `docker run --platform linux/arm64 postgres:18.6` under `qemu-user-static`, with PGDG's
   pgBackRest 2.60.1 and `ca-certificates`. The repository settings came from `kv/general/pigsty` and
   `ansible/pigsty/pigsty.yml.template` as environment variables; nothing came from the node's files.
3. `pgbackrest --type=name --target=restore-drill-20261205 --target-action=promote --archive-mode=off restore`, then the
   overrides of `2026-11-07-restore-test-blinko-copy.md` (no archiving, no preload libraries, `io_method = 'sync'`).
4. The same counts on the restored server.

## How it was verified

- 389 tables in the four databases on both sides, none missing, every count equal: 318,718 rows in all.
- Timing under emulation: 215 s to restore 202.1 MB in 4,534 files, 255 s until recovery ended and it promoted.
- Afterwards on the node: `pgbackrest info` says `status: ok`, the archiver's `failed_count` did not rise. The container
  was removed and the file holding the repository secrets on agent-1 was shredded.

## Still open

- Row counts only, not per-table checksums as on 2026-11-07, and no app ran on the restored copy.
