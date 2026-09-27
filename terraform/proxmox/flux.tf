resource "tls_private_key" "flux" {
  algorithm = "ED25519"
}

resource "flux_bootstrap_git" "this" {
  depends_on = [talos_cluster_kubeconfig.this]

  embedded_manifests = true
  path               = "kubernetes/clusters/homelab"

  kustomization_override = file("${path.module}/flux-kustomization.yaml")
}
