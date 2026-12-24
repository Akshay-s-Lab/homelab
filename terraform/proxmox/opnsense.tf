import {
  to = proxmox_virtual_environment_vm.opnsense
  id = "pve/100"
}

resource "proxmox_virtual_environment_vm" "opnsense" {
  name          = "opnsense"
  node_name     = "pve"
  vm_id         = 100
  machine       = "q35"
  bios          = "seabios"
  scsi_hardware = "virtio-scsi-single"
  boot_order    = ["scsi0"]
  on_boot       = false

  agent {
    enabled = true
  }

  cpu {
    cores = 4
    type  = "host"
  }

  memory {
    dedicated = 4096
  }

  disk {
    datastore_id = proxmox_storage_lvmthin.local_lvm.id
    interface    = "scsi0"
    size         = 32
    discard      = "on"
    iothread     = true
    ssd          = true
  }

  network_device {
    bridge      = proxmox_network_linux_bridge.management["pve"].name
    mac_address = "BC:24:11:1F:10:D0"
    vlan_id     = var.proxmox_lb_vlan
    queues      = 4
  }

  network_device {
    bridge      = "vmbr1"
    mac_address = "BC:24:11:A8:83:D1"
    queues      = 4
  }

  operating_system {
    type = "other"
  }

  serial_device {}

  vga {
    type = "serial0"
  }
}
