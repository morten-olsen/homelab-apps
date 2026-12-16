#!/usr/bin/env bash
# Asserts the contract Annexia needs from this chart: private-only exposure, its database on the
# shared cluster wired in as ANNEXIA_DATABASE_URL, trusted signing keys, file storage in RustFS
# with a stable link-signing key, sign-in through a public Authentik client open to shared/admin
# (browser redirect for the web UI, device code for the CLI),
# and an image pinned by digest on the line annexia's release automation rewrites.
set -euo pipefail
chart="$(cd "$(dirname "$0")/.." && pwd)"
root="$(cd "$chart/../../.." && pwd)"
tmp="$(mktemp -d)"
trap 'rm -rf "$tmp"' EXIT
yq '{"globals": .globals}' "$root/apps/root/values.yaml" > "$tmp/globals.yaml"
helm template annexia "$chart" --namespace prod --values "$tmp/globals.yaml" > "$tmp/rendered.yaml"
yq -o=json -I=0 'select(.kind != null)' "$tmp/rendered.yaml" > "$tmp/all.json"
grep -Eq '^  tag: [0-9a-f.]+@sha256:[0-9a-f]{64}$' "$chart/values.yaml" \
  || { echo "image.tag must be <tag>@sha256:<digest> on its own line"; exit 1; }
python3 - "$tmp/all.json" <<'PY'
import json
import sys

docs = [json.loads(line) for line in open(sys.argv[1]) if line.strip()]
def one(kind, name):
    found = [d for d in docs if d["kind"] == kind and d["metadata"]["name"] == name]
    assert len(found) == 1, f"expected one {kind}/{name}, found {len(found)}"
    return found[0]

db = one("PostgresDatabase", "annexia")
assert db["spec"]["clusterRef"] == {"name": "postgres", "namespace": "shared"}, db["spec"]

container = one("Deployment", "annexia")["spec"]["template"]["spec"]["containers"][0]
env = {e["name"]: e for e in container["env"]}
assert env["ANNEXIA_UNIFIED_PUSH_ORIGINS"]["value"] == "*,https://ntfy.olsen.cloud"
assert env["ANNEXIA_PORT"]["value"] == str(container["ports"][0]["containerPort"]), "listen port must override the ANNEXIA_PORT service link"
assert env["ANNEXIA_DATABASE_URL"]["valueFrom"]["secretKeyRef"] == {"name": "annexia-connection", "key": "url"}
keys = json.loads(env["ANNEXIA_AUTH_KEYS"]["value"])["keys"]
assert keys and all(k.get("kid") and "d" not in k for k in keys), "public keys only, each with a kid"

assert env["ANNEXIA_FILES_URL"]["value"].startswith("s3://"), "files must go to object storage, not the pod"
assert env["ANNEXIA_S3_ENDPOINT"]["value"] == "http://rustfs.prod.svc.cluster.local:9000"
for name, key in [("ANNEXIA_S3_ACCESS_KEY_ID", "access-key"), ("ANNEXIA_S3_SECRET_ACCESS_KEY", "secret-key")]:
    assert env[name]["valueFrom"]["secretKeyRef"] == {"name": "rustfs-secrets", "key": key}, env[name]
assert env["ANNEXIA_FILES_SIGNING_KEY"]["valueFrom"]["secretKeyRef"] == {"name": "annexia-files", "key": "signing-key"}
one("ExternalSecret", "annexia-files")

for name, key in [("ANNEXIA_OIDC_ISSUER", "issuer"), ("ANNEXIA_OIDC_CLIENT_ID", "clientId")]:
    assert env[name]["valueFrom"]["secretKeyRef"] == {"name": "annexia-oidc-credentials", "key": key}, env[name]
client = one("AuthentikClient", "annexia")["spec"]
assert client["clientType"] == "public", "the browser and CLI use PKCE; a public client has no secret to leak"
assert client["secretName"] == "annexia-oidc-credentials"
assert {"name": "admin", "namespace": "shared"} in client["allowedGroups"], client["allowedGroups"]
assert {"name": "annexia", "namespace": "prod"} in client["allowedGroups"], client["allowedGroups"]
assert "urn:ietf:params:oauth:grant-type:device_code" in client["grantTypes"], "annexia login uses the device code flow"
assert {"authorization_code", "refresh_token"} <= set(client["grantTypes"]), client["grantTypes"]
assert any(u.startswith("https://annexia.") and u.endswith("/auth/callback") for u in client["redirectUris"]), client["redirectUris"]
assert client["signingKeyName"], "access tokens must be signed with a keypair Annexia can verify"
one("AuthentikGroup", "annexia")

services = [d for d in docs if d["kind"] == "VirtualService"]
assert [d["metadata"]["name"] for d in services] == ["annexia-private"], "private gateway only"
assert "shared/public" not in services[0]["spec"]["gateways"], services[0]["spec"]["gateways"]
PY
echo "annexia chart: ok"
