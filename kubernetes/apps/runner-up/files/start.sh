#!/bin/sh
set -eu

apk add --no-cache curl jq openssl openssh-client >/dev/null

config=/etc/runner-up/config.json
version=$(jq -r .release.version "$config")
sha256=$(jq -r '.release.sha256["linux-amd64"]' "$config")

if [ ! -x /state/program/current ]; then
  bootstrap=/state/bootstrap
  mkdir -p "$bootstrap"
  curl -fsSL -o "$bootstrap/runner-up.tar.gz" \
    "https://github.com/kunchenguid/runner-up/releases/download/$version/runner-up-$version-linux-amd64.tar.gz"
  echo "$sha256  $bootstrap/runner-up.tar.gz" | sha256sum -c -
  tar -xzf "$bootstrap/runner-up.tar.gz" -C "$bootstrap"
  "$bootstrap/runner-up" update --config "$config"
fi

mkdir -p "$HOME"
exec /state/program/current serve --config "$config"
