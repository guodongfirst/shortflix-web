#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

rm -rf release-payload
install -d release-payload/scripts
for file in index.html about.html product.html contact.html agreement.html privacy.html 404.html; do
  test -s "$file"
  cp "$file" release-payload/
done
cp -R assets release-payload/assets
cp -R taozi release-payload/taozi
cp -R .well-known release-payload/.well-known
install -m 755 deploy/release.sh release-payload/scripts/release.sh
(cd release-payload && find . -type f ! -name SHA256SUMS -print0 | sort -z | xargs -0 sha256sum > SHA256SUMS)
