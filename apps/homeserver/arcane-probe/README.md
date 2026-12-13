# Arcane probe: a test stack

A one-container stack that tests the container manager, Arcane
(`apps/homeserver/arcane/`), in step B3 of `agents/plans/home-overhaul.md`, and later
the NAS wait and reboot checks of step B2b. It serves nothing.

- **Deployed by:** Arcane on `docker-1`, through a Git Sync of this folder.
- **Secret:** `PROBE_SECRET`, a random value in OpenBao (`kv/homelab/arcane`, field
  `probe_secret`), handed to Arcane as a secret global variable. The container writes
  only the value's SHA-256 to `/data/secret.sha256`, so a check can compare hashes.
- **Data:** volume `probe-data`: the hash and a timestamp a minute in `ticks`; volume
  `probe-nfs`: the same ticks on TrueNAS's throwaway NFS share `imp/b2b-test`, for step B2b.
- **Backups:** Arcane's own volume backup; restoring it is part of the B3 check.
