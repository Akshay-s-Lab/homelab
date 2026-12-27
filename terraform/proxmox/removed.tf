removed {
  from = proxmox_network_linux_bridge.management
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_network_linux_vlan.management
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_storage_directory.local
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_storage_lvmthin.local_lvm
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_apt_standard_repository.no_subscription
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_apt_repository.no_subscription
  lifecycle {
    destroy = false
  }
}

removed {
  from = proxmox_apt_repository.enterprise_disabled
  lifecycle {
    destroy = false
  }
}
