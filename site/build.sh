#!/usr/bin/env bash
# RISE site: put the GitHub Pages site together in _site (the workflow runs this; locally: site/build.sh, then
# python3 -m http.server -d _site). The screenshots and docs are taken from docs/, never copied into site/.
set -euo pipefail
cd "$(dirname "$0")/.."
out=${1:-_site}
case "$out" in ""|/|.|..|"$HOME") echo "refusing to build into '$out'" >&2; exit 1 ;; esac
rm -rf -- "$out"
mkdir -p "$out/assets" "$out/screenshots" "$out/docs/id"
cp site/index.html site/docs.html "$out/"
cp -r site/assets/. "$out/assets/"
cp docs/assets/* "$out/assets/"
cp docs/screenshots/*.jpg "$out/screenshots/"
cp docs/*.md "$out/docs/"
cp docs/id/*.md "$out/docs/id/" 2>/dev/null || true
touch "$out/.nojekyll"
echo "site in $out"
