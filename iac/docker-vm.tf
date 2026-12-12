# docker-1: the home VM for every app that does not need the GPU
# (agents/plans/home-overhaul.md, "Machines" and step B2a). Built the same way as
# cache-1 (cache-vm.tf, whose template, storage, network and LAN settings it
# reuses): OpenTofu owns the VM's shape, cloud-init sets its address and first key
# once, Ansible does the rest (ansible/docker.yml). It never gets the GPU: a VM with a
# passed-through device cannot boot below its static maximum, and this one does
# (the GPU goes to gpu-1; owner, 2026-12-12).

locals {
  docker = {
    hostname = "docker-1"
    address  = "10.22.33.140" # lab/inventory/network.md
    mac      = "02:22:33:00:01:40"
  }
}

resource "xenorchestra_vm" "docker" {
  name_label       = local.docker.hostname
  name_description = "Home Docker host for the non-GPU apps. Built by OpenTofu: iac/docker-vm.tf."
  template         = data.xenorchestra_template.debian_13.id
  tags             = ["managed-by-opentofu", "docker"]

  # 4 vCPUs, as agent-1.
  cpus = 4
  # Memory (owner, 2026-12-08 and 2026-12-12): dynamic 512 MiB to 4 GiB, static
  # 512 MiB to 6 GiB. Provider v0.41.2 reads the dynamic maximum here and writes both
  # maxima on VM updates, and the static minimum comes from the template (128 MiB):
  # the 6 GiB static maximum and the 512 MiB static minimum are set once with
  # `xe vm-memory-limits-set` after creation. Verify both in Xen Orchestra after any
  # update to this VM.
  memory_max = 4096 * 1024 * 1024
  memory_min = 512 * 1024 * 1024
  vga        = "std"

  hvm_boot_firmware = "uefi"
  secure_boot       = true
  auto_poweron      = true

  network {
    network_id  = data.xenorchestra_network.lan.id
    mac_address = local.docker.mac
  }

  # 50 GB rounded up to whole 2 MiB blocks: images and the apps' small local
  # volumes; large data stays on TrueNAS over NFS (plan, "Where an app's data lives").
  disk {
    sr_id      = data.xenorchestra_sr.nvme.id
    name_label = "${local.docker.hostname}-root"
    size       = 23842 * 2 * 1024 * 1024
  }

  cloud_config = templatefile("${path.module}/cloud-init/user-data.yaml.tftpl", {
    hostname       = local.docker.hostname
    ssh_public_key = var.vm_ssh_public_key
  })

  cloud_network_config = templatefile("${path.module}/cloud-init/network-v1.yaml.tftpl", {
    mac     = local.docker.mac
    address = "${local.docker.address}/${local.lan.prefix}"
    gateway = local.lan.gateway
    dns     = local.lan.dns
  })

  power_state                         = "Running"
  destroy_cloud_config_vdi_after_boot = true
}
