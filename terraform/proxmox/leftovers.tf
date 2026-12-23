resource "controld_custom_rule" "leftover" {
  for_each = toset(["homelab", "longhorn-homelab", "tv"])

  profile_id = local.controld_profile
  group      = local.controld_folder
  hostname   = "${each.key}.${var.cloudflare_zone}"
  do         = 2
  status     = true
  via        = "192.168.30.10"
}

import {
  for_each = toset(["homelab", "longhorn-homelab", "tv"])
  to       = controld_custom_rule.leftover[each.key]
  id       = "${local.controld_profile}/${each.key}.${var.cloudflare_zone}"
}
