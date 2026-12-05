# The Prime reviewer: an agent that reviews and fixes the owner's pull requests

**Status:** built 2026-11-02; running through the shared action with B2
storage since pull request 30 merged. The first run of that setup was pull
request 31 on 2026-11-03: approve, run `41576294219-1` (job log read through
the GitHub API). The same reviewer was run by hand on pull requests 21, 25,
27 and 28 first; see "How it was tested". It runs the required `ai review` check
(`agents/rules/pull-request-gate.md`), replacing the earlier reviewer that sent
the diff to a model in one call.

## What it does

[Prime Agent](https://github.com/PrimeIntellect-ai/prime-agent) (an open
source coding agent) reads the pull request against `agents/review/review.md`,
`AGENTS.md` and `agents/rules.md`, then sorts each finding by level:

| Level | Kind | What happens |
|---|---|---|
| 1 | mechanical: a broken path, a status value outside the vocabulary, a stale index line | it commits the fix to the pull request's branch itself; the workflow pushes it only if the commit avoids protected paths and the properties check still passes |
| 2 | a clear change of a few lines | a suggestion on the line, applied with **Commit suggestion**; lines outside the diff cannot carry one, so those go in the summary |
| 3 | design, or anything in a protected path | a comment with no code; reply `/prime <instruction>` (for example "do it") and it continues the same session and commits |

It reports only findings that meet the bar in `agents/review/review.md`
("Blockers and warnings"), not wording or style. Never on its own: `iac/`, `agents/decisions/`, `.github/`,
`.githooks/`, `agents/skills/`, `agents/journal/`, `AGENTS.md`, `README.md`, `CLAUDE.md`,
`agents/review/review.md` — anything there is level 3. Source: `protected` in the
private `repos/homelab/config.toml`, read 2026-11-14.

