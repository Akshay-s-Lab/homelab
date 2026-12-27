provider "cloudflare" {
  api_token = data.terraform_remote_state.cloudlab.outputs.cloudflare_api_token
}

provider "cloudflare" {
  alias     = "tunnel"
  api_token = cloudflare_account_token.homelab_tunnel.value
}

provider "cloudflare" {
  alias     = "r2"
  api_token = cloudflare_account_token.homelab_r2.value
}

provider "cloudflare" {
  alias     = "token_admin"
  api_token = var.cloudflare_tunnel_api_token
}

provider "controld" {
  api_token = var.controld_api_token
}
