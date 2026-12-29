# Hindsight — notes

Checked on the live stack on 2026-12-29 (Hindsight 1.4.1) unless a line says otherwise.

## Models

| Job | Goes to |
|---|---|
| Saves, merging, summary pages, reflect | `deepseek/deepseek-v4.1-flash-1214` on Vercel AI Gateway, reasoning `low` |
| Embeddings | `qwen/qwen3-embedding-8b`, 1024 dimensions, on OpenRouter |
| Ranking, in order | Jev (OpenCode, through 9router), Clef Flash (Cloudflare, through 9router), Perplexity's decider (OpenRouter), then Hindsight's own order without a model |

- **Keep Jev behind 9router** (owner): 9router sends its provider calls out through the home connection
  (`apps/homeserver/egress-proxy/`). A later ranking model is only asked when the ones before it fail, so Clef having no
  calls is normal.
- **Reasoning `low` for everything** (owner): DeepSeek knows only `low`, `high` and `max`, `medium` becomes `high`, and
  unset means `high` (api-docs.deepseek.com, "Thinking Mode"). A typical save took 39 s, against 180 s on the earlier
  models and settings (median of 333 and 518 saves, `async_operations`).
- **No time-of-day scheduling:** Vercel's Token Pass bills DeepSeek at its off-peak price all day (vercel.com/docs,
  "Token Pass"), so queueing saves for off-peak hours gains nothing.
- **Retries:** `HINDSIGHT_API_WORKER_MAX_RETRIES=40` and `HINDSIGHT_API_WORKER_TASK_RETRY_BACKOFF_SECONDS=600`: every
  10 minutes for about 6.5 hours, longer than the plan's five-hour usage window. The defaults (3 tries, a minute apart)
  are why the December outage marked saves as failed instead of holding them.

## Failed work does not come back by itself

- **Saves** keep their content in `async_operations`. Retry with `POST .../operations/<id>/retry`. One session is
  saved many times as it grows, and a later save replaces the earlier ones: retry the newest one without
  `update_mode: append`, plus the appends after it, oldest first.
- **Merges:** `POST .../consolidation/recover` requeues every fact whose merge failed.
- **Summary pages** pause after a failed refresh until somebody refreshes them: `POST .../mental-models/<id>/refresh`.
  `GET .../stats` counts both (`failed_consolidation`, `paused_mental_models`). The alert does not cover these two.

## Alert

`host/hindsight-watch.py`, run by `hindsight-watch.timer`. Limits agreed with the owner: a single failure can have any
cause and passes, so only "something is waiting and nothing gets saved" counts.

| When | ntfy message |
|---|---|
| Waiting for 1 hour with no save going through, or the API silent that long | one, with the last error |
| Still so after 6 hours | one reminder |
| 5 or more saves given up for good while saving works | one, low priority, at most daily |

No message when it recovers, and no email: that inbox is for critical alerts only. It runs on the VPS, so it cannot
report the VPS itself being down.

Why not Kener: its alert text is fixed, so it cannot carry the error, and it always sends a "resolved" message.

`python3 host/test-hindsight-watch.py` plays 14 cases (a day-long outage, an API restart, idle nights) and sends nothing.

Install on the VPS, as root (done by hand on 2026-12-29):

```bash
install -m 755 hindsight-watch.py /usr/local/bin/hindsight-watch
install -m 644 hindsight-watch.service hindsight-watch.timer /etc/systemd/system/
# /etc/hindsight-watch.env, mode 600: NTFY_URL, NTFY_TOKEN, NTFY_TOPIC, HINDSIGHT_URL, HINDSIGHT_KEY
# HINDSIGHT_URL is the bank's API address: http://localhost:<API port>/v1/default/banks/<bank>
systemctl daemon-reload && systemctl enable --now hindsight-watch.timer
```

`hindsight-watch --test` sends a test message (it needs the variables from the env file).
