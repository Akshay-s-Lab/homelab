locals {
  endpoint = "https://${split("/", var.proxmox_nodes[var.proxmox_api_node].bridge_address)[0]}:8006"
}

provider "proxmox" {
  endpoint  = local.endpoint
  api_token = var.proxmox_api_token
  insecure  = true
}

provider "cloudflare" {
  api_token = data.terraform_remote_state.cloudlab.outputs.cloudflare_api_token
}

provider "cloudflare" {
  alias     = "tunnel"
  api_token = cloudflare_account_token.homelab_tunnel.value
}

provider "cloudflare" {
  alias     = "token_admin"
  api_token = var.cloudflare_tunnel_api_token
}

provider "controld" {
  api_token = var.controld_api_token
}
