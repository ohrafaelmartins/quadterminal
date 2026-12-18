#!/bin/zsh
# Compila e instala em /Applications/Quad Terminal.app
set -euo pipefail
cd "$(dirname "$0")"

APP="build/Quad Terminal.app"
DEST="/Applications/Quad Terminal.app"

rm -rf build
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

# --- ícone ---
mkdir -p build/icon
swift make-icon.swift build/icon >/dev/null
ICONSET="build/AppIcon.iconset"
mkdir -p "$ICONSET"
for s in 16 32 128 256 512; do
  sips -z $s $s build/icon/icon-1024.png --out "$ICONSET/icon_${s}x${s}.png" >/dev/null
  sips -z $((s * 2)) $((s * 2)) build/icon/icon-1024.png --out "$ICONSET/icon_${s}x${s}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET" -o "$APP/Contents/Resources/AppIcon.icns"

# --- binário + Info.plist ---
swiftc -O -target arm64-apple-macos13.0 -o "$APP/Contents/MacOS/QuadTerminal" main.swift
cp Info.plist "$APP/Contents/Info.plist"

# --- assinatura ---
# Identidade estável (certificado autoassinado) para a permissão de Acessibilidade
# sobreviver a recompilações. Sem ela, cai para assinatura ad-hoc.
SIGN_ID="QuadTerminal Signing"
if security find-identity -v -p codesigning 2>/dev/null | grep -q "\"$SIGN_ID\""; then
  codesign --force --deep --sign "$SIGN_ID" --keychain "$HOME/Library/Keychains/login.keychain-db" "$APP"
else
  echo "aviso: identidade '$SIGN_ID' não encontrada; usando assinatura ad-hoc"
  codesign --force --sign - "$APP"
fi

# --- instalação ---
rm -rf "$DEST"
cp -R "$APP" "$DEST"
touch "$DEST"

echo "instalado em: $DEST"
