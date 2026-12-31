# Open questions

Everything undecided, or written down but never checked against the live lab.
One list, so nothing hides in a section of some other page.

Agents append here when they find a contradiction or a claim they cannot
verify — and stop there, rather than picking a side. When a file moves, an
agent may fix the path in an item that cites it; nothing else in an item
changes. Only the owner resolves an
item; when resolved, it becomes a decision in this folder or a fact in its
owner file, and is deleted from this list.

## Nothing verified yet

- The docs were written from memory, not from an audit. Every service, host,
  schedule and retention setting is unconfirmed until the read-only recon pass
  compares it to the live lab.

## Platform (XCP-ng, Xen Orchestra)

- Do the live XO backup schedules and retention match `lab/systems/backups.md`?

## Backups

- Where does the offsite copy land, and is it encrypted at rest?
- Does OpenBao's backup travel the same offsite path or need its own?
- `lab/inventory/services.md`, "Apps on the VPS" (recon 2026-10-26), lists openwebui as partly running (3/3
  open-webui) and kimai as 2/2. On 2026-12-28, `docker ps -a` on the VPS shows no container for the Dokploy apps
  `openwebui`, `Odyssues` (odysseus, litellm), `Coder`, `jobops` and `supa`, and only `sqldb` for `kimai`; their
  volumes are still there. Their Dokploy volume backups, still enabled, fail every night at "Stopping compose
  container" (`docker stop` with no container); the newest copies in Garage are from 2026-08 to 2026-10. Are these
  apps gone for good (remove the jobs, and the volumes after a last copy), or meant to run again? Left as they are.
- Proposal 2026-10-31 for the two items above: `agents/decisions/backup-tiers.md`
  (encrypted B2 tier sent from the source, OpenBao first). Also open with it:
  which services besides OpenBao get that tier, and where the offsite
  encryption keys are kept outside the lab.

## Provisioning (`iac/`)

- "Reproducible from code" and "`vm.tf` is git-ignored so local names never
  leak" cannot both be true. A rebuildable lab needs VM definitions committed
  with only secrets kept out. Which names are actually sensitive in a public
  repo?
- Ansible: the README named it as the after-boot configuration tool, but the
  repo has no playbooks. Is it still the plan?
- Answered by the owner, 2026-11-05, for the item above: yes, it is the plan;
  `ansible/` started 2026-11-06. The item stays for the owner to close.
- cloud-init: one committed template per VM, or generated?
- `iac/oci/run.sh` reads `kv/general/`, where the owner keeps OpenTofu's secrets
  because they are not specific to one host (2026-11-05). `lab/systems/openbao.md` says
  checkouts read `kv/homelab/*` only. It works today with an admin token; a
  narrower checkout policy would need those paths added. Who updates which?
- Is the live VPS outside the `homelab-iac` compartment? `iac/oci/README.md`
  relies on it, and the VPS's compartment has not been checked.
- Answered by the owner, 2026-11-05, for the item above: `iac/oci/` uses a separate,
  new Oracle account, so the VPS is not in it at all. The item stays for the owner
  to close.

## Secrets (OpenBao)

- Auto-unseal: undecided. Without it, every restart needs a human with the keys.
- Swap: the VPS has an 8 GB swap file in use (recon 2026-10-26), and
  OpenBao 2.7.1 rejects `disable_mlock` as an unknown field (local test
  2026-10-26); whether it locks its memory at all is unverified, so secrets
  may be written to swap. OpenBao's install page advises keeping it out of swap. Turn swap
  off on the VPS, accept it, or use encrypted swap?
- Delivery to homeserver containers: a sidecar writing `/run/secrets` is the
  working assumption; a container manager with native vault support would
  replace it.

## Container runtime (homeserver)

- Portainer replacement: Arcane is the likely candidate, Komodo the
  alternative. Nothing chosen or tested.
  Owner, 2026-11-14: Arcane, checked in step B3 of `agents/plans/home-overhaul.md`
  (git deploys, OpenBao secrets, volume backups). The item stays for the owner
  to close.
  Agent's note, 2026-12-12, for the owner to close: step B3 passed all three
  checks on Arcane 3.3.1 (`agents/journal/2026-12-12-arcane-b3-checks.md`).
