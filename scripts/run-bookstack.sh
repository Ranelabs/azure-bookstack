#!/bin/bash
set -euo pipefail

VAULT="kv-bookstack-naxta"

TOKEN=$(curl -sf -H Metadata:true "http://169.254.169.254/metadata/identity/oauth2/token?api-version=2018-02-01&resource=https%3A%2F%2Fvault.azure.net" | python3 -c "import sys,json;print(json.load(sys.stdin)['access_token'])")

get() {
  curl -sf -H "Authorization: Bearer $TOKEN" "https://${VAULT}.vault.azure.net/secrets/$1?api-version=7.4" | python3 -c "import sys,json;print(json.load(sys.stdin)['value'])"
}

DB_PW=$(get db-password)
OIDC_SECRET=$(get oidc-client-secret)

TMP=$(mktemp /dev/shm/bs.XXXXXX)
trap 'rm -f "$TMP"' EXIT
chmod 600 "$TMP"
printf 'DB_PASSWORD=%s\nOIDC_CLIENT_SECRET=%s\n' "$DB_PW" "$OIDC_SECRET" > "$TMP"

docker rm -f bookstack
docker run -d --name bookstack --restart unless-stopped \
  --env-file ~/bookstack.env \
  --env-file "$TMP" \
  -p 127.0.0.1:6875:80 \
  -v /opt/bookstack:/config \
  lscr.io/linuxserver/bookstack:latest
