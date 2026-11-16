resource "infisical_secret_folder" "mosquitto" {
  project_id       = infisical_project.homelab.id
  environment_slug = var.infisical_environment_slug
  folder_path      = "/platform"
  name             = "mosquitto"
  description      = "Passwords the MQTT clients use on the home-assistant Mosquitto broker."
}

resource "random_password" "mosquitto_homeassistant" {
  length  = 40
  special = false
}

resource "random_password" "mosquitto_nodered" {
  length  = 40
  special = false
}

resource "random_password" "mosquitto_glasshouse" {
  length  = 40
  special = false
}

resource "infisical_secret" "mosquitto_homeassistant_password" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.mosquitto.path
  name         = "HOMEASSISTANT_PASSWORD"
  value        = random_password.mosquitto_homeassistant.result
}

resource "infisical_secret" "mosquitto_nodered_password" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.mosquitto.path
  name         = "NODERED_PASSWORD"
  value        = random_password.mosquitto_nodered.result
}

resource "infisical_secret" "mosquitto_glasshouse_password" {
  workspace_id = infisical_project.homelab.id
  env_slug     = var.infisical_environment_slug
  folder_path  = infisical_secret_folder.mosquitto.path
  name         = "GLASSHOUSE_PASSWORD"
  value        = random_password.mosquitto_glasshouse.result
}
