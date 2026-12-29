# 2026-12-29 — Hindsight and both Hermes moved to Vercel, a week of lost saves recovered

**Who:** Claude Code (Opus 5.6), the owner  **Scope:** Hindsight, the owner's Hermes and the second Hermes WebUI on the remote VPS  **Mode:** write
**Task:** the owner: move off the used-up OpenCode Go plan, recover the saves, alert when saving stops  **Skill:** none

## What changed

- **Found:** Hindsight had stored nothing since 2026-12-21. All three models behind it were on the OpenCode Go plan,
  which hit its limit and then ended; 875 saves had failed.
- **Hindsight:** LLM calls go straight to Vercel AI Gateway, reasoning `low`, longer retries (`apps/vps/hindsight/NOTES.md`).
- **Recovery:** 334 saves retried, the rest being older copies a later save replaces; 654 failed merges requeued; 5
  summary pages, paused since November and mid-December, refreshed.
- **Alert:** `hindsight-watch.timer` on the VPS.
- **Owner's Hermes:** took 9router's address, key and `HERMES_MODEL=agent-combo` out of its WebUI's environment in
  Dokploy. That variable overrides `config.yaml`, so new chats defaulted to a model that no longer exists. Only the
  WebUI was recreated: a Dokploy deploy pulls `latest` and would have upgraded the agent.
- **Second Hermes WebUI:** direct to Vercel, one model on offer (`apps/vps/hermes-webui/NOTES.md`, "Models").

## Snapshot / backup taken

`pg_dump` of Hindsight's database (1.2 GB, 33 tables listed by `pg_restore -l`, not restored), both Compose files,
and the second WebUI's `config.yaml`, all on the VPS.

## How it was verified

- All 334 retried saves completed. 17 of their 134 sessions gave no facts: all greetings or "reply ok" tests.
- A search over the API returned a fact from 2026-12-28; new sessions kept saving (41 by 17:07 UTC).
- Alert: 14 simulated cases pass, a test message was accepted by ntfy, the timer runs clean.
- Second WebUI: a chat with a tool call and a picture question answered; its 11 old chats switched, messages intact.

## Still open

- A restore of Hindsight's dump, planned together with trying it on `pigsty-1`.
- Paused pages and failed merges have no alert.
