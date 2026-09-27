#!/usr/bin/env bash
set -euo pipefail

read -ra nodes <<< "$NODES"

node_schematic() {
  talosctl get extensions --nodes "$1" --output json \
    | jq -rs '[.[] | select(.spec.metadata.name == "schematic")][0].spec.metadata.version'
}

target_schematic="$(curl --fail --location --silent --show-error \
  --request POST --data-binary @"$SCHEMATIC_FILE" \
  https://factory.talos.dev/schematics | jq -r '.id')"
test -n "$target_schematic" && test "$target_schematic" != null

installer_image() {
  local node="$1" platform
  platform="$(talosctl get platformmetadata --nodes "$node" --output jsonpath='{.spec.platform}')"
  test -n "$platform"
  printf 'factory.talos.dev/%s-installer/%s:%s' "$platform" "$target_schematic" "$TARGET_TALOS"
}

current_talos_version() {
  local output version
  output="$(talosctl version --short --nodes "$1")"
  version="$(grep -Eo 'v[0-9]+\.[0-9]+\.[0-9]+(-rc\.[0-9]+)?' <<< "$output" | tail -n 1)"
  test -n "$version"
  printf '%s' "$version"
}

check_upgrade_path() {
  local component="$1" current="${2#v}" target="${3#v}"
  local current_core="${current%%-*}" target_core="${target%%-*}"
  local current_major current_minor current_patch target_major target_minor target_patch
  local current_prerelease="${current#"$current_core"}" target_prerelease="${target#"$target_core"}"
  IFS=. read -r current_major current_minor current_patch <<< "$current_core"
  IFS=. read -r target_major target_minor target_patch <<< "$target_core"

  if (( target_major != current_major || target_minor < current_minor || target_minor > current_minor + 1 )); then
    echo "Unsupported $component upgrade path: v$current to v$target" >&2
    return 1
  fi
  if (( target_minor == current_minor && target_patch < current_patch )); then
    echo "$component downgrades are not allowed: v$current to v$target" >&2
    return 1
  fi
  if (( target_minor == current_minor && target_patch == current_patch )); then
    if [[ -z "$current_prerelease" && -n "$target_prerelease" ]] ||
      { [[ "$current_prerelease" == -rc.* && "$target_prerelease" == -rc.* ]] &&
        (( ${target_prerelease#-rc.} < ${current_prerelease#-rc.} )); }; then
      echo "$component downgrades are not allowed: v$current to v$target" >&2
      return 1
    fi
  fi
}

check_health() {
  local attempt node healthy
  for attempt in {1..60}; do
    healthy=true
    for node in "${nodes[@]}"; do
      if ! talosctl get machinestatus --nodes "$node" --output json \
        | jq -e '.spec.stage == "running" and .spec.status.ready == true' > /dev/null; then
        healthy=false
      fi
    done

    if ! talosctl etcd status --nodes "$CONTROL_PLANE" > /dev/null; then
      healthy=false
    fi
    if ! kubectl get --raw=/readyz > /dev/null; then
      healthy=false
    fi
    if ! kubectl wait --for=condition=Ready nodes --all --timeout=10s > /dev/null; then
      healthy=false
    fi

    if [[ "$healthy" == true ]]; then
      return
    fi
    sleep 10
  done

  echo "Cluster did not become healthy within 10 minutes" >&2
  return 1
}

check_health

for node in "${nodes[@]}"; do
  current_talos="$(current_talos_version "$node")"
  check_upgrade_path Talos "$current_talos" "$TARGET_TALOS"
  if [[ "$current_talos" != "$TARGET_TALOS" || "$(node_schematic "$node")" != "$target_schematic" ]]; then
    talosctl upgrade \
      --nodes "$node" \
      --image "$(installer_image "$node")" \
      --drain=false \
      --wait \
      --timeout 30m
    test "$(current_talos_version "$node")" = "$TARGET_TALOS"
    test "$(node_schematic "$node")" = "$target_schematic"
    check_health
  fi
done

current_kubernetes="$(kubectl version -o json | jq -r '.serverVersion.gitVersion')"
check_upgrade_path Kubernetes "$current_kubernetes" "$TARGET_KUBERNETES"
if [[ "$current_kubernetes" != "$TARGET_KUBERNETES" ]]; then
  talosctl upgrade-k8s \
    --nodes "$CONTROL_PLANE" \
    --to "${TARGET_KUBERNETES#v}" \
    --dry-run
  talosctl upgrade-k8s \
    --nodes "$CONTROL_PLANE" \
    --to "${TARGET_KUBERNETES#v}"
  check_health
  test "$(kubectl version -o json | jq -r '.serverVersion.gitVersion')" = "$TARGET_KUBERNETES"
fi

check_health
