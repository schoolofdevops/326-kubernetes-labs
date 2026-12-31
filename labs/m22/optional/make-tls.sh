#!/usr/bin/env bash
# Makes a throwaway self-signed certificate and its private key for the optional section on TLS Secrets, under labs/m22/.work/tls/
# (kept out of Git by labs/m22/.gitignore). Nothing here prints the key or the certificate. Needs openssl.
# Usage: make-tls.sh
# Exit codes: 0 files written, 2 openssl is missing or failed.
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
. "$here/../../tools/lib.sh"
need_tool openssl "install openssl, or skip this optional section"
out="$here/../.work/tls"
mkdir -p "$out"
openssl req -x509 -newkey rsa:2048 -nodes -keyout "$out/tls.key" -out "$out/tls.crt" -days 30 -subj "/CN=vote.lab.local" >/dev/null 2>&1 \
  || die 2 "openssl could not make the certificate"
chmod 600 "$out/tls.key"
echo "wrote a self-signed certificate for vote.lab.local and its key to labs/m22/.work/tls/ (valid for 30 days, ignored by Git)"
