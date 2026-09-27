#!/usr/bin/env bash
set -euo pipefail

apk add --no-cache privoxy tailscale
tailscaled --tun=userspace-networking --socks5-server=127.0.0.1:1055 --state=mem: > "$RUNNER_TEMP/tailscaled.log" 2>&1 &
sleep 2
tailscale up \
  --client-id="$TAILSCALE_OIDC_CLIENT_ID" \
  --id-token="$TAILSCALE_AUTH_JWT" \
  --advertise-tags=tag:ci \
  --accept-routes \
  --hostname="gitlab-${CI_JOB_ID}"
cat > "$RUNNER_TEMP/privoxy.conf" <<'EOF'
listen-address 127.0.0.1:8118
forward-socks5 / 127.0.0.1:1055 .
EOF
privoxy --no-daemon "$RUNNER_TEMP/privoxy.conf" > "$RUNNER_TEMP/privoxy.log" 2>&1 &
export ALL_PROXY=socks5://127.0.0.1:1055
export HTTP_PROXY=http://127.0.0.1:8118
export HTTPS_PROXY="$HTTP_PROXY"
export NO_PROXY="127.0.0.1,localhost,.cloudflare.com,.github.com,.githubusercontent.com,.gitlab.com,.hashicorp.com,.infisical.com,.oraclecloud.com,.talos.dev,.terraform.io"
export no_proxy="$NO_PROXY"
