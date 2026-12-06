# A new guest, not an import. No Buzz relay, cloud account, or tailnet changes.
variable "agent_lab_size" {
  description = "VM 106: memory_mb is the ceiling; a nonzero balloon_min_mb opts this test guest into reclaimable RAM. Disk can only grow."
  type = object({
    cores          = number
    memory_mb      = number
    disk_gb        = number
    balloon_min_mb = optional(number, 0)
  })
  default = { cores = 4, memory_mb = 5120, balloon_min_mb = 4352, disk_gb = 80 }

  validation {
    condition = (
      var.agent_lab_size.cores >= 1 && floor(var.agent_lab_size.cores) == var.agent_lab_size.cores &&
      var.agent_lab_size.memory_mb >= 2048 && var.agent_lab_size.memory_mb % 256 == 0 &&
      var.agent_lab_size.disk_gb >= 24 && floor(var.agent_lab_size.disk_gb) == var.agent_lab_size.disk_gb
    )
    error_message = "Use whole vCPUs, a RAM ceiling of at least 2048 MiB in 256 MiB increments, and a whole disk size of at least 24 GiB."
  }

  validation {
    condition = var.agent_lab_size.balloon_min_mb == 0 || (
      var.agent_lab_size.balloon_min_mb >= 384 && var.agent_lab_size.balloon_min_mb % 128 == 0 &&
      var.agent_lab_size.balloon_min_mb < var.agent_lab_size.memory_mb && var.agent_lab_size.memory_mb <= 5120
    )
    error_message = "Fixed RAM: use balloon_min_mb = 0. For the agent VM, use a floor of at least 384 MiB in 128 MiB increments, below a ceiling of at most 5120 MiB."
  }
}

variable "agent_lab_ssh_public_key_file" {
  description = "Path on the Terraform workstation to the public key for the Debian login."
  type        = string
  default     = "~/.ssh/id_home_server.pub"

  validation {
    condition = endswith(var.agent_lab_ssh_public_key_file, ".pub") && can(regex(
      "^(ssh-|ecdsa-|sk-)[^ ]+ [A-Za-z0-9+/=]+( |$)", trimspace(file(pathexpand(var.agent_lab_ssh_public_key_file)))
    ))
    error_message = "Set agent_lab_ssh_public_key_file to an existing OpenSSH .pub file on this machine, never a private key."
  }
}

locals {
  agent_lab_node         = "proxmox"
  agent_lab_stores       = { for s in coalesce(data.proxmox_datastores.agent_lab.datastores, []) : s.id => s }
  agent_lab_siblings     = concat(values(local.vms), values(local.containers))
  agent_lab_swap_disk_gb = 2 # Dedicated scratch block device, never a loop-backed swap file.
  # Reserve each running or boot-enabled guest's cap. A disabled VM keeps its
  # disk allocation, but releases RAM. Only VM 106 may burst above its floor.
  agent_lab_ram_siblings = concat([
    for vm in values(local.vms) : vm if try(vm.started, true) || try(vm.on_boot, true)
  ], values(local.containers))
  agent_lab_ram_floor_mb   = var.agent_lab_size.balloon_min_mb > 0 ? var.agent_lab_size.balloon_min_mb : var.agent_lab_size.memory_mb
  agent_lab_ram_budget_mb  = floor(data.proxmox_virtual_environment_node.agent_lab.memory_total / 1048576) - 2048 - sum([for g in local.agent_lab_ram_siblings : g.memory_mb])
  agent_lab_disk_budget_gb = try(floor(local.agent_lab_stores["local-lvm"].space_total / 1073741824 * 0.8), 0) - sum([for g in local.agent_lab_siblings : g.disk_gb])
}

data "proxmox_virtual_environment_node" "agent_lab" {
  node_name = local.agent_lab_node
}

data "proxmox_datastores" "agent_lab" {
  node_name = local.agent_lab_node
}

