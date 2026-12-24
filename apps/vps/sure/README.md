# Sure

**Status:** running (`agents/journal/2026-12-25-deploy-sure.md`); the owner's first sign-in is still to come. The owner's personal finance app:
where the money goes, accounts, and investments with Indian mutual-fund prices (MFAPI.in). Community fork of
Maybe Finance. Picked over Firefly III, Actual Budget and ezBookkeeping after a side-by-side trial with dummy
data (owner's choice). Hermes adds and reads transactions over Sure's built-in MCP endpoint.

**Where:** remote VPS, deployed by Dokploy from `compose.yaml` here; public at `sure.app.<zone>`. Asleep
after 20 idle minutes (Sablier); the first request after that waits for the start.

**Sign-in:** through Authentik by OIDC (application slug `sure`); local passwords are off except for a
super-admin, as the way in when Authentik is down (`NOTES.md`, "Sign-in"). Hermes uses a static MCP token.

## Data and backups

- **Postgres** (accounts, transactions, holdings, prices, users): database `sure` on the shared cluster,
  in its backups (`lab/systems/backups.md`). Restoring it needs `SECRET_KEY_BASE` and the three Active Record
  keys from OpenBao, or encrypted fields stay unreadable.
- **`sure-storage`** (uploaded statements, attachments): Dokploy volume backup to Garage (`NOTES.md`, "Backups").
- **Redis** holds Sidekiq's queues only; losing it loses jobs in flight.

## Things to watch

- Sidekiq's scheduled jobs (price updates, sync) run only while Sure is awake.
- A young, fast-moving fork: pin a stable tag, and take a Pigsty backup before each upgrade.
- Monitors: Uptime Kuma (VPS) and Kener, in Sure's slot (`apps/vps/sablier/NOTES.md`, "Scheduled wakes").

**Secrets:** `kv/dokploy/sure` in OpenBao (`.env.example`). Everything else: `NOTES.md`.
