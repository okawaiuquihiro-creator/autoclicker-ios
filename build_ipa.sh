#!/usr/bin/env bash
# Gera um .ipa NÃO ASSINADO (para AltStore / SideStore assinarem com seu Apple ID).
# Requer macOS + Xcode. Uso: ./build_ipa.sh
set -euo pipefail
cd "$(dirname "$0")"

if [[ "$(uname)" != "Darwin" ]]; then
  echo "Erro: compilar IPA exige macOS com Xcode (ou use o GitHub Actions incluso)." >&2
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "Instalando XcodeGen via Homebrew..."
  brew install xcodegen
fi

ICON_DIR="AutoClicker/Assets.xcassets/AppIcon.appiconset"
if [[ ! -f "$ICON_DIR/AppIcon-1024.png" && -f "$ICON_DIR/AppIcon-1024.png.b64" ]]; then
  base64 -D -i "$ICON_DIR/AppIcon-1024.png.b64" -o "$ICON_DIR/AppIcon-1024.png"
fi

xcodegen generate

rm -rf build Payload AutoClicker.ipa
xcodebuild \
  -project AutoClicker.xcodeproj \
  -scheme AutoClicker \
  -configuration Release \
  -sdk iphoneos \
  -derivedDataPath build \
  CODE_SIGNING_ALLOWED=NO \
  CODE_SIGNING_REQUIRED=NO \
  build

APP_PATH="$(find build -name 'AutoClicker.app' -type d | head -n 1)"
if [[ -z "$APP_PATH" ]]; then
  echo "Erro: AutoClicker.app não encontrado após o build." >&2
  exit 1
fi

mkdir -p Payload
cp -R "$APP_PATH" Payload/
zip -qry AutoClicker.ipa Payload
rm -rf Payload

echo "Pronto: $(pwd)/AutoClicker.ipa"
echo "Instale com AltStore/SideStore (eles assinam com seu Apple ID gratuito; validade de 7 dias, renovável)."
