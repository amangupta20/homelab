# 2026-12-07 — Pigsty mails only CRIT alerts

**Who:** Claude Code (Opus 5.5) with the owner  **Scope:** `pigsty-1`, Alertmanager  **Mode:** write
**Task:** the owner's inbox filled with Pigsty alert mail (a PostgresRestart firing and resolved
pair on 2026-12-06); "i dont want this to be filling up my inbox"  **Skill:** none

## What changed

- Alertmanager had one receiver, `default`, with ntfy and email, `send_resolved: true` on both
  (`agents/journal/2026-12-05-pigsty-backups-failed-dns.md`). Email is now its own receiver,
  `email`, with `send_resolved: false`. A child route sends `severity="CRIT"` alerts to it with
  a 24-hour repeat and continues to a catch-all route to `default`, which still sends every
  alert to ntfy with the 4-hour repeat.
- Pigsty's rules hold 36 CRIT, 53 WARN and 14 INFO alerts (counted in
  `files/victoria/rules/` on the node). PostgresRestart, the one in the owner's inbox, is INFO.
- `ansible/pigsty/render.sh` writes both blocks; applied with `./infra.yml -t alertmanager`.

## Snapshot / backup taken

The template and `/etc/alertmanager.yml` copied on the node first (`*.bak-20261207-1050`).
`render.sh --check` matched before the change.

## How it was verified

- `amtool check-config` on the rendered template (Jinja `raw` markers stripped): SUCCESS,
  2 receivers.
- `amtool config routes test` against the live config: `severity=CRIT` → `email,default`;
  `INFO` and `WARN` → `default`.
- Alertmanager's `/api/v2/status` shows the running config holds the `email` receiver and the
  CRIT route.

## Still open

- No real CRIT alert has gone through the new route yet.