Those paths are closed only to what the reviewer does by itself. Since action
pull request 10, a `/prime fix <request>` or a natural `/prime <instruction>`
from the owner may change them, because the owner asked for that change.
`.github/` stays closed to every run. Before that, the workflow dropped any
commit touching a protected path: on pull request 73 (2026-11-13) an
instruction to correct a journal entry ran and was then not pushed (run
`43487063105-1`, read from the pull request's comments). Source: `check_and_push` in the action's
`prime-review.py` at the pinned commit, read 2026-11-14; its offline tests
pass. A live instruction on a protected path is **UNTESTED**. The private
core's rule against committing to protected paths needs the matching exception
(`prime-reviewer` pull request 10, open on 2026-11-14); until it merges the
reviewer may still decline such an instruction.

Since action pull request 11 (pinned 2026-11-17), `/prime resolve` merges the
base branch into a conflicting pull request. Before it, the reviewer could not:
its copy of the pull request held only the pull request's branch, so on pull
request 88 (2026-11-16) it replied that it had nothing to merge against. Prime's
copy now also holds the base branch. The action pushes only a merge whose second
parent is the base tip the run started from, on top of the pull request's head;
a rebase is dropped. Protected paths are checked against a plain merge of the
two (`git merge-tree`), so what `main` brought in does not count, while a
conflict Prime resolves in `.github/` is refused. Source: `check_merges` and
`changes_from` in the action's `prime-review.py` at the pinned commit, read
2026-11-17; its offline suite (90 tests, 11 for this) passes. A live
`/prime resolve` is **UNTESTED**, and whether the private core lets Prime
merge is unchecked.

## When it runs

`.github/workflows/prime-review.yml`. The job's first step stops every pull
request and comment that is not the owner's: the job holds a model key and a
token that can push. Since 2026-12-05 a GitHub Actions policy also stops anyone else's
event before the job starts; the first step is the second layer.

| Event | What it does | Comments |
|---|---|---|
| the owner opens a pull request | full review, job named `ai review`; a line in the pull request body starting with `/prime ` adds a focus | always |
| the owner pushes to it | continues the same session and re-reviews the new commits; `ai review` passes or fails on the result | only when it has something new |
| the reviewer's own fix commits arrive | re-reviews them, because a review only covers the commit it read (action `review_state.py`, read 2026-11-06) | only when it has something new |
| the owner comments `/prime` or `/prime review [focus]` | a new full review, job named `prime` (not a check) | always |
| the owner comments `/prime resolve [notes]` | merges the base branch's current tip into the pull request, resolves the conflicts and pushes the merge; the push is then re-reviewed | a reply listing each conflicted file and how it was resolved |
| the owner comments `/prime <anything else>`, in the conversation or on a line | follows the instruction in the same session, for example "do it" on a level 3 | a reply |
| a pull request someone else opened | no job starts: the repository Actions policy lets only the owner and the reviewer's App trigger the workflow (`agents/rules/pull-request-gate.md`, addendum 2026-12-05), so no `ai review` check appears; the owner reviews it by hand | none |

`ai review` fails on a blocker under `agents/review/review.md` sections 1 or 5, or
when the reviewer produced no result. A 👀 reaction on a `/prime` comment
means it started, 🚀 that it finished, 😕 that it failed.

## Approving a clean review

The owner cannot approve their own pull request, and `main` requires one
approval, so every merge used to need the admin bypass. With `approve-clean`
set in the workflow, a review or re-review approves its commit as the App when
the verdict is `approve`, no blocker is open and the run pushed nothing. A later
review of the pull request that is not clean dismisses that approval, and a
`/prime` reply leaves it alone. A push dismisses it through the ruleset, and the
re-review of that push decides again. A normal merge button therefore means Prime
found nothing for the owner to decide; on `needs_owner` or a failed run the
owner reads the comments and uses the bypass. The merge stays the owner's.

Changing a pull request's base (a stacked pull request retargeted to `main`
after the one below it merged) also dismisses the approval. The workflow listens
for `edited`, and the action re-approves without a model run when its last run
reviewed this exact commit clean and the old merge-base is an ancestor of the
new one; otherwise it reviews the whole pull request. That only holds when the
lower pull request's merge kept its commits (a fast-forward or a merge
commit); a rebase or squash merge rewrites them, so the old merge-base is no
longer an ancestor of the new base and the stack has to be rebased anyway. A
title or description edit reuses the last verdict. **UNTESTED live** (action
tests only, 2026-11-19).

When Prime stops without writing a result, the action asks it to finish after
30, 60 and 120 seconds and logs how its last turn ended. On 2026-11-19 every
such failure ran beside 4 to 11 other reviews and ended on an empty turn, so
keep the number of pull requests open for review at once small.

**UNTESTED live** (action tests only, with fake API calls, 2026-11-06): that
GitHub counts the App's approval toward the requirement, that the App may
dismiss its own approval, and how the ruleset's
`require_extra_approval_for_unattributed_changes` treats the App's commits.

## Watching a run

The run's log shows one line per step: the tool call (the command it ran or
the files it read), and after each model turn the tokens so far and the cost
so far. Its reasoning and prompts never appear there, because the logs of a
public repository are readable by anyone. The run's summary page has a table:
mode, verdict, findings, fixes, duration, turns, tokens, cost and the trace's
folder.

## Where it runs and where its state lives

On GitHub's hosted runners: a fresh virtual machine per run, discarded after,
free for a public repository. Nothing runs on the lab.

| What | Where |
|---|---|
| The rules it judges by | `agents/review/review.md`, `AGENTS.md` and `agents/rules.md`, always from `main`, so a pull request cannot rewrite them |
| Shared execution code | public `prime-reviewer-action`, called as a composite action at commit `7103c2b42cdb` (pinned by full SHA) by this repo's workflow |
| Its prompts, playbook and model settings | the owner's private repo `prime-reviewer` (`main`): shared `APPEND_SYSTEM.md` and `skills/common-review/`, with homelab settings and playbook in `repos/homelab/` |
| Changes it makes to its own playbook | a pull request on `prime-reviewer`, which the owner merges or closes |
| Each pull request's session (so `/prime <instruction>` continues it) | B2: `sessions/<owner>/<repo>/<pr>/latest.json` references its saved session archive; the private Git `state` branch keeps the sessions from before the cutover as rollback |
| Each run's trace: every message, tool call, token count and cost | B2: `traces/<owner>/<repo>/<pr>/<run-id>.tar.gz` contains manifest, metadata, result, root transcript and child transcripts; the private Git `state` branch retains earlier records as rollback |

