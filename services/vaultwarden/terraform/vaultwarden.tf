resource "proxmox_virtual_environment_vm" "vaultwarden_cluster" {
  count     = 3
  name      = "vaultwarden-0${count.index + 1}"
  # Live VM ids (restored estate): vaultwarden-01=112@proxmox-01, -02=129@proxmox-03, -03=128@proxmox-03.
  # BIOS/machine must match the live (restored) VMs — ovmf/q35; a mismatch forces replacement.
  bios    = "ovmf"
  machine = "q35"
  # Live VMs have an EFI disk (ovmf); not declaring it forces replacement.
  efi_disk {
    datastore_id      = "ceph-vm"
    type              = "4m"
    pre_enrolled_keys = true
  }
  description = "Managed by Terraform - Base Ubuntu Template."
  # node_name is single-valued with count (node drift is ignored below — HA moves them anyway).
  vm_id     = [112, 129, 128][count.index]
  node_name = "proxmox-03"

  # Enable the QEMU guest agent now that it's installed in the guest
  agent {
    enabled = true
  }

  clone {
    vm_id = 1009 
  }

  initialization {
    datastore_id = "ceph-vm"

    ip_config {
      ipv4 {
        address = "10.10.10.${207 + count.index}/24"
        gateway = "10.10.10.1"
      }
    }

    user_account {
      username = var.ssh_user
      keys     = [
        var.ssh_public_key,
        file("/home/jthairu/.ssh/id_ed25519.pub")
      ]
      password = var.ssh_password  
    }
  }

  lifecycle {
    ignore_changes = [
      node_name,
      initialization,
      network_device[0].mac_address,
      clone
    ]
  }
}