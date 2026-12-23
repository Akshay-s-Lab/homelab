# homelab

Services that run at home, as NixOS modules, plus the Kubernetes cluster they are moving away from.

The OCI-hosted cluster and its Terraform live separately in
[cloudlab](https://github.com/Akshay-s-Lab/cloudlab).

## Layout

```
flake.nix            Exports nixosModules.default
nixos/               The services, one file each
  home.nix           Everything specific to this home: addresses, secrets, and what is enabled
kubernetes/          Flux tree for the old cluster
terraform/proxmox/   Proxmox host, Talos cluster, and Cloudflare Tunnel configuration
```

## Machines

| Machine | Address        | Hardware                     | Runs                                       |
| ------- | -------------- | ---------------------------- | ------------------------------------------ |
| Yuzu    | `192.168.20.3` | Late 2012 Mac mini, i5-3210M | NixOS with the services in `nixos/`        |
| `pve`   | `192.168.20.2` | Intel N150                   | Proxmox with the old single-node cluster   |

Both sit on VLAN 20 (management). Yuzu also joins VLAN 10 (IoT).

## Services

| Service        | Address                                   | Login     |
| -------------- | ----------------------------------------- | --------- |
| Home Assistant | `home-assistant.kakatkarakshay.dev`       | Its own   |
| Node-RED       | `node-red.kakatkarakshay.dev`             | Authentik |
| BlueBubbles    | `bluebubbles.kakatkarakshay.dev`          | Authentik, except its API |
| OpenSpeedTest  | `speedtest.kakatkarakshay.dev`            | None      |
| Matter server  | Local to Yuzu                             |           |
| Mosquitto      | Local to Yuzu, and `192.168.10.35` for the robot vacuum | Password |

nginx serves every site with one wildcard certificate. Home Assistant keeps its history in PostgreSQL.
Mosquitto stands in for the robot vacuum's cloud broker, so it accepts the robot's address only and
uses a ZeroSSL certificate.

## Using it

A NixOS host imports the flake together with sops-nix and points it at its encrypted secrets:

```nix
{
  imports = [ inputs.homelab.nixosModules.default ];
  homelab.secretsDir = ./secrets;
}
```

`nixos/home.nix` lists the files that folder must hold. The host names its VLAN interfaces `management`
and `iot`, and uses systemd-networkd.

Yuzu's configuration lives in a private repository. A change here reaches Yuzu once that repository
updates its lock file, which happens daily.

To add a service, create `nixos/<service>.nix`, import it in `nixos/default.nix`, and give it a
subdomain with `homelab.sites.<name>`. List its data in `homelab.backup.paths`.

## Updates

Renovate updates the container images in `nixos/`, pinned by version and digest, and merges them by itself.

## Backups

Restic backs up Home Assistant, its database, Matter, Node-RED, and Mosquitto to Google Drive every
night at about 03:00 IST. Backups are encrypted, and the last 7 days are kept.

## Public access behind CGNAT

A Cloudflare Tunnel connects outbound to Cloudflare and forwards HTTPS to Yuzu, verifying its
certificate. Its connectors still run in the old cluster. Terraform manages the tunnel and the
`homelab-gateway.kakatkarakshay.dev` record that public hostnames point at.

## State backend

Terraform state is held in OCI Object Storage, not in this repo. Backend credentials are supplied
at `terraform init` time via `-backend-config`; see the workflow in `.github/workflows/`.

## CI

`terraform.yml` plans on pull requests and applies on pushes to `main`. It runs on the
`homelab-infra` runner, which sits on the home network. The secrets and variables it needs are
listed in the workflow's `env` block.
