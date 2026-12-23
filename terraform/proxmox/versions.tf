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
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
    github = {
      source  = "integrations/github"
      version = "~> 6.13"
    }
    tls = {
      source  = "hashicorp/tls"
      version = "~> 4.3"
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
