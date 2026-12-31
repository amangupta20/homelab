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
  version, installed by hand from its own archive: it is not in code, so a rebuild
  of `pigsty-1` does not bring it back.
- **Reviewers:** two, independent; neither sees the other's review.

  | Name | Agent | Reviews by itself |
  |---|---|---|
  | `prime` | Prime Agent, DeepSeek V4.1 Flash through Vercel AI Gateway | when a pull request opens, and after every push |
  | `claude` | Claude Code, Sonnet, the owner's own Claude sign-in | once, when a pull request opens |

- **Commands** in a pull request comment, such as `/warren review prime`:
  `agents/review/pull-request-reviewers.md`.
- **Rules:** both judge by `agents/review/review.md`, `agents/rules.md`,
  `agents/rules/docs-layout.md`, `agents/rules/agent-access.md`, `AGENTS.md` and
  `CLAUDE.md` (the list in Warren's own run records), read as they
  are before the pull request, so a change cannot rewrite the rules it is judged by.
- **Result:** comments, and one commit status each (`warren review / prime`,
  `warren review / claude`). Neither is required for a merge
  (`agents/rules/pull-request-gate.md`).
- **GitHub access:** the lab's reviewer GitHub App. Warren asks GitHub once a
  minute; there is no webhook.
- **Console:** `warren.home.<zone>`, through the home reverse proxy
  (`apps/homeserver/traefik/routes/warren.yml.j2`), so from the LAN and the tailnet
  only. Sign-in through Authentik (OIDC), members of `homelab-admins` only. The proxy
  reaches it over the tailnet, through a systemd socket (`warren-lan.socket`) that
  answers the home router and nobody else. With the home connection down the page
  is unreachable, but reviews go on.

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

What is backed up and what is not: `lab/systems/backups.md`. The settings in
`/etc/warren` matter most: without them the stored secrets cannot be read. They are saved
in OpenBao by hand, so **save them again after every change or update**, from agent-1:

```bash
f=$(mktemp)   # the archive is saved only if every step before it worked
ssh <pigsty-1> "sudo bash -o pipefail -c 'cd / && tar cz etc/warren etc/systemd/system/warren.slice \
  etc/systemd/system/warren-lan.s* etc/systemd/system/warren-*.service.d \
  etc/apparmor.d/warren-bwrap | base64 -w0'" > "$f" &&
  base64 -d "$f" | tar tz | grep -q '^etc/warren/warren.env$' &&
  bao kv put kv/homelab/warren-config archive=@"$f"
shred -u "$f"
# to read it back:
bao kv get -field=archive kv/homelab/warren-config | base64 -d | tar xz -C <empty folder>
```

## Monitoring

Uptime Kuma and Kener wait for a heartbeat. A user timer on agent-1, `warren-heartbeat`, opens
the console through the home proxy every minute and sends it only if that works. So "down"
can also mean that agent-1 or the home connection is down.
