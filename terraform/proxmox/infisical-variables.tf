variable "infisical_host" {
  description = "Base URL of the Infisical instance."
  type        = string
  default     = "https://eu.infisical.com"
}

variable "infisical_auth_method" {
  description = "Infisical machine identity auth method. Local runs use universal; CI uses oidc."
  type        = string
  default     = "universal"

  validation {
    condition     = contains(["oidc", "universal"], var.infisical_auth_method)
    error_message = "infisical_auth_method must be oidc or universal."
  }
}

variable "infisical_org_id" {
  description = "Infisical organization ID that owns the homelab project."
  type        = string
}

variable "infisical_environment_slug" {
  description = "Infisical environment secrets are read from."
  type        = string
  default     = "prod"
}

variable "authentik_outpost_token" {
  description = "Token issued by authentik for the homelab proxy outpost."
  type        = string
  sensitive   = true
}

variable "controld_api_token" {
  description = "Control D API token with write access, used by the external-dns Control D webhook."
  type        = string
  sensitive   = true
}

variable "google_assistant_service_account" {
  description = "JSON key of the Google service account Home Assistant uses to report state to HomeGraph."
  type        = string
  sensitive   = true
}

variable "zerossl_eab_hmac_key" {
  description = "HMAC key of the ZeroSSL ACME external account binding used by cert-manager."
  type        = string
  sensitive   = true
}
