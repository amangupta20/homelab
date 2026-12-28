---
type: plan
tags:
  - plan
  - backups
  - dokploy
---

# Stagger the VPS backups

**Status:** in progress (step 3): steps 1 and 2 done 2026-12-28, at the owner's go-ahead that day; the first night
of the new schedule is 2026-12-29.

**Goal:** the Dokploy backups on the VPS stop all starting in the same second, so the VPS is not loaded by
thirty jobs at once and nothing else is caught in that minute.
**Done when:** Dokploy's backup schedules (`volume_backup` and `backup` tables, or each service's Backups tab)
show the documented services spread out in their own minutes, and a night's runs all succeed (Dokploy's backup
logs, plus one restore per changed service, `lab/systems/backups.md`).

## Why

On 2026-12-25 every enabled backup was scheduled `0 0 * * *`: 29 volume backups and Dokploy's own database backup
(read from Dokploy's Postgres, `volume_backup` and `backup` tables). Dokploy evaluates them in UTC, so they all start
at 00:00 UTC (05:30 IST). Docker's journal shows app containers stopping and starting at 00:00:05 for those backups.
Blinko's Kener check at that second failed every day while its noon check passed
(`agents/journal/2026-12-25-stagger-sleeping-checks.md`). The sleeping apps' checks were moved out of that minute
the same day (`apps/vps/sablier/NOTES.md`, "Scheduled wakes"); this plan moves the backups apart.

## Steps

1. **List the backups and match them to the inventory:** each Dokploy backup against
   `lab/inventory/services.md` — gate: a table of backup → service → documented or not.
2. **Spread the documented services' backups** over 00:00–02:00 UTC, one service every 5 minutes, larger volumes
   first; keep clear of the slots in `apps/vps/sablier/NOTES.md`, "Scheduled wakes" — gate: the new times are in
   that table and in each app's `README.md` "Backups" line.
3. **Watch one night's runs** and do a restore for each changed service (`lab/systems/backups.md`) — gate:
   all green and restored.
4. **The undocumented ones:** backups whose service has no row in `lab/inventory/services.md` go to the owner,
   who decides whether the service is documented, moved or removed, before its schedule changes
   (`agents/rules.md`, "When facts disagree") — gate: the owner's answer.

## Progress

**Steps 1 and 2 (2026-12-28).** Every enabled volume backup's Dokploy app has a row in `lab/inventory/services.md`
("Apps on the VPS"), so none went to step 4 by that test. Times set through Dokploy's API (`volumeBackups.update`,
each read back), one app every 5 minutes, largest volumes first (`du -sh` on the VPS), all of an app's volumes in the
same minute as before; 00:30 (Homepage's check) and 01:10 (Sure, already moved) stay free. Dokploy's own database
backup stays at 00:00.

| UTC | Dokploy app (volumes) |
|---|---|
| 00:05 | hermes (2; about 9.3 GB) |
| 00:10 | hindsight (1; 3.8 GB) |
| 00:15 | openwebui (5) |
| 00:20 | Odyssues app (8) |
| 00:25 | jobops (2) |
| 00:35 | Odyssues litellm (1) |
| 00:40 | kimai (3) |
| 00:45 | router9 (1) |
| 00:50 | Coder (1) |
| 00:55 | uptime-kuma (1) |
| 01:00 | gtnh (1) |
| 01:05 | pelican (2) |
| 01:10 | sure (1; since 2026-12-25) |
| 01:15 | ntfy (1) |

Found on the way: the jobs for openwebui, Odyssues, Coder, jobops and kimai's web container fail every night,
because their containers no longer exist (`agents/decisions/open-questions.md`). They were moved like the others and
left enabled; the owner decides what happens to them.

## Links

`apps/vps/sablier/README.md`, `lab/systems/backups.md`, `agents/skills/back-up-a-service/`.
