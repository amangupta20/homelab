# Worker agents learn from their mistakes; a teacher reviews in batches

Proposed: 2026-11-28, by an agent at the owner's request. Status: proposed;
the live workflow below is UNTESTED (only the learning loop was tested, on a
replay test bed in the owner's private research notes).

## Why

The goal is a repo agent that works on its own: a fast, cheap model does the
tasks, and gets better at this repo without a stronger model watching every
step. On the test bed (real past tasks from this repo's history), a short
lessons file written by a strong model, from a weak model's actual mistakes,
made the weak model avoid the same kind of mistake on tasks it had not seen.
It only worked with the safeguards in "Adding a lesson"; without them,
lessons made the weak model slower and wrong more often.

## Roles

- **Worker:** the model that does the task. Default Gemini 4 Hydrogen (medium)
  on the Antigravity CLI; fallback DeepSeek V4.1 Flash on the DeepSeek Harness.
  Reads `agents/rules/lessons.md` with the rest of the rules. When it is stuck,
  it asks the owner, not a stronger model.
- **Teacher:** a strong model (Claude Opus) that reviews the worker's work in
  batches and proposes lessons. Not part of each task.
- **Orchestrator:** whoever hands a task to a worker. The hand-off reads like
  the owner's own message: one or two sentences of what and why, no file list,
  no steps. A detailed brief does the worker's thinking for it, and the worker
  never learns to find the files and rules itself.
- **Owner:** approves every lesson.

## How work flows

1. Most tasks go straight to a worker: the task in plain words. It works on a
   branch and opens a pull request; review runs as for any pull request.
2. Every 5 to 10 tasks the teacher reviews that batch: each task, the worker's
   diff, review comments and the owner's corrections. It looks for mistakes
   nobody flagged as well (a rule in this repo broken, though checks passed).
3. Each real mistake may become one lesson ("Adding a lesson"), proposed in
   its own `Propose:` commit for the owner.

## Adding a lesson

`agents/rules/lessons.md` holds at most 20 rule lines. A lesson is added only
like this; each step exists because the test bed went wrong without it:

1. **From a failure only:** a failed check, a review finding, or the owner's
   correction. Lessons learned from passing work became long procedure lists.
2. **One rule per mistake,** stating the rule of this repo it enforces, with
   its source (`agents/rules.md`, `AGENTS.md`, a folder README). No checklist,
   and nothing specific to the task (file, host, date, value).
3. **Screened** by a second model, which cuts task-specific words and keeps
   the general rule.
4. **Validated:** a few tasks the worker already does right are rerun with
   the new lesson. If any now goes wrong, the lesson is rejected: most first
   drafts reach too far (on the test bed, "record a contradiction" became
   "ignore the owner's corrections").
5. **Repaired:** the teacher gets the rejected lesson and the failed rerun and
   rewrites it, at most twice; then it is proposed or dropped.

The teach-the-repo-agent skill has the steps.

## Measuring it

Per batch: the share of tasks merged without a correction (should rise), new
lessons (should fall toward none) and the length of the lessons file (under
20 lines; merge or drop rules over that). When a batch finds nothing, the
teacher reviews less often: every 5 tasks, then 10, then only after a failure.

## The reviewers

The pull request reviewers (`agents/review/pull-request-reviewers.md`) are to learn the
same way, with lessons of their own, kept apart from the workers'. Not built yet.
