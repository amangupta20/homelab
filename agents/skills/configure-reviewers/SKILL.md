---
name: configure-reviewers
description: Use when changing the pull request reviewers that run in Warren — adding a repository, changing a reviewer's model, rule files, guidance or when it starts, or adding a reviewer — or when a review did not appear.
---

# Configure the pull request reviewers

**Status:** steps 1, 2 and 4 were done once, for this repository, on 2026-12-31
(`agents/journal/2026-12-31-install-warren.md`). Steps 3 and 5 are UNTESTED.

What the reviewers do: `agents/review/pull-request-reviewers.md`. Where they run and
the limits that protect Postgres: `lab/systems/warren.md`; read its "Rules" first.

## How

1. **A workspace for each reviewer of each repository.** Every review empties it, so never
   share one. On `pigsty-1`, as root:
   `warren workspace create <name> --owner <user> --kind <prime|claude> --root / --bind`
2. **Model:** add the workspace to `WARREN_WORKSPACE_MODELS` in `/etc/warren/warren.env` (and
   `WARREN_PRIME_SETTINGS` or `WARREN_CLAUDE_LOGINS`), then `warren install --root /`,
   `warren deploy --root /` and a restart of `warren-celld`, `warren-console` and
   `warren-warrend`. A restart ends a review that is running: look first.
3. **Another repository:** install the reviewer GitHub App on it.
4. **The automation,** in Warren's console under Automations, "Review pull requests":
   repository, the App as access, a name for comments, when it starts, the owner as the only
   person who may ask, the rule files, the protected paths. Leave "Push obvious fixes" and
   "approves the pull request" off unless the owner asked for them.
5. **Try it** with `/warren review <name>` on a small pull request.

## Gotchas

- A rule file that is named but missing makes the status an error, so update the list
  in both automations when one moves.
- Rule files are read as they are before the pull request. A change to them counts from the
  next pull request on.
- A pull request that was open before the automation was made waits for a new commit or a comment.
- "not reviewed" in the status means the model or the sign-in failed, not that there is a blocker.
- Lessons for the reviewers are proposed to the owner; do not add rules because one review missed something.
