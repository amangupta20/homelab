---
name: teach-the-repo-agent
description: Use when you orchestrate or teach worker agents in this repo — handing a task to a fast worker model, or reviewing a batch of a worker's finished tasks (every 5 to 10) to turn its real mistakes into lessons in agents/rules/lessons.md. Not for doing the task yourself.
---

# Teach the repo agent

**Status:** UNTESTED on live work. The learning loop (steps 3–7) was tested
on a replay test bed of real past tasks from this repo, kept in the owner's
private research notes; the batch review and the hand-off were not.

The rules this follows are in `agents/rules/repo-agent.md`; read it first.

## When to use

- You hand a task to a worker (a fast model) instead of doing it yourself.
- 5 to 10 worker tasks have finished since the last review, or a worker's
  task failed a check or drew a correction from the owner.

## Handing over a task

Write it the way the owner would say it: what is wanted and why, in one or two
sentences. No file list, no steps, no hints about the repo rules: finding those
is the worker's job, and what the lessons are for. Example: "proxy-1 still pulls
from the internet, the cache client was never run on it. Make the repo match."
not "edit `ansible/inventory.yml` line 39 and add an open question". The worker
reads `AGENTS.md`, `agents/rules.md` and `agents/rules/lessons.md` itself.

## Reviewing a batch

1. For each task in the batch, collect: the task text, the worker's diff
   (`git diff <base>..<branch>`), the review comments and the owner's
   corrections.
2. Read the diffs against the repo's rules (`AGENTS.md`, `agents/rules.md`, the
   README of each folder touched). List the real mistakes, including ones no
   check or reviewer caught. A mistake is a rule of this repo broken, not a
   style you would have chosen differently.
3. For each mistake, write at most one lesson line: the rule broken, when it
   applies, and its source file. Nothing specific to that task (no file, host,
   date, value or phrase from it), no procedure, no checklist. Keep the whole
   of `agents/rules/lessons.md` at 20 rule lines or fewer; merge rather than add.
4. Have a second model screen the line: cut task-specific words, keep the rule.
5. Validate: rerun the worker, with the new line, on a few tasks it already
   does right (past batch tasks with known-good results, or the replay jobs).
   Judge pass or fail only; run times vary two- to threefold. If any now fails,
   the line is rejected.
6. On a rejection, rewrite the line with the failed rerun in hand (what the
   worker did wrong because of it), then validate again; at most twice, then
   drop it and note why in the batch's summary.
7. Propose each surviving line in its own `Propose:` commit that edits
   `agents/rules/lessons.md`, saying which task's mistake it comes from and
   which validation runs it passed.
8. Record the batch: tasks, mistakes found, lessons proposed and rejected,
   share of tasks merged without correction. When a batch finds nothing,
   review less often (every 5 tasks, then 10, then only after a failure).

## Gotchas

- First drafts reach too far. On the test bed, "record a contradiction, do not
  pick a side" was first written so broadly that the worker then refused the
  owner's plain corrections. Validation is what catches this.
- Lessons from passing work turned into long checklists that doubled the
  worker's tokens and cost it passes. Learn from mistakes only.
- A worker that makes no mistake in a batch learns nothing. That is fine.
- Do not let the worker call a stronger model for help; it asks the owner.
