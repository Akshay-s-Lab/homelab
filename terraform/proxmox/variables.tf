variable "proxmox_api_token" {
  description = "Proxmox VE API token in user@realm!tokenid=uuid form."
  type        = string
  sensitive   = true
}

variable "proxmox_nodes" {
  description = "Cluster nodes keyed by node name, with the IPv4 CIDR each carries on the management VLAN."
  type = map(object({
    bridge_address = string
  }))

  default = {
    pve = {
      bridge_address = "192.168.20.2/24"
    }
    pve-mac = {
      bridge_address = "192.168.20.3/24"
    }
  }

  validation {
    condition     = alltrue([for node in var.proxmox_nodes : can(cidrnetmask(node.bridge_address))])
    error_message = "Every bridge_address must be an IPv4 CIDR, e.g. 192.168.20.2/24."
  }

  validation {
    condition     = length(var.proxmox_nodes) > 0
    error_message = "proxmox_nodes must contain at least one node."
  }
}

variable "proxmox_enterprise_repos" {
  description = "Enterprise apt source files to keep disabled, per node. Fresh installs ship these enabled and error without a subscription."
  type        = map(list(string))

  default = {
    pve-mac = [
      "/etc/apt/sources.list.d/pve-enterprise.sources",
      "/etc/apt/sources.list.d/ceph.sources",
    ]
  }

  validation {
    condition     = alltrue([for node in keys(var.proxmox_enterprise_repos) : contains(keys(var.proxmox_nodes), node)])
    error_message = "Every key in proxmox_enterprise_repos must be a key in proxmox_nodes."
  }
}

variable "proxmox_api_node" {
  description = "Node whose management address the provider connects to. Any cluster member can serve the whole cluster."
  type        = string
  default     = "pve"

  validation {
    condition     = length(var.proxmox_api_node) > 0
    error_message = "proxmox_api_node must not be empty."
  }
}

variable "proxmox_bridge_gateway" {
  description = "Default gateway reachable over the management VLAN."
  type        = string
  default     = "192.168.20.1"

  validation {
    condition     = can(cidrhost("${var.proxmox_bridge_gateway}/32", 0))
    error_message = "proxmox_bridge_gateway must be a valid IPv4 address."
  }
}

variable "proxmox_management_vlan" {
  description = "VLAN carrying Proxmox management traffic."
  type        = number
  default     = 20

  validation {
    condition     = var.proxmox_management_vlan >= 1 && var.proxmox_management_vlan <= 4094
    error_message = "proxmox_management_vlan must be between 1 and 4094."
  }
}

variable "proxmox_iot_vlan" {
  description = "VLAN carrying IoT devices."
  type        = number
  default     = 10

  validation {
    condition     = var.proxmox_iot_vlan >= 1 && var.proxmox_iot_vlan <= 4094
    error_message = "proxmox_iot_vlan must be between 1 and 4094."
  }
}

variable "tailscale_client_secret" {
  description = "Tailscale OAuth client secret used as the node auth key; tags come from --advertise-tags."
  type        = string
  sensitive   = true
}

variable "cloudflare_zone" {
  description = "Cloudflare DNS zone the homelab publishes into."
  type        = string
}

variable "cloudflare_zone_id" {
  description = "Cloudflare DNS zone ID the homelab publishes into."
  type        = string
}

variable "cloudflare_account_id" {
  description = "Cloudflare account ID that owns the homelab tunnel."
  type        = string
  default     = "d78cbbb8fe6088741d7e81a3df977f80"
}

variable "cloudflare_tunnel_api_token" {
  description = "Cloudflare API token with Account API Tokens Write permission to manage the dedicated tunnel token."
  type        = string
  sensitive   = true
}
