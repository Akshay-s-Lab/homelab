terraform {
  required_version = "~> 1.17.0"

  backend "oci" {
    bucket    = "cloudlab-terraform-state"
    namespace = "bms1yohq0tse"
    key       = "cloudlab/proxmox.tfstate"
    region    = "ap-mumbai-1"

    auth                = "SecurityToken"
    config_file_profile = "tenancy-1"
  }

  required_providers {
    cloudflare = {
      source  = "cloudflare/cloudflare"
      version = "~> 5.22"
    }
    controld = {
      source  = "baptistecdr/controld"
      version = "0.0.11"
    }
  }
}