The prompts and traces are private because workflow artifacts and logs of a
public repository are readable by anyone; the run log shows only the outcome.
Prime's usage telemetry is off (`DO_NOT_TRACK=1`).

The trace viewer is Langfuse (owner, 2026-11-10; `agents/decisions/open-questions.md`,
AI reviewer; `apps/vps/langfuse/`). An importer next to it reads the B2 trace
archives every 15 minutes and sends each run to Langfuse; its log showed every
homelab review through pull request 91 imported (read on the VPS, 2026-11-18).
Each review comment ends with the run ID that names its trace.

## Setup (done 2026-11-02)

- A GitHub App owned by the owner, installed on this repo and
  `prime-reviewer` only, with read and write access to contents, pull
  requests and issues, and no webhook. The workflow turns its key into a
  token that lasts an hour. Its pushes start this repo's other checks, which
  pushes made with the workflow's own token would not.
- Repository settings: variable `PRIME_APP_ID`; secrets
  `PRIME_APP_PRIVATE_KEY` and `OPENCODE_API_KEY` (the model provider, OpenCode
  Go). Both secrets are also kept in OpenBao (`lab/systems/openbao.md`). Five
  more `PRIME_B2_*` secrets hold the B2 storage fields (see below).
- Selected model: `muse-spark-1.3-contributor` through OpenCode Go (owner,
  2026-11-03; local Prime smoke test returned `ok`, exit 0), set in the
  private `repos/homelab/config.toml`; pull request 31's run used it.
  **Trial from 2026-11-18:** `glm-5.3` (owner), compared with
  `muse-spark-1.3-contributor` in Langfuse; the config's comment says how to
  revert. Thinking is `high`: `max` ran once on pull request 91 (run
  `44312632646-1`) and found nothing `high` had missed, so it was set back the
  same day. That run resumed the `high` run's session, so the comparison is
  weak; a fresh-session run of both models on a complex pull request is still
  to do. The thinking level is set in the private config since action commit
  `ef77c84383a5`; before it, every run used `high`.
  Prime Agent version is pinned by the shared action's `prime-version` input.

## How it was tested

By hand on 2026-11-02, before the workflow existed, with the same prompts on
a laptop: it found the main mistake a later pull request had to fix in pull
request 21, and on pull request 27 it went from 18 findings in 17 minutes
(no playbook) to 9 in 6 minutes (with it). It missed version numbers that
the `ai review` check flags, which led to the playbook's mandatory section 1
step; whether that step works is not yet tested.

## Shared action and repository folders

Prepared at the owner's request, 2026-11-03: `.github/workflows/prime-review.yml`
now calls the public composite action, retaining the `ai review` job name and
owner-only triggers. Its former local script moved to that action. Source:
workflow and action diff, Python regression tests, and parsed private TOML.
The private core and common lessons are shared; each repository has its own
`repos/<repo>/config.toml` and `playbook/SKILL.md`, on one branch. The action's
README owns its inputs and onboarding steps.

Old homelab sessions are restored on demand and saved under the namespaced
path on their next run. Trace selection checks the full repository name, so
another repository's PR with the same number cannot reuse its verdict.
A `config-ref` input can select an experimental prompt branch; lesson PRs
then target that branch. No other repository has been enrolled by this change.
The composite action's first live run was pull request 31 (see Status).

## B2 migration and future trace viewers

