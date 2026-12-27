data "cloudflare_account_api_token_permission_groups_list" "r2_write" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "Workers R2 Storage Write"
  scope      = "com.cloudflare.api.account"
}

data "cloudflare_account_api_token_permission_groups_list" "r2_object_write" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "Workers R2 Storage Bucket Item Write"
  scope      = "com.cloudflare.edge.r2.bucket"
}

resource "cloudflare_account_token" "homelab_r2" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "homelab-r2"
  policies = [
    {
      effect = "allow"
      permission_groups = [
        { id = data.cloudflare_account_api_token_permission_groups_list.r2_write.result[0].id },
      ]
      resources = jsonencode({
        "com.cloudflare.api.account.${var.cloudflare_account_id}" = "*"
      })
    },
  ]
}

resource "cloudflare_r2_bucket" "bluebubbles_releases" {
  provider   = cloudflare.r2
  account_id = var.cloudflare_account_id
  name       = "bluebubbles-releases"
  location   = "apac"
}

resource "cloudflare_r2_custom_domain" "bluebubbles_releases" {
  provider    = cloudflare.r2
  account_id  = var.cloudflare_account_id
  bucket_name = cloudflare_r2_bucket.bluebubbles_releases.name
  domain      = "bluebubbles-releases.${var.cloudflare_zone}"
  zone_id     = var.cloudflare_zone_id
  enabled     = true
  min_tls     = "1.2"
}

resource "cloudflare_account_token" "bluebubbles_releases_upload" {
  provider   = cloudflare.token_admin
  account_id = var.cloudflare_account_id
  name       = "bluebubbles-releases-upload"
  policies = [
    {
      effect = "allow"
      permission_groups = [
        { id = data.cloudflare_account_api_token_permission_groups_list.r2_object_write.result[0].id },
      ]
      resources = jsonencode({
        "com.cloudflare.edge.r2.bucket.${var.cloudflare_account_id}_default_${cloudflare_r2_bucket.bluebubbles_releases.name}" = "*"
      })
    },
  ]
}