# Pinned Debian release and official SHA512SUMS; never follow a moving 'latest'
# URL for an existing boot disk. Apply normal Debian updates inside the guest.
resource "proxmox_download_file" "agent_lab_debian" {
  node_name           = local.agent_lab_node
  datastore_id        = "local"
  content_type        = "import"
  url                 = "https://cloud.debian.org/images/cloud/trixie/20261130-2678/debian-13-generic-amd64-20261130-2678.qcow2"
  file_name           = "agent-lab-debian-13-20261130-2678.qcow2"
  checksum_algorithm  = "sha512"
  checksum            = "34df5beb4e112480ee30c205083cc0890ca2b9f27471b15dcf183799c3c5a547ce0b5fa75fcf1447a353ba077a9da1fee2820ef147027a977c57ffc3f8fe7af0"
  overwrite           = false
  overwrite_unmanaged = false

  lifecycle {
    precondition {
      condition     = try(contains(local.agent_lab_stores["local"].content_types, "import"), false)
      error_message = "Enable Import alongside the existing content types on Datacenter > Storage > local before planning."
    }
  }
}

resource "proxmox_virtual_environment_vm" "agent_lab" {
  name      = "agent-lab"
  node_name = local.agent_lab_node
  vm_id     = 106
  tags      = ["agents", "terraform"]

  started             = true
  on_boot             = var.agent_lab_size.balloon_min_mb == 0 # Don't automatically start an overcommitted lab on host reboot.
  protection          = true
  reboot_after_update = false
  boot_order          = ["scsi0"]
  scsi_hardware       = "virtio-scsi-single"

  cpu {
    cores = var.agent_lab_size.cores
    type  = "host"
  }
  memory {
    dedicated = var.agent_lab_size.memory_mb      # PVE memory: maximum
    floating  = var.agent_lab_size.balloon_min_mb # PVE balloon: minimum (0 disables ballooning)
  }
  disk {
    datastore_id = "local-lvm"
    import_from  = proxmox_download_file.agent_lab_debian.id
    interface    = "scsi0"
    size         = var.agent_lab_size.disk_gb
    iothread     = true
    discard      = "on"
    backup       = true
  }
  # Guest opens this whole disk through dm-crypt with a fresh key every boot.
  # Stable serial is checked in the guest before any destructive operation.
  disk {
    datastore_id = "local-lvm"
    interface    = "scsi1"
    size         = local.agent_lab_swap_disk_gb
    serial       = "BUZZSWAP106"
    iothread     = true
    backup       = false
    replicate    = false
  }
  operating_system {
    type = "l26"
  }
  serial_device {}
  agent {
    enabled = true
    # Debian's cloud image has SSH/cloud-init, but not qemu-guest-agent.
    # Use the DHCP lease for first login rather than blocking apply on the agent.
    wait_for_ip {
      disabled = true
    }
  }

  network_device {
    bridge      = "vmbr0"
    model       = "virtio"
    mac_address = "02:48:45:52:4D:6A"
  }
  initialization {
    datastore_id = "local-lvm"
    ip_config {
      ipv4 {
        address = "dhcp"
      }
    }
    user_account {
      username = "debian"
      keys     = [trimspace(file(pathexpand(var.agent_lab_ssh_public_key_file)))]
    }
  }

  # Compare capacities, not transient free RAM/disk, so later plans don't
  # count this running VM twice. Check untracked guests/snapshots separately.
  lifecycle {
    prevent_destroy = true
    precondition {
      condition     = var.agent_lab_size.cores <= data.proxmox_virtual_environment_node.agent_lab.cpu_count
      error_message = "The VM requests more vCPUs than there are logical CPUs on the node. Reduce agent_lab_size.cores."
    }
    precondition {
      condition     = local.agent_lab_ram_floor_mb <= local.agent_lab_ram_budget_mb
      error_message = "Not enough physical RAM: the ${local.agent_lab_ram_floor_mb} MiB fixed allocation or balloon floor exceeds the ${max(0, local.agent_lab_ram_budget_mb)} MiB left after the running or boot-enabled managed guest caps and 2 GiB for PVE. Do not count swap as physical RAM."
    }
    precondition {
      condition     = try(local.agent_lab_stores["local-lvm"].active, false) && var.agent_lab_size.disk_gb + local.agent_lab_swap_disk_gb <= local.agent_lab_disk_budget_gb
      error_message = "local-lvm must be active. With 20% headroom and the other managed disks, this VM has ${max(0, local.agent_lab_disk_budget_gb)} GiB for its root and ${local.agent_lab_swap_disk_gb} GiB swap disks combined. Reduce a new root disk before creation or expand the pool."
    }
  }
}
