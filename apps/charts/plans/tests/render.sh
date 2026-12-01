#!/usr/bin/env bash
# The client must stay public with the authorization code grant (the app signs in with PKCE), the
# image stays pinned by digest, and the route has no timeout, which would cut the sync WebSockets.
set -euo pipefail
chart="$(cd "$(dirname "$0")/.." && pwd)"
root="$(cd "$chart/../../.." && pwd)"
globals="$(mktemp)"
trap 'rm -f "$globals"' EXIT
yq '{"globals": .globals}' "$root/apps/root/values.yaml" >"$globals"
rendered="$(helm template plans "$chart" --namespace prod --values "$globals")"
client="$(printf '%s\n' "$rendered" | yq 'select(.kind == "AuthentikClient")')"

[ "$(printf '%s\n' "$client" | yq '.spec.clientType')" = public ] || { echo "client is not public"; exit 1; }
printf '%s\n' "$client" | yq -e '.spec.grantTypes[] | select(. == "authorization_code")' >/dev/null ||
  { echo "client lacks the authorization code grant"; exit 1; }
printf '%s\n' "$client" | yq -e '.spec.redirectUris[] | select(. == "plans://auth/callback")' >/dev/null ||
  { echo "client lacks the native redirect"; exit 1; }
image="$(printf '%s\n' "$rendered" | yq 'select(.kind == "Deployment") | .spec.template.spec.containers[0].image')"
case "$image" in *@sha256:*) ;; *) echo "image is not pinned by digest: $image"; exit 1 ;; esac
[ "$(printf '%s\n' "$rendered" | yq 'select(.kind == "VirtualService") | .spec.http[0].timeout')" = null ] ||
  { echo "the route must not time out"; exit 1; }
echo "ok"
