data "cloudflare_account_api_token_permission_groups_list" "dns" {
  provider = cloudflare.token_admin
  for_each = toset(["DNS Write", "Zone Read"])

  account_id = var.cloudflare_account_id
  name       = each.key
  scope      = "com.cloudflare.api.account.zone"
}

resource "cloudflare_account_token" "homelab_dns" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "homelab-dns"
  policies = [
    {
      effect            = "allow"
      permission_groups = [for group in data.cloudflare_account_api_token_permission_groups_list.dns : { id = group.result[0].id }]
      resources = jsonencode({
        "com.cloudflare.api.account.zone.${var.cloudflare_zone_id}" = "*"
      })
    },
  ]
}
