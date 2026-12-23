removed {
  from = flux_bootstrap_git.this
  lifecycle {
    destroy = false
  }
}

removed {
  from = kubernetes_secret_v1.flux_private
  lifecycle {
    destroy = false
  }
}

removed {
  from = kubernetes_secret_v1.infisical_eso
  lifecycle {
    destroy = false
  }
}

removed {
  from = talos_machine_configuration_apply.node
  lifecycle {
    destroy = false
  }
}

removed {
  from = talos_machine_bootstrap.this
  lifecycle {
    destroy = false
  }
}

removed {
  from = talos_cluster_kubeconfig.this
  lifecycle {
    destroy = false
  }
}

removed {
  from = talos_machine_secrets.this
  lifecycle {
    destroy = false
  }
}

removed {
  from = talos_image_factory_schematic.this
  lifecycle {
    destroy = false
  }
}
