---
type: plan
tags:
  - plan
  - authentik
  - postgres
---

# Clean up Authentik's old task rows

**Status:** not started; the owner asked for it to be written down (2026-12-28), not urgent.

**Goal:** Authentik's database stops growing from task records that are past their expiry and never removed.
**Done when:** `authentik_tasks_task` holds no rows past `result_expiry` beyond a day's worth, and the database's
size (Pigsty's dashboard, or `pg_database_size('authentik')`) stays flat over a week.

## Why

The owner saw the `authentik` database at 162 MB in Pigsty's dashboard on 2026-12-24. Read on `pigsty-1` that day
(`pg_total_relation_size` and `count(*)`):

- `authentik_tasks_tasklog`: 85 MB, about 317,000 rows; `authentik_tasks_task`: 24 MB, about 33,000 rows.
- About 11,000 log rows a day since 2026-11-24, mostly from `clean_expired_models`, which runs every 5 minutes.
- 33,317 of 33,331 tasks were past `result_expiry`, so the job that should delete them is not doing it.
- Authentik is 2026.8.5. Growth is about 3 MB a day (a guess from those counts, not measured over time).

## Steps

1. **Find why expired tasks stay:** Authentik's release notes and issues for 2026.8.x and later, about task
   retention — gate: a cause, or an upstream issue, written here.
2. **Fix it the normal way:** an Authentik upgrade or a setting through its UI or API, not rows deleted by hand
   (owner's rule: change apps through their own interfaces). Pigsty backup checked first — gate: the fix is in.
3. **Watch a week** — gate: the "Done when" check.

## Links

`apps/vps/authentik/README.md`, `agents/plans/shared-postgres.md`.
