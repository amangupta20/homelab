# Hindsight

**Status:** running. Long-term memory for the owner's agents: it takes in finished sessions ("retains"), extracts
facts, merges them into summaries and answers searches.

- **Where:** remote VPS, two containers (API and its own Postgres) in Dokploy's `hermes` project. The Compose file is
  still only in Dokploy, so there is no `compose.yaml` here yet (`agents/decisions/open-questions.md`).
- **Models:** saving, merging and summaries use DeepSeek V4.1 Flash on Vercel AI Gateway, called directly. Embeddings
  come from OpenRouter. Ranking goes through 9router on purpose: `NOTES.md`, "Models".
- **Alert:** `host/` holds a systemd timer that checks every 10 minutes whether saves are stuck and tells ntfy
  (topic `kener`). One failed save never alerts: `NOTES.md`, "Alert".
- **Secrets:** Dokploy's environment for the stack; `/etc/hindsight-watch.env` on the VPS for the alert.
- **Backups:** a daily Dokploy volume backup of the Postgres volume, which stops the database while it runs.
  UNTESTED: no restore yet.

Install, limits and what the settings mean: `NOTES.md`.
