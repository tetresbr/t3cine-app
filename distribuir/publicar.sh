#!/usr/bin/env bash
# Publica o APK da t3cine no mini-PC: https://t3cine.duckdns.org/app/ (t3cine.apk, versao.json, página).
# Uso: distribuir/publicar.sh [código do Downloader]
set -euo pipefail
cd "$(dirname "$0")/.."
APK=build/app/outputs/flutter-apk/app-mobile-release.apk
VERSAO=$(sed -nE 's/^version: ([0-9.]+)\+.*/\1/p' pubspec.yaml)
CODIGO=${1:-$(cat distribuir/codigo-downloader 2>/dev/null || echo "em breve")}
DEST=ttmatheus@192.168.1.117
SSH=(-o BatchMode=yes -o GSSAPIAuthentication=no)
[ -f "$APK" ] || { echo "falta $APK (flutter build apk --release --flavor mobile -t lib/main_casca.dart --target-platform android-arm,android-arm64 --dart-define=DISTRIBUTION_CHANNEL=apk)"; exit 1; }
APKSIGNER=$(ls -d "$ANDROID_HOME"/build-tools/*/ | sort -V | tail -1)apksigner
"$APKSIGNER" verify --print-certs "$APK" | grep -q "CN=t3cine" || { echo "APK não está assinado com a chave t3cine"; exit 1; }
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
cp "$APK" "$tmp/t3cine.apk"
printf '{"versao": "%s", "apk": "https://t3cine.duckdns.org/app/t3cine.apk"}\n' "$VERSAO" > "$tmp/versao.json"
sed "s/__VERSAO__/$VERSAO/; s/__CODIGO__/$CODIGO/" distribuir/index.html > "$tmp/index.html"
ssh "${SSH[@]}" "$DEST" 'mkdir -p ~/t3cine-app/publico'
# o APK primeiro, o versao.json no fim: a app nunca vê uma versão nova sem o ficheiro lá
scp -q "${SSH[@]}" "$tmp/t3cine.apk" "$DEST:t3cine-app/publico/t3cine.apk.novo"
ssh "${SSH[@]}" "$DEST" 'mv ~/t3cine-app/publico/t3cine.apk.novo ~/t3cine-app/publico/t3cine.apk'
scp -q "${SSH[@]}" "$tmp/index.html" "$tmp/versao.json" "$DEST:t3cine-app/publico/"
echo "publicado t3cine $VERSAO (código Downloader: $CODIGO)"
