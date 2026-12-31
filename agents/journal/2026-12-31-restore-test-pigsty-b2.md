# 2026-12-31 — restore test: the shared Postgres from B2, after the backup made before Warren

**Who:** Claude Code (Opus)  **Scope:** a throwaway ARM64 container on agent-1; a named restore point on `pigsty-1`  **Mode:** write
**Task:** prove the full backup taken before Warren was installed (`2026-12-31-install-warren.md`); Warren's reviewer blocked on it  **Skill:** none

## What changed

Nothing lasting. `pigsty-1` got a named restore point, `restore-drill-20261231` (a WAL record, no data), and a WAL switch.
On agent-1, ARM64 emulation was not registered; `systemctl restart systemd-binfmt` registered it.

## Snapshot / backup taken

None. The restore used the only backup on B2, full `20261231-125750F`, plus the WAL archived after it.

## The steps

As in `2026-12-05-restore-test-pigsty-b2.md`, with pgBackRest 2.60.2 in `postgres:18.6`: settings only from
`kv/general/pigsty` and the repo, counts of every table on the live cluster in one read-only transaction per database
right after the restore point, the same counts on the copy. New here: `pg_amcheck --install-missing` on the copy.

## How it was verified

- 613 tables in six databases (`authentik`, `blinko`, `kener`, `langfuse`, `meta`, `sure`) on both sides, every count equal:
  712,294 rows. `pg_amcheck` found nothing in any of the six.
- The log says recovery stopped at the named restore point, at 20:50:49 IST, so the WAL since the backup is good too.
- Timing under emulation: 113 s to restore 369.5 MB in 6,672 files, about 285 s more to replay eight hours of WAL.
- Afterwards on the node: `pgbackrest info` says `status: ok` and the archiver's `failed_count` did not rise. The container and
  the file with the repository secrets on agent-1 are gone.

## Still open

- No app ran on the restored copy.
- The test came after the install, not before it.
