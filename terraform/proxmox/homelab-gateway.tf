resource "cloudflare_dns_record" "homelab_gateway" {
  zone_id = var.cloudflare_zone_id
  name    = "homelab-gateway.${var.cloudflare_zone}"
  type    = "CNAME"
  content = "${cloudflare_zero_trust_tunnel_cloudflared.homelab.id}.cfargotunnel.com"
  ttl     = 1
  proxied = true
}

resource "cloudflare_zero_trust_tunnel_cloudflared" "homelab" {
  provider   = cloudflare.tunnel
  account_id = var.cloudflare_account_id
  name       = "homelab"
  config_src = "cloudflare"
}

data "cloudflare_account_api_token_permission_groups_list" "tunnel_write" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "Cloudflare Tunnel Write"
  scope      = "com.cloudflare.api.account"
}

resource "cloudflare_account_token" "homelab_tunnel" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "homelab-tunnel"
  policies = [
    {
      effect = "allow"
      permission_groups = [
        { id = data.cloudflare_account_api_token_permission_groups_list.tunnel_write.result[0].id },
      ]
      resources = jsonencode({
        "com.cloudflare.api.account.${var.cloudflare_account_id}" = "*"
      })
    },
  ]
}

resource "cloudflare_zero_trust_tunnel_cloudflared_config" "homelab" {
  provider   = cloudflare.tunnel
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.homelab.id
  config = {
    ingress = [
      {
        hostname = "*.${var.cloudflare_zone}"
        service  = "https://traefik.traefik.svc.cluster.local:443"
        origin_request = {
          match_sn_ito_host = true
          no_tls_verify     = false
        }
      },
      { service = "http_status:404" },
    ]
  }
}

data "cloudflare_zero_trust_tunnel_cloudflared_token" "homelab" {
  provider   = cloudflare.tunnel
  account_id = var.cloudflare_account_id
  tunnel_id  = cloudflare_zero_trust_tunnel_cloudflared.homelab.id
}

resource "infisical_secret" "cloudflared_token" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = "/platform/cloudflare"
  name         = "TUNNEL_TOKEN"
  value        = data.cloudflare_zero_trust_tunnel_cloudflared_token.homelab.token
}
