#!/usr/bin/env bash
set -euo pipefail

apk add --no-cache tailscale
tailscaled --tun=userspace-networking --socks5-server=127.0.0.1:1055 --state=mem: > "$RUNNER_TEMP/tailscaled.log" 2>&1 &
sleep 2
tailscale up \
  --client-id="$TAILSCALE_OIDC_CLIENT_ID" \
  --id-token="$TAILSCALE_AUTH_JWT" \
  --advertise-tags=tag:ci \
  --accept-routes \
  --hostname="gitlab-${CI_JOB_ID}"
export ALL_PROXY=socks5://127.0.0.1:1055
export HTTP_PROXY="$ALL_PROXY"
export HTTPS_PROXY="$ALL_PROXY"
export NO_PROXY="127.0.0.1,localhost,.cloudflare.com,.github.com,.githubusercontent.com,.gitlab.com,.hashicorp.com,.infisical.com,.oraclecloud.com,.talos.dev,.terraform.io"
export no_proxy="$NO_PROXY"
