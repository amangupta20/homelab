---
type: plan
tags:
  - plan
  - backups
---

# Sia as a third backup tier: s3d and indexd on pigsty-1

**Status:** not started. Owner decisions taken 2026-12-05; nothing is installed.

**Goal:** a third copy of chosen backups on Sia, the decentralized storage network, through an S3 endpoint that restic can
use, run by us rather than by a hosted indexer. It adds to Garage and B2 (`agents/decisions/backup-tiers.md`) and
replaces neither.
**Done when:** a restic repository on Sia restores on agent-1 or the workstation, and so do indexd's and s3d's own
databases from Garage and B2, following the restore order below.

## What runs, and why these choices (owner, 2026-12-05)

- **indexd** keeps the Sia wallet, the contracts with hosts, and repairs pieces when hosts leave. It needs Postgres
  (18 per its docs, as read in the research). **s3d** is the S3 front end: it keeps a local SQLite database of objects
  and an upload buffer on disk, and sends data to the hosts directly.
- **Both on `pigsty-1`**, one s3d only. Postgres 18 is already there, and the node has room: 120 GB of 145 GB free
  (`df`, 2026-12-05); its disk cannot grow, so Sia gets an allowance of 50–60 GB at most.
- **Our own indexd**, not the hosted indexer: cheaper at this size (owner's call, from the research notes, kept outside
  this repo).
- **10 data + 15 parity pieces per slab** (2.5× the data, 25 hosts per slab, any 10 rebuild it, 40 MiB slabs). The
  owner wanted 2.5×; 4 + 6 and 6 + 10 are refused at start-up. s3d checks its settings with indexd's
  `slabs.ValidateECParams` (`s3d/cmd/s3d/main.go`, `indexd/slabs/slabs.go`, read 2026-12-05 on s3d main and indexd
  v0.6.4): redundancy 1.5×–4×, and at least 99.99% chance of rebuilding a slab when each host is up with probability
  0.75. 10 + 15 passes (computed with that formula; s3d itself not run yet). If too few hosts meet the price limits,
  8 + 13 (2.62×, 21 hosts) is the fallback.
- **Upload buffer 15–20 GiB** (s3d's `diskUsageLimit`; its default is 10 GiB, `s3d/cmd/s3d/main.go`).
- **Price limits pinned in US dollars**, so a change in Siacoin's price cannot raise what we pay. Values not chosen yet.
- **indexd's admin API stays on localhost** (its default, `127.0.0.1:9980`). Its app API (`:9982`) and s3d's S3 API listen
  on every interface by default; both get bound to what needs them before start, and nothing is opened in the tailnet
  policy beyond that.

## Steps

1. **Postgres for indexd:** a database and role `indexd` in Pigsty, through `pigsty.yml.template` and `render.sh`, so
   pgBackRest covers it with the rest. — gate: `pgbackrest info` lists a backup taken after it exists.
2. **Secrets in OpenBao:** indexd's recovery phrase, s3d's own recovery phrase (each s3d needs its own) and the
   restic passwords. The phrase is not a backup of indexd's database (Sia's docs, as read in the research). —
   gate: both phrases also on paper with the owner.
3. **Install indexd and s3d** from their releases, configs rendered from a template plus OpenBao like `pigsty.yml`
   (the configs hold the phrases), systemd units, the ports above. — gate: `s3d status` reports indexd connected.
4. **Fund and form contracts:** a small amount of Siacoin, price limits set, contracts formed. — gate: at least 25
   usable hosts with contracts.
5. **Targeted backup of the Sia state** (below), with a tailnet rule letting `pigsty-1` reach Garage. — gate: one run
   lands in both Garage and B2.
6. **First data:** one restic repository on s3d, a small chosen set. — gate: the restore drill below passes.
7. **Monitoring:** each job checks in to an Uptime Kuma push monitor (owner sets it up, outside `pigsty-1`); s3d's
   Prometheus metrics into Pigsty's. — gate: a missed check-in alerts the owner.

## Targeted backup of indexd and s3d

Pigsty's pgBackRest already covers indexd's database. This second, small job runs **after each backup run to Sia**
(proposed; the owner may move it to a nightly time):

1. `s3d flush`, so everything written is on Sia.
2. Copy s3d's SQLite database with `sqlite3 … ".backup …"`.
3. `pg_dump -Fc` of `indexd`, **after** step 2: s3d's copy must never be newer than indexd's, or a restore would
   point at objects indexd no longer knows (deep dives, 2026-12-05; not tested yet).
4. Both files with restic to Garage and to B2, each its own repository, **never to Sia itself**. Keep 7 daily, 4 weekly,
   3 monthly (proposed).
5. A check-in to Uptime Kuma on success.

s3d's own snapshots to Sia (`/settings/snapshots`) can run as well, as a cheap extra copy, not as the backup.

## Restore drill (off the node, per `lab/systems/backups.md`)

Restore indexd's dump into a scratch Postgres and s3d's database on agent-1, start them with the production s3d
stopped, then `restic check` and restore a file from the Sia repository. **UNTESTED**: whether two indexd instances
using the same phrase at once do harm is not known; production stays stopped during the drill.

## Still open

- The price limits in USD, and which backups go to Sia first.
- Whether to also give s3d's local buffer a size alarm.
- Exchange and funding route for Siacoin.

## Links

`lab/systems/backups.md`, `agents/plans/shared-postgres.md`, `agents/plans/offsite-backups.md`,
`agents/decisions/backup-tiers.md`, `agents/skills/back-up-a-service/`.
