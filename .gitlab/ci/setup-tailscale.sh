#!/usr/bin/env bash
set -euo pipefail

curl --fail --silent --show-error --location https://tailscale.com/install.sh | sh
tailscaled --tun=userspace-networking --socks5-server=127.0.0.1:1055 --state=mem: > "$RUNNER_TEMP/tailscaled.log" 2>&1 &
sleep 2
tailscale up \
  --auth-key="${TF_VAR_TAILSCALE_CLIENT_SECRET}?preauthorized=true&ephemeral=true" \
  --advertise-tags=tag:ci \
  --accept-routes \
  --hostname="gitlab-${CI_JOB_ID}"
export ALL_PROXY=socks5://127.0.0.1:1055
