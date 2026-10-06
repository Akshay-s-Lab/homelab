# homelab

Home-side infrastructure: the Proxmox hosts on the LAN and the Kubernetes cluster running on them.

The OCI-hosted cluster and its Terraform live separately in
[cloudlab](https://gitlab.com/KakatkarAkshay/cloudlab).

## Layout

```
terraform/proxmox/   Proxmox VE host configuration (network, storage, repositories, PCI mappings)
kubernetes/          Flux tree for the home cluster
  apps/
  clusters/
  infrastructure/
  observability/
```

## Nodes

| Node      | Address        | Hardware                     | Notes                     |
| --------- | -------------- | ---------------------------- | ------------------------- |
| `pve`     | `192.168.20.2` | Intel N150                   | iGPU passed through        |
| `pve-mac` | `192.168.20.3` | Late 2012 Mac Mini, i5-3210M | 2 cores / 4 threads        |

Both sit on VLAN 20 (management), reached through trunk ports on the router. Each host runs
`vmbr0` as a vlan-aware bridge carrying VLAN 10 (IoT) and VLAN 20, with the management address on
`vmbr0.20`.

## Public access behind CGNAT

Cloudflare Tunnel connects outbound from the `cloudflared` namespace to Cloudflare,
then forwards HTTPS to `traefik.traefik.svc.cluster.local:443`. Two connectors use
the chart's default pod settings. Origin TLS is verified using the incoming hostname, and Traefik
continues to enforce the existing application routing and Authentik middleware.

Terraform manages the tunnel, remote ingress configuration, and the proxied
`homelab-gateway.kakatkarakshay.dev` CNAME. ExternalDNS continues to point application
hostnames at this gateway; no wildcard DNS record is created. Blocky's local DNS
overrides remain unchanged.

Supply `TF_VAR_cloudflare_tunnel_api_token` locally or the masked GitLab CI variable
`TF_VAR_CLOUDFLARE_TUNNEL_API_TOKEN`. This management token needs **Account → API Tokens →
Edit** on the account identified by `cloudflare_account_id`. Terraform uses it to
create a dedicated account token with **Cloudflare Tunnel Write** permission.
DNS changes use the
existing separate DNS token. The old public-IP CI variable is no longer needed.

The connector runs through Flux using Cloudflare's official
`cloudflare-tunnel-remote` chart, with a pinned cloudflared image. The connector
token is stored in Infisical at `/platform/cloudflare/TUNNEL_TOKEN` and synchronized
by External Secrets into `flux-system/cloudflared-helm-token`. Flux supplies the
token through `valuesFrom`; the chart creates the runtime secret in `cloudflared`.
The official chart also stores the supplied token in Helm release metadata, so
access to Helm release secrets must be restricted. For initial deployment, create the tunnel
and token before deploying the connectors, verify that connectors are ready, then
change the gateway DNS record to the tunnel CNAME.

Public uploads are subject to Cloudflare plan limits; use local access or Tailscale
for uploads that exceed them. Public raw DNS-over-TLS on port 853 is not supported
by this HTTP tunnel; use Tailscale or an independently reachable endpoint for DoT.

## State backend

Terraform state is held in OCI Object Storage, not in this repo. Backend credentials are supplied
at `terraform init` time via `-backend-config`; see the workflow in `.github/workflows/`.

## CI

`terraform.yml` plans on pull requests and applies on pushes to `main`. The runner joins Tailscale
to reach the home network, so these repository secrets and variables must be set:

| Kind     | Name                                                                                                            |
| -------- | --------------------------------------------------------------------------------------------------------------- |
| Secrets  | `TF_VAR_PROXMOX_API_TOKEN`, `TF_VAR_OCI_PRIVATE_KEY`, `TF_VAR_TENANCY_1_OCID`, `TF_VAR_TENANCY_1_USER_OCID`, `TAILSCALE_OAUTH_CLIENT_ID` |
| Variables | `TF_VAR_OCI_FINGERPRINT`, `TAILSCALE_AUDIENCE`                                                                  |
