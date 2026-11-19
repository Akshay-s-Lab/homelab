resource "infisical_secret_folder" "home_assistant" {
  project_id       = infisical_project.homelab.id
  environment_slug = var.infisical_environment_slug
  folder_path      = "/platform"
  name             = "home-assistant"
  description      = "Credentials Home Assistant uses for its Google Assistant integration."
}

resource "infisical_secret" "home_assistant_google_service_account" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.home_assistant.path
  name         = "GOOGLE_SERVICE_ACCOUNT"
  value        = var.google_assistant_service_account
}
