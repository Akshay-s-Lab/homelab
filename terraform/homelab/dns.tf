locals {
  controld_profile = "512900pnqviln"
  controld_folder  = 3

  server = "192.168.20.2"
  broker = "192.168.10.35"

  sites = toset(["bluebubbles", "home-assistant", "node-red", "speedtest"])

  local_records = merge(
    { for site in local.sites : "${site}.${var.cloudflare_zone}" => local.server },
    {
      "mqtt.narwaltech.com"   = local.broker
      "*-mqtt.narwaltech.com" = local.broker
    },
  )
}

resource "controld_custom_rule" "local" {
  for_each = local.local_records

  profile_id = local.controld_profile
  group      = local.controld_folder
  hostname   = each.key
  do         = 2
  status     = true
  via        = each.value
}

resource "cloudflare_dns_record" "site" {
  for_each = local.sites

  zone_id = var.cloudflare_zone_id
  name    = "${each.key}.${var.cloudflare_zone}"
  type    = "CNAME"
  content = cloudflare_dns_record.homelab_gateway.name
  ttl     = 1
  proxied = true
}

data "controld_profile" "roaming" {
  name = "Roaming Shield"
}

resource "controld_custom_rule" "block_sift" {
  for_each = {
    home    = local.controld_profile
    roaming = data.controld_profile.roaming.id
  }

  profile_id = each.value
  hostname   = "s-cdn.anthropic.com"
  do         = 0
  status     = true
}
