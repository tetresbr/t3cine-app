#!/usr/bin/env bash
# Publica a t3cine web no mini-PC: https://t3cine.duckdns.org/web/
# Uso: distribuir/publicar-web.sh [--so-compilar]
set -euo pipefail
cd "$(dirname "$0")/.."
flutter build web --release --no-web-resources-cdn --base-href /web/
bash scripts/fetch-web-fonts.sh build/web
[ "${1:-}" = "--so-compilar" ] && exit 0
DEST=ttmatheus@192.168.1.117
rsync -a --delete -e "ssh -o BatchMode=yes -o GSSAPIAuthentication=no" build/web/ "$DEST:t3cine-app/publico/web/"
echo "publicada a t3cine web"
