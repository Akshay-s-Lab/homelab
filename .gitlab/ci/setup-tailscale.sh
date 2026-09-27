#!/usr/bin/env bash
set -euo pipefail

apk add --no-cache tailscale
tailscaled --tun=userspace-networking --socks5-server=127.0.0.1:1055 --state=mem: > "$RUNNER_TEMP/tailscaled.log" 2>&1 &
sleep 2
tailscale up \
  --auth-key="${TF_VAR_TAILSCALE_CLIENT_SECRET}?preauthorized=true&ephemeral=true" \
  --advertise-tags=tag:k8s-homelab \
  --accept-routes \
  --hostname="gitlab-${CI_JOB_ID}"
export ALL_PROXY=socks5://127.0.0.1:1055
