# Network — notes

When and how the rows of `lab/inventory/network.md` were checked. The State cells there say how;
linked journal entries hold the detail.

## When each check ran

- Home router (`.1`): 2026-11-13 (`agents/journal/2026-11-13-openwrt-home-router.md`).
  The DHCP pool (`.10`–`.54`): 2026-11-16, when it was narrowed from
  `.100`–`.249` at the owner's request.
- oob-1 and the home VMs (`.55`, `.99`, `.100`, `.123`, `.160`, `.252`–`.254`):
  the read-only recon of 2026-11-14.
- cache-1 (`.137`): 2026-11-16. proxy-1 (`.138`): 2026-11-18. agent-1
  (`.139`): 2026-11-22. docker-1 (`.140`): 2026-12-12. All in the linked journal entries.
- The XCP-ng host (`.244`): 2026-12-07, over SSH (`agents/journal/2026-12-07-smartd-xcp-host.md`).