The owner approved private Backblaze B2 storage on 2026-11-03 after comparing
it with the Git state branch. It went live when pull request 30 merged; the
first run on B2 was pull request 31. The Git state branch is kept intact as
the rollback source. The first import used snapshot
`3297851510fa93871fbbb8256d581ca2cd4a2de5` (two PR sessions, two trace
bundles). The final refresh before cutover used `adab215d33c3861e0affe6e723d7f09a1d410019`,
the branch's head when it was read on 2026-11-03 (two sessions, four trace
bundles; private `state` branch listing).

The replacement caller explicitly requests B2 and fails when its credentials
are missing, rather than silently saving a new conversation elsewhere. New
storage restores this PR's session only, writes a complete immutable run
archive, and updates its latest pointer after the upload succeeds. The Git
backend stays in the action for callers that give no B2 inputs. No old state
is deleted by this change, and no retention period is assumed.

Runtime credentials live in OpenBao at `kv/general/prime-reviewer-b2`,
with the required fields configured as this repository's Actions secrets.
The supplied endpoint was normalized to HTTPS and its region derived from
its host name. Read-only B2 authorization and ACL checks confirmed a private
bucket and a runtime key restricted to that one bucket (2026-11-03).
The bucket is separate from the lab's backup store. From the pin below,
Prime runs as its own Linux user on copies of the pull request, rules and
config, and receives only its model key and review inputs (the action
README's "Isolation"). First live run: the owner's `/prime` comment on pull
request 27, run `41781483852-1` on 2026-11-04 (job log read through the
GitHub API): the user was created, Prime ran on the copies, its state saved
to B2 and its reply was posted. That run also showed that a conversation
saved before the move did not continue; the pin below is meant to fix that,
**UNTESTED** live until a `/prime` reply on a pull request whose session was
saved before the move continues it.

The action's `observability.md` owns the future importer boundary: raw root
and child transcripts, versioned metadata, model/config provenance and run
boundaries can be replayed later into a chosen viewer. Phoenix, Langfuse and
OpenObserve expose OpenTelemetry ingestion, but require their own attribute
and authentication adapters (official ingestion documentation checked
2026-11-03; links in that file). The viewer is Langfuse, on the VPS since
2026-11-10 (`apps/vps/langfuse/`), fed by the importer in that stack; nothing
exports live from a run.

Migration verification, 2026-11-03: `migrate_state.py` imported the two PR
sessions and two trace bundles from the source snapshot above, downloaded
them, and compared session files and root/child transcript contents. All
comparisons passed. The original Git state remains intact. Details and the
cutover limitation are recorded in
`agents/journal/2026-11-03-prime-reviewer-b2-migration.md`.

Since action pull request 9: if Prime exits 0 without `result.json`, the action resumes its session
once and asks it to finish. Four runs on homelab pull request 41 (2026-11-06) failed that way, the model
ending its turn by announcing its next step (traces in B2). Tested offline only so far.

Release verification, 2026-11-04: the caller pins action commit
`aca0791870e6564064d8b3a9dfd2f110f87c1067`, `main` of `prime-reviewer-action` after pull requests 1 to 5. Over
`v1.1.0` (`1ead3e3f070aebbc2963609834f6147df66e589b`) it adds: Prime running
as its own user, both sides of a moved file checked against protected paths,
boto3 installed where the wrapper imports it, and saved conversations
continued after the move to Prime's working folder. Prime's `-c` continues
only a session whose header records the current folder (Prime 0.10.2,
`print_runtime.rs`), so the wrapper points the newest saved session there.
The action's offline suite (37 tests) passes at that commit, and a local run
as a separate user, with a stand-in that continues sessions the way Prime
does (not Prime itself), continued a session saved under the old folder. A full
SHA is pinned because a tag can be moved; the commit is not tagged yet. The
pull request that sets the pin is still reviewed on the previous pin,
because the gate takes this workflow from `main`; the first run on this pin
is the next pull request or `/prime` comment after it merges.
