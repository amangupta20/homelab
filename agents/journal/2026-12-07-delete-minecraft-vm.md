# 2026-12-07 — the stopped `Minecraft` VM deleted, to free space on `Nvme`

**Who:** Claude Code (Opus 5.5), at the owner's request  **Scope:** XCP-ng host, VM `Minecraft`  **Mode:** write
**Task:** the `Nvme` storage repository was full (888 of 916 GB, 0 available to non-root, `df` on the host); the
owner: "for minecraft one delete it fully, ark and zorin leave"  **Skill:** none

## What changed

- VM `Minecraft` (halted, no snapshots of its own) deleted through Xen Orchestra's REST API
  (`DELETE /rest/v0/vms/<id>`, 204), with its two disks: an 85 GB leaf and its cloud-config drive. Its disk's
  parent chain is shared with `arkserver`, so that part stays.
- The VM was marked "protected from accidental deletion" (`blocked-operations: destroy`), and the first delete was
  refused (403). The owner had asked for it to go, so that one flag was removed on the host
  (`xe vm-param-remove … param-key=destroy`) and the delete repeated.

## Snapshot / backup taken

None: deleting the VM was the request. No other VM, snapshot or disk was touched.

## How it was verified

- The VM's id is no longer listed by `xe vm-list`, and no disk of its leaf's size is left on `Nvme`.
- The space returns when XCP-ng's garbage collector merges the chains (`cleanup.py` was running); `df` read
  877 GB used right after, before that finished.

## Still open

- The `Dokploy` VM and one of the two `XOA` VMs in `lab/inventory/hosts.md` were already gone; who removed them
  and when is not recorded.
