resource "tls_private_key" "runner_up" {
  algorithm = "ED25519"
}

resource "infisical_secret_folder" "runner_up" {
  project_id       = infisical_project.homelab.id
  environment_slug = var.infisical_environment_slug
  folder_path      = "/platform"
  name             = "runner-up"
  description      = "SSH key the runner-up coordinator uses to reach the Mac runners."
}

resource "infisical_secret" "runner_up_ssh_private_key" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.runner_up.path
  name         = "SSH_PRIVATE_KEY"
  value        = tls_private_key.runner_up.private_key_openssh
}

output "runner_up_ssh_public_key" {
  description = "Public key the Mac runners authorize for the runner-up coordinator."
  value       = trimspace(tls_private_key.runner_up.public_key_openssh)
}
