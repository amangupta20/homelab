# The pull request reviewers

**Status:** running since 2026-12-31, on trial. They run in Warren
(`lab/systems/warren.md`), which says where, with which limits and how to sign in.

Two agents read each pull request the owner opens, apart from each other:
`prime` (Prime Agent) and `claude` (Claude Code). A name in this list stands for an
agent and its model, so a model can change, or a reviewer be added, without
renaming anything else.

## What happens on a pull request

- `prime` reviews when it opens and after every push; `claude` once, when it opens.
- Each posts one review: a verdict, a summary, and comments on lines, some with a
  suggestion to apply. Each sets its own commit status, `warren review / <name>`.
- They judge by `agents/review/review.md`. A blocker makes the status fail; it does not
  stop the merge (`agents/rules/pull-request-gate.md`).
- A push while a review runs interrupts it: the reviewer goes on with the newer commit and
  posts one review.
- A status "not reviewed" means the reviewer opened no file, so nobody has checked that commit.
  This and the interruption are from Warren's own notes for rc39; neither was seen here yet.
- Neither pushes, approves or merges by itself.
- A pull request somebody else opened is left alone until the owner comments
  `/warren review`.

## Commands

In a comment by the owner. From Warren's own guide. `/warren review prime <text>` was run on pull request 195; the others are
**UNTESTED** here. Without a name, `review`, `ask` and `stop` go to both.

| Comment | What it does |
|---|---|
| `/warren review [name] [what to look at]` | another review |
| `/warren ask [name] <question>` | an answer; changes nothing |
| `/warren fix <name> <what>` | makes the change and pushes it, if a check command is set (none is yet, so it pushes nothing) |
| `/warren learn [name] <what>` | notes a miss or a false alarm, for later lessons |
| `/warren stop` | ends what runs |

**Answer a finding in its own thread** ("intended, because …"): the next review reads
the owner's answer and drops the finding if that settles it.

## How they get better

Nothing writes rules by itself. Warren keeps a record of each review and what became of
each finding. The plan is a teacher that turns real mistakes into short rules, replays old
pull requests to test them, and proposes them to the owner. It does not exist yet.

## Where the settings are

In Warren's console, under Automations: the rule files, the protected paths, when each
starts, and the guidance text. The models and Prime's thinking level are in
`/etc/warren/warren.env` on `pigsty-1`.

## Before Warren

From 2026-11-02 to 2026-12-31 one reviewer, Prime Agent, ran in GitHub Actions, answered
`/prime` comments and set the required check `ai review`. It stopped when its model
subscription ended. Its page, prime-reviewer.md in this folder, is in git history; its plan is `agents/plans/ai-reviewer-prime-agent.md`.
