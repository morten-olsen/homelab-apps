#!/usr/bin/env bash
set -euo pipefail
chart="$(cd "$(dirname "$0")/.." && pwd)"
root="$(cd "$chart/../../.." && pwd)"
globals="$(mktemp)"
trap 'rm -f "$globals"' EXIT
yq '{"globals": .globals}' "$root/apps/root/values.yaml" >"$globals"
rendered="$(helm template lifeos "$chart" --namespace prod --values "$globals")"
image="$(printf '%s\n' "$rendered" | yq 'select(.kind == "Deployment") | .spec.template.spec.containers[0].image')"
case "$image" in *@sha256:*) ;; *) echo "image is not pinned by digest: $image"; exit 1 ;; esac
for index in 0 1; do
  [ "$(printf '%s\n' "$rendered" | yq "select(.kind == \"VirtualService\") | .spec.http[$index].timeout")" = null ] ||
    { echo "the routes must not time out: MCP and event streams are long-lived"; exit 1; }
done
config="$(printf '%s\n' "$rendered" | yq 'select(.kind == "ConfigMap") | .data["lifeos.toml"]')"
printf '%s\n' "$config" | grep -q '^secret_key_env = "LIFEOS_SECRET_KEY"$' || { echo "the hub needs its secret key"; exit 1; }
printf '%s\n' "$config" | grep -q 'token = ' && { echo "tokens must come from secrets, not the config"; exit 1; }
echo "ok"
