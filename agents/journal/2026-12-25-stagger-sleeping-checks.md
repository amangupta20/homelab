# 2026-12-25 — sleeping apps' checks moved into their own slots

**Who:** Claude Code (Opus 5.5)  **Scope:** Kener and Uptime Kuma on the remote Virtual Private Server (`apps/vps/kener/`, `apps/vps/uptime-kuma/`)  **Mode:** write
**Task:** the owner saw Blinko at 58 % and Langfuse at 93 % in Kener, and asked that the checks of sleeping apps not all wake them at once  **Skill:** none

## What was wrong

- **Blinko failed one check a day, every day.** Kener's `monitoring_data` (on `pigsty-1`) showed every `00:00` UTC
  check `DOWN` with "Maximum number of redirects exceeded" since at least 2026-12-17, and every `12:00` UTC check `UP`
  (both about 12 s). Langfuse stayed `UP`, about 6 s slower at `00:00` (37 s against 31 s).
- **Everything lands in that minute.** Dokploy runs all 29 enabled volume backups and its own database backup at
  `0 0 * * *`, in UTC (Dokploy's Postgres, `volume_backup` and `backup` tables). Kener's two sleeping-app monitors
  ran `0 */12 * * *`, Uptime Kuma's two ran on a 12 h interval that had settled at `00:01`/`12:01` UTC (its
  `heartbeat` table), and Homepage's `sleeper-check` wakes both apps at `00:30` UTC. Docker's journal shows the
  Blinko and Langfuse containers starting at `00:00:00` while backup containers stopped at `00:00:05`.
- The exact cause of Blinko's redirect loop was not caught live: a wake at 19:14 UTC answered `200` after one
  redirect in 6 s (`curl -L` on the VPS). It fails only in the busy minute.

## What changed

- **Kener:** `PATCH /api/v4/monitors/blinko` → cron `15 2,14 * * *`; `langfuse` → `45 3,15 * * *` (both read back
  through `GET`, 200).
- **Uptime Kuma:** paused and resumed `Blinko` at 19:22:18 UTC and `Langfuse` at 20:22:30 UTC (Socket.IO from inside the
  container), which moves their 12 h intervals to 07:22/19:22 and 08:22/20:22 UTC.
- **Docs:** the slot table in `apps/vps/sablier/NOTES.md`, "Scheduled wakes"; both monitor READMEs point to it.
  Staggering the backups themselves is `agents/plans/stagger-vps-backups.md` (later, owner).

## Snapshot / backup taken

None: only the schedules of four monitors changed, each read back and easy to set again; no data was written.

## How it was verified

- Kener's `cron` read back through `GET`; Uptime Kuma's `pauseMonitor` and `resumeMonitor` answered `ok: true`.
- Blinko woke cleanly outside the backup minute: a request at 19:14 UTC got 200 after one redirect, in 6 s.

## Still open

- Blinko's next checks at 02:15 and 14:15 UTC should be `UP`; not yet seen when this was written.
- Homepage's `sleeper-check` stays at 00:30 UTC. It checks one app after another, after the backups' first minute.
