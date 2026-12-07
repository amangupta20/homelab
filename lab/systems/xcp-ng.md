---
type: system
tags:
  - system
  - hypervisor
  - xcp-ng
  - xen-orchestra
---

# XCP-ng & Xen Orchestra

XCP-ng is the hypervisor (the layer that runs VMs on bare metal). Xen
Orchestra (XO) is its web UI — start/stop VMs, take snapshots, schedule
backups. This pair is the base everything else sits on.

**Status:** running, stable — from the docs, not yet checked against the live
pool. The host's hardware was checked at the console ("Hardware" below). Rows: `lab/inventory/hosts.md`, `lab/inventory/services.md`.

How VMs and XO itself are backed up: `lab/systems/backups.md`.

## The one rule that destroys VMs

> [!WARNING] Never delete an XCP-ng base snapshot by hand
> It can be a link in the live disk chain. Merge or delete only through the Xen
> Orchestra web UI, with a verified backup first.

What happens if you break it: the VM's disk chain breaks and the VM is
unbootable. This happened in July 2026 — manual snapshot handling destroyed
VMs, TrueNAS backups recovered data but the XO instances were lost (~2 days
of work).

## Hardware

Read by the owner at the machine (`agents/journal/2026-11-13-xcp-ng-host-ram-and-bios.md`);
the memory total has not yet been read from XCP-ng itself. How each fact was
found, the tests behind them and the manual's slot names: `lab/systems/notes/xcp-ng.md`.

| Part | What |
|---|---|
| Motherboard | Gigabyte B450M DS3H (the plain model: not the V2, not the WIFI) |
| CPU | AMD Ryzen 5 1600, 6 cores / 12 threads |
| Memory | 40 GB: two 16 GB sticks and one 8 GB stick, DDR4, running at 2400 MHz |
| BIOS | updated by the owner (`agents/journal/2026-11-13-xcp-ng-host-ram-and-bios.md`); the version is not recorded here |

### Memory layout

A memory channel is one set of wires from the CPU to the memory. This board
has two channels, A and B, with two slots on each.

| Slot (BIOS name) | Position, counting from the CPU | Holds |
|---|---|---|
| DDR4_A1 | 1st | 8 GB |
| DDR4_A2 | 2nd | empty |
| DDR4_B1 | 3rd | 16 GB |
| DDR4_B2 | 4th | 16 GB |

> [!WARNING] The 8 GB stick must be alone on its channel
> If it shares a channel with either 16 GB stick, the board cannot start that
> channel. It then drops both sticks on it and hands the operating system
> only 16 GB, while the BIOS still lists the full 40 GB.

- **The BIOS total is not the usable total.** Read the real figure from
  Memtest86+ or from an operating system.
- **If the total ever drops to 16 GB:** shut down, check the layout against
  the table above, clear CMOS with the `CLR_CMOS` pins (about 30 seconds;
  "Load Optimized Defaults" is not enough), then set the BIOS settings below
  again. Lowering the memory speed does not help.

Checking the total from XCP-ng (**UNTESTED** on this host):
`xl info | grep total_memory`. Expect about 40900, in MB.

### BIOS settings this host depends on

A CMOS clear or a BIOS update puts all of these back to their defaults.

| Setting | Where in the BIOS | Value | Why |
|---|---|---|---|
| SVM Mode | M.I.T. → Advanced Frequency Settings → Advanced CPU Core Settings | Enabled | hardware virtualisation; XCP-ng cannot run VMs without it |
| IOMMU | Peripherals → AMD CBS → NBIO Common Options | Enabled | lets a VM be given a physical device |
| System Memory Multiplier | M.I.T. → Advanced Memory Settings | Auto | Auto picks 2400 MHz, the 8 GB stick's rated speed |

The SVM Mode and IOMMU locations are from memory, unverified.

### Until the thermal paste is replaced

The CPU's thermal paste has dried out and the cooler is stuck to the CPU, so
the owner set these to keep it below its limit (why, and the temperatures:
notes page). A CMOS clear turns both back; set them again after one.

| Setting | Where in the BIOS | Set to | Put back to |
|---|---|---|---|
| CPU fan speed | M.I.T. → Smart Fan 5 Settings → CPU_FAN → Fan Speed Control | Full Speed | Normal |
| Core Performance Boost | M.I.T. → Advanced Frequency Settings → Advanced CPU Core Settings | Disabled | Auto |

The two menu locations are from memory, unverified.

## Disk health

`smartd` on the host watches every disk it sees: the two hard
disks passed through to TrueNAS, which cannot read their SMART data itself
(`lab/systems/truenas.md`), the two SATA SSDs and the NVMe drive (`smartd`'s
start-up log: "Monitoring 4 ATA/SATA, 0 SCSI/SAS and 1 NVMe devices"). Config,
alert script and the deploy script that installs them: `ansible/xcp-ng-host/`.
Change them there and run `./deploy.sh`, never on the host; a reinstall or ISO
upgrade of XCP-ng replaces them, so run it again after one.

- **Checks:** health, attributes, error and self-test logs, pending and
  uncorrectable sectors, every 30 minutes (`smartd`'s default). A short
  self-test every Sunday at 02:00 and a long one on the 1st of each month at
  03:00, host time.
- **Alerts:** every warning goes to ntfy. Critical ones also go by email,
  through Resend with Pigsty's alert sender, once per problem: failed health,
  a failed self-test, pending or uncorrectable sectors, a disk that cannot be
  opened or read, a worn-out attribute. Repeats of the same problem reach ntfy
  only, after 1, 2, 4, 8 … days. Temperature alerts at 55 °C (ntfy); 45 °C is
  only logged.
- **Logs:** `smartd` writes to `/var/log/daemon.log` on the host, not the
  journal; failed alert deliveries are logged with the tag `smartd-alert`.
- **Tested** with `./deploy.sh --test`, which runs the alert path through
  `smartd`'s own test mode. The SSD in `/dev/sda` runs warm, 49 °C at the
  first start-up. Both: `agents/journal/2026-12-07-smartd-xcp-host.md`.

Access: root over SSH with the homelab VM key (`kv/general/vm-ssh`), the
breakglass key and the workstation key, all three in `ansible/files/` or
OpenBao.

## Reading Xen Orchestra from a script

XO's REST API is at `https://<xo-ce>/rest/v0/` and takes the token from OpenBao
(`kv/homelab/xo`) as the **`authenticationToken` cookie**, not as an
`Authorization: Bearer` header: sent as a header it answers 401 `invalid
credentials`. `iac/templates/debian-13.sh` is the working example, and how `xo-ce`'s VM list
was read for this page's cache work (`curl -sk -b
"authenticationToken=$token" "$url/rest/v0/vms?fields=name_label"` → 12 VMs
and their names). `?fields=` is needed for anything but the list of links.
