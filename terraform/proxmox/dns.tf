locals {
  controld_profile = "512900pnqviln"
  controld_folder  = 3

  yuzu   = "192.168.20.3"
  broker = "192.168.10.35"

  sites = toset(["bluebubbles", "home-assistant", "node-red", "speedtest"])

  local_records = merge(
    { for site in local.sites : "${site}.${var.cloudflare_zone}" => local.yuzu },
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

import {
  for_each = local.local_records
  to       = controld_custom_rule.local[each.key]
  id       = "${local.controld_profile}/${each.key}"
}

import {
  for_each = {
    bluebubbles    = "3a7c5c913930a35156c90fe9341e178b"
    home-assistant = "e4a0f715108681cdadd857fd340f6576"
    node-red       = "2421fef558f44c7eda2d02a7a9c256f8"
    speedtest      = "55569bc39fb15986a558aa012f4003cd"
  }
  to = cloudflare_dns_record.site[each.key]
  id = "${var.cloudflare_zone_id}/${each.value}"
}
