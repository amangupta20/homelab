# 2026-12-05 — pigsty-1's Postgres backups failed for 12 days: no DNS

**Who:** Claude Code (Opus), with the owner  **Scope:** `pigsty-1`, the tailnet policy, Alertmanager  **Mode:** write
**Task:** found while sizing `pigsty-1` for another service; fixed with the owner  **Skill:** none

## What changed

- **Found:** from 2026-11-23 19:08 to 2026-12-05 12:55 IST `pigsty-1` resolved no names. Every nightly pgBackRest
  backup from 11-24 on aborted (`HostConnectError … Temporary failure in name resolution`, `pg-meta-backup.log`);
  the last good one was the full backup of 11-23. WAL archiving failed about 2,300 times a day, with a few pushes
  getting through. `PostgresArchiveFailing` fired at 11-23 19:16, but Alertmanager's ntfy receiver needs DNS too,
  so nothing was delivered until the fix.
- **Cause:** on 2026-11-23 the tailnet's nameservers became the DNS cluster with "Override local DNS" on
  (`2026-11-23-dns-two-way-cluster-and-query-logs.md`). The tailnet policy let `pigsty-1` reach nothing, so its
  lookups timed out. Both DNS servers answered from agent-1, and the cloud resolver still answered from the node.
- **Fix (owner, admin console):** the tailnet policy lets `pigsty-1` reach the DNS servers on port 53 only, with tests
  for what stays denied. Chosen over turning Tailscale DNS off on the node, which a Tailscale reset could undo.
- **Full backup at once** (`/pg/bin/pg-backup full`, `20261205-125631F`, 202 MB, 39.7 MB in the repository). With
  `retention_full: 1` it expired the 11-23 backup and its WAL: **no restore point between 11-23 and 12-05.**
- **Alerts by email as well:** Alertmanager's `default` receiver also mails the owner through Resend's SMTP, with its
  own sending-only key `pigsty-alerts`; key, sender and recipient are in OpenBao `kv/general/pigsty`, fields `alert_*`.
  `ansible/pigsty/render.sh` writes the block; applied with `./infra.yml -t alertmanager`.

## Snapshot / backup taken

Alertmanager's template and config copied on the node first (`*.bak-20261205-1259`); `render.sh --check` matched.

## How it was verified

- `getent hosts` resolves B2's endpoint on the node; `pgbackrest check` archived a segment; `pgbackrest info` shows
  `status: ok` and the new backup.
- `amtool check-config` passes. A test alert and the real `PostgresArchiveFailing` were both `delivered` in Resend's
  API; the SMTP login with the new key answered `235`.

## Still open

- The new backup is not restore-tested (`lab/systems/backups.md`).
- Nothing outside `pigsty-1` notices when it goes quiet: email and ntfy both leave from the node and need its DNS. A
  check from outside is the fix (the 2026-11-07 alerts entry lists the same gap).
- Other tagged devices that cannot reach the DNS servers would fail the same way. Not checked.
