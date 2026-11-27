resource "tls_private_key" "flux_private" {
  algorithm = "ED25519"
}

resource "github_repository_deploy_key" "flux_private" {
  repository = var.private_repository
  title      = "flux-homelab-terraform"
  key        = trimspace(tls_private_key.flux_private.public_key_openssh)
  read_only  = true
}

data "kubernetes_secret_v1" "flux_system" {
  depends_on = [flux_bootstrap_git.this]

  metadata {
    name      = "flux-system"
    namespace = "flux-system"
  }
}

resource "kubernetes_secret_v1" "flux_private" {
  depends_on = [flux_bootstrap_git.this]

  metadata {
    name      = var.private_repository
    namespace = "flux-system"
  }

  data = {
    identity       = tls_private_key.flux_private.private_key_openssh
    "identity.pub" = tls_private_key.flux_private.public_key_openssh
    known_hosts    = data.kubernetes_secret_v1.flux_system.data["known_hosts"]
  }
}
