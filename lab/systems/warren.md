---
type: system
tags:
  - system
---

# Warren

The owner's own server for AI coding agents. Here it does one thing: two agents
review this repository's pull requests.

**Status:** running, on trial. Row: `lab/inventory/services.md`. Story:
`agents/journal/2026-12-31-install-warren.md`.

## How it works

- **Where:** `pigsty-1`, next to the shared Postgres. It is a private test
  version, installed from its own archive and not from a public release.
- **Reviewers:** two, independent; neither sees the other's review.

  | Name | Agent | Reviews by itself |
  |---|---|---|
  | `prime` | Prime Agent, DeepSeek V4.1 Flash through Vercel AI Gateway | when a pull request opens, and after every push |
  | `claude` | Claude Code, Sonnet, the owner's own Claude sign-in | once, when a pull request opens |

- **Commands,** in a pull request comment by the owner: `/warren review`
  (both), `/warren review prime`, `/warren ask claude <question>`,
  `/warren fix prime <what>`, `/warren learn <what>`, `/warren stop`.
- **Rules:** both judge by `agents/review/review.md`, `agents/rules.md`,
  `agents/rules/docs-layout.md` and `agents/rules/agent-access.md`, read as they
  are before the pull request, so a change cannot rewrite the rules it is judged by.
- **Result:** comments, and one commit status each (`warren review / prime`,
  `warren review / claude`). Neither is required for a merge. The required check
  is still `ai review` (`agents/rules/pull-request-gate.md`).
- **GitHub access:** the Prime reviewer's GitHub App. Warren asks GitHub once a
  minute; there is no webhook.
- **Console:** only on the server itself, reached through an SSH tunnel.

## Rules

- **Postgres comes first.** Everything of Warren runs in the systemd slice
  `warren.slice`: at most 4 GB of memory, one CPU, and a lower share of CPU and
  disk than the rest. Its files are on a volume of their own with a fixed size of
  20 GB. A new Warren service needs the same slice (a drop-in file under
  `/etc/systemd/system/`).
- **Never add a bucket rule that expires objects.** Warren's bucket holds live
  data; the only rules there remove interrupted uploads.
- **A changed setting** in `/etc/warren/warren.env` takes effect after
  `warren install --root /`, `warren deploy --root /` and a restart of its three
  services, in that order.
- **Pushing fixes by itself is off** for both reviewers.

## Backups

The workspaces and review records are in an S3 bucket at OVHcloud, outside the
server. The settings in `/etc/warren` are not backed up yet, and without them the
stored secrets cannot be read. No restore was tested.