- Does the chosen manager read OpenBao natively?
  Agent's note, 2026-12-12: no. Ansible reads OpenBao and writes the values into
  Arcane's secret variables, so no sidecar is needed (`apps/homeserver/arcane/NOTES.md`).
- Which of the three-year-old stacks are worth migrating, and which get retired?

## Remote VPS (Dokploy)

- How Dokploy deploys from this repo, and whether it keeps its own copy of
  each stack.
  Answered for one app, 2026-10-27: from git, branch `main`, compose path
  `apps/vps/hermes-webui/compose.yaml`, no copy kept — a merged change reached
  the container only when the service was deployed by hand (auto-deploy off).
- Which apps run on it — listed by the recon on 2026-10-26 in
  `lab/inventory/services.md`; for the owner to close.
- Contradiction, found 2026-10-27 while updating the app lists: `apps/README.md`
  and `apps/vps/README.md` both call OpenBao "defined, not deployed", while
  `lab/inventory/services.md` says it is "running, unsealed — verified 2026-10-26"
  and `agents/journal/2026-10-26-install-openbao.md` records the install. Which is
  current?
  Answered 2026-10-27, on the owner's instruction: OpenBao is deployed. Dokploy
  read the second Hermes WebUI's password out of `kv/dokploy/hermes-webui` at
  deploy time that day, which neither a stopped OpenBao nor an absent one can
  do, so the two `apps/` READMEs were the stale side and now say deployed. The
  item stays here for the owner to close.
