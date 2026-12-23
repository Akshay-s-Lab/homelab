terraform {
  required_version = "~> 1.17.0"

  backend "oci" {
    bucket    = "cloudlab-terraform-state"
    namespace = "bms1yohq0tse"
    key       = "cloudlab/proxmox.tfstate"
    region    = "ap-mumbai-1"
  }

  required_providers {
    proxmox = {
      source  = "bpg/proxmox"
      version = "~> 0.127"
    }
    talos = {
      source  = "siderolabs/talos"
      version = "~> 0.12.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    flux = {
      source  = "fluxcd/flux"
      version = "~> 1.9"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.3"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 3.0"
    }
    infisical = {
      source  = "infisical/infisical"
      version = "~> 0.20"
    }
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.22"
    }
    controld = {
      source  = "baptistecdr/controld"
      version = "0.0.9"
    }
  }
}
