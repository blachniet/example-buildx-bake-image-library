#!/usr/bin/env bash
# Generates a self-signed root CA for demo purposes. The private key stays in
# ca/; only the public certificate is written to certs/, which is the build
# context images use, so the key never enters a build.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
key="$root/ca/root-ca.key"
crt="$root/certs/root-ca.crt"

if [[ -f "$key" || -f "$crt" ]]; then
  echo "Root CA already exists; delete $key and $crt to regenerate." >&2
  exit 1
fi

openssl req -x509 -new -nodes \
  -newkey ec -pkeyopt ec_paramgen_curve:P-256 \
  -keyout "$key" -out "$crt" \
  -days 3650 -sha256 \
  -subj "/CN=Bake Demo Root CA" \
  -addext "basicConstraints=critical,CA:TRUE" \
  -addext "keyUsage=critical,keyCertSign,cRLSign"

chmod 600 "$key"
openssl x509 -in "$crt" -noout -subject -fingerprint -sha256
