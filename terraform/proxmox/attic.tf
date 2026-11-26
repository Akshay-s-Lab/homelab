resource "infisical_secret_folder" "attic" {
  project_id       = infisical_project.homelab.id
  environment_slug = var.infisical_environment_slug
  folder_path      = "/platform"
  name             = "attic"
  description      = "Key the Attic Nix binary cache signs its access tokens with."
}

resource "tls_private_key" "attic_token" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

resource "infisical_secret" "attic_token_rs256_secret" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.attic.path
  name         = "TOKEN_RS256_SECRET_BASE64"
  value        = base64encode(tls_private_key.attic_token.private_key_pem)
}
