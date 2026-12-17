#!/usr/bin/env bash
# Esporta la build web (installabile come app da "Aggiungi a schermata Home") e la comprime
# per un hosting statico: itch.io, GitHub Pages, Netlify.
set -euo pipefail
cd "$(dirname "$0")/.."
G="${GODOT:-godot}"
rm -rf build && mkdir -p build/web && touch build/.gdignore
"$G" --headless --path . --import >/dev/null 2>&1 || true
"$G" --headless --path . --export-release "Web" build/web/index.html
(cd build/web && zip -qr ../valfonda-web.zip .)
ls -la build/web build/valfonda-web.zip