- Found by the step-0 recon (2026-10-26, `lab/systems/vps.md`):
  - The `odysseus` backup always fails and the `Odyssues` project has no
    containers (`lab/systems/backups.md`, `lab/inventory/services.md`). Retire the
    app, or fix the backup?
  - Several apps have no running containers (`lab/inventory/services.md`, "Apps
    on the VPS"). Still wanted, or retire?
  - The owner says the Dokploy dashboard's domain is not proxied by
    Cloudflare; a request to it on 2026-10-26 got a response with the header
    `server: cloudflare`. Which is current?

## Foundations

- SSO: which one. Per the owner (2026-10-26), Authentik was tried around 2024 and found too heavy, but
  that was early in learning self-hosting, so dropping it is not final.
  Lighter candidates (Authelia, Pocket ID, Kanidm) have not been compared.
- Answered by the owner, 2026-11-10, for the item above: Authentik, without
  comparing the lighter candidates (`agents/decisions/sso-authentik.md`,
  `apps/vps/authentik/`).

## Not planned yet

- Observability: wanted, not deployed. Prometheus/Grafana is an assumption,
  not a choice. Whether Uptime Kuma runs at all is unknown
  (`lab/inventory/services.md`).
  Owner, 2026-11-14: when this is planned, include the Home router. The
  package `prometheus-node-exporter-lua` is in its feed and not installed
  (`apk search`, 2026-11-14).

## Reverse proxy (home edge and VPS)

- Which proxy owns the home edge — stay on Nginx Proxy Manager, put a small
  Caddy behind it for wakeable hosts, or replace it with Caddy or Traefik? Only
  matters if on-demand wakeups are adopted (`agents/ideas/on-demand-container-wakeups.md`);
  the edge choice gates that idea, and whether NPM can load the plugin at all
  is part of this question rather than settled above it.
- Answered by the owner, 2026-11-17, for the internal side of the item above:
  Traefik, with routes as files in this repo, is the home proxy for internal
  apps, chosen for Sablier (`agents/plans/home-overhaul.md`, B4a). The public side
  goes through Pangolin, also Traefik. Left for the owner to close.
- Does the proxy host's nginx have Wasm support? Unverified; one recon command
  on the host would answer it.
- Multi-node wakeups: one Traefik with file-provider routes to tailnet
  addresses, or one Traefik per node with per-route `sablierUrl`? The remote
  backend address question is untested.
- Is the Dokploy Traefik on the VPS version 3.6 or newer? `traefik.docker.allownonrunning`
  needs it, and the running image tag has not been read.
  Agent's note, 2026-11-07, for the owner to close: it runs `traefik:v3.6.7` (`docker ps`).

## AI reviewer (`agents/plans/ai-reviewer-prime-agent.md`)

- Trace viewer: Phoenix or Langfuse? Phoenix is one container (Elastic
  License 2.0); Langfuse is six (web, worker, ClickHouse, Redis, Postgres, S3
  storage; MIT outside its `ee/` folder) and has the stronger workflow for
  scoring runs. Both publish ARM64 images (`docker buildx imagetools inspect`,
  2026-11-02). Langfuse's size matters less if it runs only when needed behind
  Sablier (`agents/ideas/on-demand-container-wakeups.md`), which depends on that
  idea's open reverse-proxy questions.
  - 2026-11-10: the owner chose Langfuse in a working session, over Phoenix
    and Opik, to deploy next after Authentik and to learn evaluation on
    (`agents/plans/ai-reviewer-prime-agent.md`, step 6).
- Where do the reviewer's own instructions live? The plan proposes a private
  config repo (prompt, skills, tool manifest, `/refine` lessons) and keeps the
  shared rules public in `agents/review/review.md` and `AGENTS.md`. `AGENTS.md` says
  the setup lives in this repo so every harness gets it; is a private repo for
  one agent's setup within that rule?
  - Follow-up, 2026-12-31: that reviewer is retired. The new ones read their rules from this
    repo; their guidance text and models are set in Warren, outside it
    (`agents/review/pull-request-reviewers.md`). Whether that is within the rule is still open.

## Prime reviewer B2 runtime storage (2026-11-03)

- The owner requested moving reviewer sessions and traces to a dedicated
  private B2 bucket, keeping prompts and lessons in Git. The existing
  `kv/dokploy/b2` entry contains only `applicationKey` (field names checked
  with `bao kv get -format=json`, 2026-11-03); dedicated reviewer access is
  still needed. Its endpoint, bucket, region and scoped key will live in
  OpenBao at `kv/general/prime-reviewer-b2`, with a copy of the required
  runtime fields in the caller repository's Actions secrets. No credentials
  belong in this repository. Activation and migration restore testing remain
  pending that access and the caller workflow merge.

- Follow-up, 2026-11-03: the owner supplied the runtime fields; HTTPS endpoint
  normalization supplied the missing region. A copy at the agreed OpenBao
  path and five Actions secrets are configured. Read-only B2 authorization
  verified the key is restricted to the reviewer bucket, whose ACL is private.
  Two sessions and two traces were uploaded and restored with matching file
  contents. The remaining rollout step is the caller merge and final refresh
  after its last legacy review; the owner may close this item after cutover.

- Follow-up, 2026-11-03: cutover happened. PR 30 merged after the final
  refresh, and PR 31 was the first B2 run
  (`agents/journal/2026-11-03-prime-reviewer-b2-migration.md`). Left for the owner
  to close.

- Follow-up, 2026-12-31: the hosted reviewer that used this bucket is retired
  (`agents/journal/2026-12-31-install-warren.md`). The bucket, its key and the Actions secrets
  still exist. Keep the old traces, or delete them? For the owner.
  - Follow-up, 2026-12-31: the Actions secrets are gone and both repositories are archived. The bucket stays until
    the owner decides: Langfuse's importer reads it, and Langfuse's traces can only be rebuilt from it.

## Home VMs (recon 2026-11-14)

- The docs disagree with the live lab about the "Docker + proxy host". `lab/inventory/hosts.md`,
  `lab/inventory/network.md` (`.254`) and `lab/inventory/services.md` (Nginx Proxy Manager, apt cache)
  put the proxy and the apt cache together on one Docker host at `.254`. Live on 2026-11-14:
  `.254` is the VM `apt-cache`, with apt-cacher-ng and no Docker (SSH); Nginx Proxy Manager runs
  on `NPM-set` at `.99` (Portainer API, SSH). Those rows are left as they were for the owner to
  settle.
  Agent's note, 2026-11-19: PR 97 changed the rows in `lab/inventory/` to match the live lab (this
  item's recon); `.254` in the Home router section below is now named too. Closing both is the
  owner's.
- Nextcloud's state is unclear. `agents/plans/home-overhaul.md` (A4) says it is parked: containers
  stopped and AIO's daily backup turned off, with the restore not run (checked 2026-11-14).
  On 2026-11-15 the owner said he restored it and that Nextcloud then started on its own,
  and TrueNAS shows 93,535 files under `back/nextcloud` changed between 00:30 and 02:00 that
  night (`find -newerct`, owner). Whether its containers run now, whether AIO's nightly
  backup and automatic update are back on, and which archive was restored were not
  checked. A4's line is left as it was for the owner to settle.
  Agent's note, 2026-11-15, for the owner to close: read on the GPU VM the same
  evening. The restore brought back `daily_backup_time` (22:00); the nightly backup
  ran, failed on the damaged file in `imp`, and AIO then started every container,
  which ran on Nextcloud 34.0.5. At the owner's request the agent stopped all twelve
  containers and renamed `daily_backup_time` so nothing restarts them; A4 now says so.
  Which archive was restored is still unknown.
  Agent's note, 2026-11-16: the owner says the 2026-11-13 archive was restored. A4 now
  says so; closing this item is the owner's.

## Edge and security layers (on hold until the Pangolin decision)

Research: `agents/ideas/edge-and-security-layers.md`. Owner, 2026-11-01: the whole
group waits on the first item.

- Pangolin or not: no inbound ports at home through a tunnel to an edge VPS,
  or keep the static IP and inbound forwards? If yes, on which VPS (an
  E2.1.Micro or the A1), and Option A (the edge Traefik with CrowdSec AppSec
  only) or Option B (plus BunkerWeb at home)?
  Agent's note, 2026-11-14: the two sources disagree on the premise. The
  Pangolin research (`agents/ideas/edge-and-security-layers.md`, "Getting in",
  from Hindsight 2026-07-19) assumes a paid static IP and inbound port
  forwards at home. `lab/systems/router.md` ("WAN", owner 2026-11-13) says the
  ISP uses carrier-grade NAT and nothing is forwarded inward. If the second
  is current, there is no static IP to keep, and a tunnel such as Pangolin
  is the only way to publish anything from home. Which is true today?
  Owner, 2026-11-14: carrier-grade NAT is true; that is why the home edge
  moves from Nginx Proxy Manager to Pangolin. The item stays for the owner
  to close.
- DNS for the LAN and the tailnet: the Pi-hole on the Raspberry Pi was removed
  on 2026-11-14 (`agents/journal/2026-11-14-rebuild-oob-pi.md`); nothing used it.
  Which resolver replaces it, and where it runs, is to be researched (owner,
  2026-11-14).
  Answered by the owner, 2026-11-23, for the item above: Technitium on the Pi
  (primary) and the VPS (fallback) (`agents/plans/home-overhaul.md`, B4b).
  The item stays for the owner to close.
- The two-NPM split (public and private by listener), approved 2026-10-27, is
  back to research (owner, 2026-11-01). The home edge candidates are
  BunkerWeb, NPMplus, Caddy, Traefik or Pangolin's Traefik; the WAF engine
  follows from it.
- Origin protection for whichever edge is chosen: Cloudflare-only source
  ranges, Authenticated Origin Pulls, or no inbound ports.
- CrowdSec: where its local API lives (VPS or home), and which bouncers run
  where.
- Forward-auth for apps with no sign-in of their own: Badger (Pangolin),
  Authelia, or a helper such as oauth2-proxy. The SSO provider choice itself
  is not blocked by this.
- Whether the internal proxy sits behind Tailscale, and whether AdGuard
  becomes the tailnet's DNS.
- Virtual router VM on XCP-ng: owner leaning towards it, deferred.

## Shared Postgres (Pigsty) topology

Chosen by the owner on 2026-11-01 (`agents/plans/shared-postgres.md`, "Topology");
these parts are open:

- Where the primary normally lives once both nodes exist: home or the second
  VPS.
- How the etcd tiebreaker runs on the Dokploy host: Pigsty-managed on the
  host, or a container under Dokploy outside Pigsty.
- Phase 1 etcd: one member or three from the start (two members is weaker
  than one — agent's note; the owner's answer is recorded below).
- Pigsty on arm64 / Ubuntu 24.04: unverified.
- Where Pigsty's manager runs before there is a home VM.
- Home-to-VPS round trip: below 50 ms per the owner, not measured; measure
  jitter with `mtr` over hours before etcd spans sites (**UNTESTED**).
- The second VPS: not bought yet ("soon", owner, 2026-11-01).
- For the item above: it exists as `pigsty-1` since 2026-11-06, in a separate Oracle
  account from the Remote VPS and the same region as far as recalled. The item stays
  for the owner to close.
- Answered by the owner, 2026-11-01, for the "Phase 1 etcd" item above: one
  member on the second VPS in phase 1; the tiebreaker on the Dokploy host is
  added when the home node starts. The item stays for the owner to close.
- The second VPS and the Remote VPS on one provider would hold two of three
  etcd members: an Oracle region or account problem stops the database even
  with home healthy. Separate account or region, or accept?
- Tailscale key expiry on the database and etcd nodes: turn it off or tag
  them, so a node does not drop out of the cluster when its key expires.
- For the item above: `pigsty-1` is tagged since 2026-11-06, so its key does not expire
  (`tailscale status --json`). The home node will need the same. The item stays for the
  owner to close.
- For "Pigsty on arm64 / Ubuntu 24.04": Pigsty v4.5.0's docs list it as supported
  (`pigsty.io/docs/ref/linux`, read 2026-11-06), and it has run on `pigsty-1` since then
  (`agents/journal/2026-11-06-install-pigsty.md`). The item stays for the owner to close.
- For "Where Pigsty's manager runs": on `pigsty-1` in phase 1 (agent's recommendation,
  2026-11-06, after the owner chose one node only). The item stays for the owner to close.
- Pigsty's pgBackRest setup makes the one selected repository `repo1`, while
  `agents/skills/back-up-a-service/` says `repo1` Garage, `repo2` B2; the owner wants B2
  first (`agents/plans/shared-postgres.md`, "Backups"). Which numbering wins, and how a
  second repository gets added, is untested.
- `agents/decisions/backup-tiers.md` keeps "3 daily, 1 weekly, 1 monthly" on B2, which
  pgBackRest cannot express; the owner chose one full backup for now
  (`agents/plans/shared-postgres.md`, "Backups"). Which wording should the decision keep?
  - Follow-up, 2026-12-31: two full backups for now, the owner's choice (same section).
- For later, not now (agent's notes, owner has not decided): `pg_vault_tde` encrypts table values
  with keys from OpenBao, and OpenBao's Postgres secrets engine can issue short-lived logins per app.
  Neither is set up. Pigsty's page lists the extension's limits (`pigsty.io/ext/e/pg_vault_tde`).
- Nothing alerts when a scheduled pgBackRest backup stops running; the rule added on 2026-11-06 covers
  only WAL archiving. What should watch backup age?
  Agent's note, 2026-11-07, for the owner to close: `vmalert` now watches it, with the rules in
  `ansible/pigsty/patch-node.sh` (`agents/journal/2026-11-07-backup-age-alerts.md`). They run on `pigsty-1`, so they
  say nothing if that node is down.
- `archive_timeout`: `agents/plans/shared-postgres.md` says 60 s; the live cluster has 300 s, from Pigsty's `oltp`
  template (`pg_settings`, 2026-11-07). A quiet database can lose up to 5 minutes rather than 1. Which is wanted?
  Agent's note, 2026-11-09, for the owner to close: the owner chose 300 s as the default (600 also acceptable),
  lowered only when an app's usage needs it; `agents/plans/shared-postgres.md` now says so, with the caveat that the
  setting covers the whole server.
- The `hermes` Dokploy project (agent, WebUI, Hindsight) and its updater schedule are not in this repo;
  `lab/inventory/services.md` only lists the project. The updater follows `:latest` and, on every new agent
  image, re-seeds the volume that loses the Hindsight plugin's client
  (`agents/journal/2026-11-08-hermes-hindsight-plugin-import.md`). Bring the stack in, pin its images, or keep it
  outside? Agent's note, 2026-11-08.

## Home router (OpenWrt)

Page: `lab/systems/router.md`. Agent's notes, 2026-11-13, for the owner to close.

- IPv6 for LAN devices: the ISP router gives the Home router an address but
  delegates no prefix (`ifstatus wan6`, 2026-11-13), so devices behind it are
  IPv4-only. Relay mode on the Home router, bridge mode on the ISP router, or
  stay IPv4-only on the LAN?
  Agent's note, 2026-11-14, for the owner to close: relay mode is on and a
  laptop gets IPv6 through it (`lab/systems/router.md`). It has run for minutes,
  not days.
- IPv6 on the ISP line was measured dead on 2026-11-12 (address and default
  route present, 100% loss to two public hosts, from the router and a laptop;
  flashing session notes) and working on 2026-11-13 (`ping -6`, 0% loss). The
  cause of the earlier failure is unknown. While it was dead the router's
  package manager stalled for about an hour on a dual-stack download host; if
  it stalls again, check IPv6 first.
- Double NAT: the Home router sits behind the ISP router. Bridge mode on the
  ISP router, or keep it routing? The earlier research is in
  `agents/ideas/edge-and-security-layers.md`, "Physical router".
- Firmware source: the router runs a community build that is one community
  release behind (flashing session notes, 2026-11-12), and official support is
  two open pull requests. Stay on community builds, or move to an official
  image once one exists? Either move drops the added packages, and a failed
  upgrade needs the serial console.
  Agent's note, 2026-11-14, for the owner to close: upgraded to the current
  community release, v1.0.1, at the owner's request. The question of moving
  to an official image stays.
- The serial-console recovery and both manual backups are untested. Is a
  recovery drill wanted before the router carries the lab?
- Nothing backs up the router's config on a schedule, and
  `lab/systems/backups.md` has no row for it. Should it get one
  (`agents/skills/back-up-a-service/`)?
- Tailscale is installed on the router but not logged in. Should the router
  become the subnet router for the home subnet, and which machine advertises
  that subnet today? The laptop lost its route to the router once in the
  flashing session because it accepted a subnet route for the same range from
  the tailnet.
  Agent's note, 2026-11-14, for the owner to close: the router is signed in
  and advertises the home subnet (`lab/systems/router.md`). The route is not
  approved yet, an older approval for the same range may still exist on
  another machine, and a laptop that accepts routes will send home-subnet
  traffic through the tailnet even when it is at home.
- `lab/inventory/network.md` lists `.254` and `.160` from the docs. Both answer on
  the router's LAN (`ip neigh`, 2026-11-13), but which machines they are was
  not checked.
- The hourly channel-scan script from the flashing session is still on the
  router with its cron line commented out. Delete it, or keep it for manual
  runs?
- GitHub release downloads are slow on this line and have no IPv6 address to
  fall back on (`lab/systems/notes/router.md`, "Why IPv6 matters"). Send only those
  hosts through a tunnel to the VPS (policy routing on the router), or live
  with it?
  Agent's note, 2026-11-14, for the owner to close: set up as a tailnet
  route advertised by the VPS (`lab/systems/router.md`, "Detour for GitHub
  downloads"), approved and measured the same day. Every tailnet device that
  accepts routes will use it too.
- The router's package database names a Wi-Fi daemon that is not the one on
  disk (`lab/systems/router.md`, Rules). Leave it until the next firmware image,
  or take another short Wi-Fi outage to put the database right?
  Agent's note, 2026-11-14, for the owner to close: the firmware upgrade
  replaced the database, and the full daemon is now installed properly.
- `usteer` now moves devices between the two radios. It was installed while
  Wi-Fi at the edge of range was still being tested, and nothing here shows
  whether it helps or causes disconnects. Keep it, tune it, or remove it?

## Home network (added 2026-11-16)

- LAN traffic forwarded into the router's GitHub detour is slow, which
  disagrees with `lab/systems/router.md` ("Detour for GitHub downloads": 4.6–4.7
  MB/s from a laptop through the router, 2026-11-14). Measured 2026-11-16 with
  `curl -4` and `wget -4`, the same 52 MB ghcr.io layer from
  `pkg-containers.githubusercontent.com`, whose addresses are inside the
  detoured range and which the router sends over `tailscale0`: the router itself
  11 s; the VPS that advertises the range 3.5 s; `cache-1` and `xo-ce`, forwarded
  by the router, about 125 kB/s and 106 kB/s. `cache-1` to Cloudflare, not
  detoured, ran at 5 MB/s, so the VMs' own links are fine. Capping `cache-1`'s
  route MTU to 1280 for those addresses changed nothing. The router's Tailscale
  link to the VPS was direct, its CPU 97% idle, flow offloading off, the
  `tailscale` zone with `masq` on. Cause unknown; left for the owner, who set up
  the detour.
  Agent's note, 2026-11-22, for the owner to close: cause found. The router's
  Ethernet driver sends tailscaled's merged packets to the LAN unsplit, so
  everything from the tailnet to the LAN was slow, not just the detour. It is
  worked around with a tailscaled setting (`lab/systems/router.md`, "Tailscale's
  TCP coalescing is off"), and the detour ran at 4.6–4.7 MB/s afterwards.
  GitHub's own range over the plain WAN path swung between 2.0 and 5.0 MB/s,
  so the owner kept the detour (`lab/systems/notes/router.md`, "Tailscale
  forwarding bug"). Reporting the driver bug upstream is set aside for now
  (owner, 2026-11-22).

## Docs that disagree (added 2026-11-19, during the repo clean-up)

- `lab/inventory/services.md` (apt cache row) says the VMs point at apt-cacher-ng in
  `/etc/apt/apt.conf.d/00proxy`. On `xo-ce` on 2026-12-07 the file was
  `/etc/apt/apt.conf.d/proxy`. Read on that VM only, and that line is commented out
  there now (`agents/journal/2026-12-07-xo-ce-lan-cache.md`); the Ubuntu VMs that may
  still use the old cache were not checked.

- `apps/homeserver/traefik/NOTES.md`, "Not done yet (phase 2)", says `proxy-1`
  pulls Traefik's image and apt packages directly and that the cache client
  playbook is still to come. `ansible/inventory.yml` lists `proxy-1` in
  `lan_cache_clients`, `ansible/cache-client.yml` exists, and
  `agents/plans/package-and-image-cache.md` step 4 says it ran on `proxy-1`.
  Read in the repo only; the live VM was not checked. The NOTES.md line is left
  as it was for the owner to settle.
- `apps/vps/authentik/README.md`, "Status", says no app signs in through
  Authentik yet. `lab/inventory/services.md` (Authentik and Langfuse rows) says
  Langfuse signs in through it, by the owner on 2026-11-10, and
  `apps/homeserver/artifact-keeper/README.md` has a "Sign-in" section through
  Authentik. Read in the repo only. The status line is left as it was.
- `apps/vps/cloudbeaver/README.md` says the Postgres password is not saved in
  CloudBeaver. CloudBeaver's API (`userConnections`, 2026-11-21) reports
  `credentialsSaved: true` for the saved connection, and it connected without a
  password being typed (`initConnection`). Which should it be? Both are left as
  they are.
- `lab/systems/oob.md`, "Power", says the new adapter stopped the Pi's
  undervoltage: none in a boot, checked 2026-11-14. Over SSH on 2026-11-23,
  `journalctl -k -b` on `oob-1` shows 1,947 "Undervoltage detected" messages
  in the same boot (it started 2026-11-14): 2 that evening, 4 on 11-15, 1,932
  on 11-20 between 14:00 and 21:00 IST, 8 on 11-21, 1 on 11-22. The owner
  (2026-11-23) says the adapter was changed to an 18 W phone charger and the
  cable may be the cause; not yet checked. The page is left as it was.

## Kener: does Sure have an alert? (2026-12-31)

- `apps/vps/kener/README.md` says `sure` alerts to ntfy after 1 failure. Kener's own table of alerts and monitors
  (`monitor_alerts_config_monitors`, read with `psql`) lists only `blinko` and `langfuse` there. Not changed; attaching it
  is done in Kener's web page.
