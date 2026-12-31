# Skills — how to do X

Everything an agent (or you) needs to know how to do, one folder per skill, in
the open agentskills.io format. This folder is the source of truth for skills.
Harnesses that read a project skills folder see it as soon as the repo is
cloned; harnesses that only read a home-directory folder need
`mise run agents:link` once per machine. A skill an agent saves elsewhere is
not part of the setup until it is adopted here. Which harnesses read what, and
which have been checked, is in `agents/README.md`.

Two kinds of skill live here:

- **Runbooks** — procedures that touch the lab: a restore test, moving a stack,
  adding a VM, the read-only recon pass. Use the runbook template.
- **Know-how** — how to use a tool or this repo: querying Xen Orchestra
  through its MCP server, writing a journal entry, adding a new skill. Use the
  know-how template.

```
agents/skills/<name>/SKILL.md      the instructions (required)
agents/skills/<name>/<file>        scripts, references or templates it uses (optional)
```

`<name>` is lowercase with hyphens and matches the `name:` line inside. The
`description:` line is what an agent reads to decide whether to load the
skill, so it says what the skill does *and when to use it*.

## Rules

- A runbook is **UNTESTED** until it has been followed once end to end. Its
  Status line then links the journal entry where that happened.
- Steps are commands or exact UI paths, not intentions ("click Backup ->
  Restore", not "restore the backup").
- Every write step says what to snapshot first, and every runbook ends with
  how to verify and a journal entry.
- Nothing harness-specific in a skill. If something only works in one
  harness, it is an extension (`agents/extensions/<harness>/`), not a skill.
- Agents may write new skills and propose fixes after using one; the owner
  merges them (`agents/skills/write-a-skill/`).

## Runbook template

```markdown
---
name: <name>
description: <What it does and when to use it, in one or two sentences.>
---

# <Title>

**Status:** UNTESTED | followed YYYY-MM-DD (`agents/journal/<entry>.md`)
**Touches:** read-only | writes to <which VM/service>

## When to use / when not to

## Before you start
<Preconditions. For writes: which snapshot or verified backup to take first.>

## Steps
1. <command or exact UI path> — expect: <what you should see>

## Verify
<How to tell it worked.>

## Stop if
<Conditions that mean: stop, write down what you saw, ask the owner.>

## Afterwards
Write `agents/journal/YYYY-MM-DD-<what>.md`.
```

## Know-how template

```markdown
---
name: <name>
description: <What it explains and when to use it, in one or two sentences.>
---

# <Title>

**Status:** UNTESTED | checked YYYY-MM-DD

## When to use

## How
<Commands, paths, examples. Every command run at least once or marked UNTESTED.>

## Gotchas
```

## Skills

- `configure-reviewers/` — change the pull request reviewers in Warren: repositories, models, rules, when they start (partly tested).
- `deploy-on-dokploy/` — deploy an app on the VPS, or move a Dokploy app into the repo (runbook, UNTESTED).
- `write-a-skill/` — how to add or change a skill in this repo (know-how).
- `back-up-a-service/` — give a service its local and offsite backups and prove them with a restore (runbook, UNTESTED).
- `update-hermes-webui/` — check the second Hermes WebUI's newest releases and known issues (read-only, for a timer), then bump the pinned WebUI and agent pair, deploy and verify (runbook, UNTESTED).
- `add-a-cache-remote/` — add an apt repository, a non-Docker-Hub registry or a new format to the LAN cache's one list and create it on cache-1 (runbook, UNTESTED).
- `migrate-a-home-app/` — move a home app with local Docker volumes from the old hosts to `docker-1` under Arcane, with sign-in, route and a tested restore (runbook, UNTESTED).
- `teach-the-repo-agent/` — hand a task to a worker agent in the owner's words, and review a batch of its tasks to turn real mistakes into lessons (know-how, UNTESTED).

First runbooks planned: the read-only recon pass, and moving one stack off
Portainer.
