#!/usr/bin/env bash
set -euo pipefail

curl --fail --location --silent --show-error \
  "https://github.com/siderolabs/talos/releases/download/$TARGET_TALOS/talosctl-linux-amd64" \
  --output "$RUNNER_TEMP/talosctl-linux-amd64"
curl --fail --location --silent --show-error \
  "https://github.com/siderolabs/talos/releases/download/$TARGET_TALOS/sha256sum.txt" \
  --output "$RUNNER_TEMP/sha256sum.txt"
grep ' talosctl-linux-amd64$' "$RUNNER_TEMP/sha256sum.txt" > "$RUNNER_TEMP/talosctl.sha256"
(cd "$RUNNER_TEMP" && sha256sum --check talosctl.sha256)
install -m 755 "$RUNNER_TEMP/talosctl-linux-amd64" /usr/local/bin/talosctl

curl --fail --location --silent --show-error \
  "https://dl.k8s.io/release/$TARGET_KUBERNETES/bin/linux/amd64/kubectl" \
  --output "$RUNNER_TEMP/kubectl"
curl --fail --location --silent --show-error \
  "https://dl.k8s.io/release/$TARGET_KUBERNETES/bin/linux/amd64/kubectl.sha256" \
  --output "$RUNNER_TEMP/kubectl.sha256"
printf '%s  %s\n' "$(< "$RUNNER_TEMP/kubectl.sha256")" "$RUNNER_TEMP/kubectl" | sha256sum --check
install -m 755 "$RUNNER_TEMP/kubectl" /usr/local/bin/kubectl
