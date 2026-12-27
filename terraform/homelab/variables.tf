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

variable "controld_api_token" {
  description = "Control D API token that manages the local DNS records."
  type        = string
  sensitive   = true
}
