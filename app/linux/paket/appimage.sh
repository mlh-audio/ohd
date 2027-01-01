#!/bin/bash
# Packt den fertigen Linux-Bau als AppImage: eine Datei, die ohne Installation läuft. Das System muss nur GTK 3 mitbringen.
# Vorher: flutter build linux --release. Aufruf: app/linux/paket/appimage.sh ZIEL.AppImage
set -euo pipefail
ziel=$(realpath "$1") ort=$(cd "$(dirname "$0")" && pwd)
wurzel=$(cd "$ort/../../.." && pwd) id=org.openspeakertools.open_horn_designer
arbeit=$(mktemp -d)
trap 'rm -rf "$arbeit"' EXIT

# Fest auf eine Version und Prüfsumme gelegt: Was hier steckt, läuft später bei allen.
hole() {
  curl -fsSL --retry 3 -o "$arbeit/$1" "$2"
  echo "$3  $arbeit/$1" | sha256sum --check --quiet
}
hole werkzeug https://github.com/AppImage/appimagetool/releases/download/1.9.1/appimagetool-x86_64.AppImage ed4ce84f0d9caff66f50bcca6ff6f35aae54ce8135408b3fa33abfc3cb384eb0
hole laufzeit https://github.com/AppImage/type2-runtime/releases/download/20251108/runtime-x86_64 2fca8b443c92510f1483a883f60061ad09b46b978b2631c807cd873a47ec260d
chmod +x "$arbeit/werkzeug"

a="$arbeit/AppDir"
mkdir -p "$a/usr/bin" "$a/usr/share/applications" "$a/usr/share/icons/hicolor/256x256/apps" "$a/usr/share/doc/open-horn-designer"
cp -r "$wurzel/app/build/linux/x64/release/bundle/." "$a/usr/bin/"
cp "$ort/$id.desktop" "$a/usr/share/applications/"
cp "$wurzel/app/macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_256.png" "$a/usr/share/icons/hicolor/256x256/apps/$id.png"
cp "$wurzel/LICENSE" "$wurzel/docs/THIRD-PARTY.md" "$a/usr/share/doc/open-horn-designer/"
ln -s "usr/share/applications/$id.desktop" "$a/$id.desktop"
ln -s "usr/share/icons/hicolor/256x256/apps/$id.png" "$a/$id.png"
ln -s "$id.png" "$a/.DirIcon"
ln -s usr/bin/open_horn_designer "$a/AppRun"

# Ohne FUSE auspacken und starten, damit es auch auf Baurechnern geht
mkdir -p "$(dirname "$ziel")"
ARCH=x86_64 APPIMAGE_EXTRACT_AND_RUN=1 "$arbeit/werkzeug" --no-appstream --runtime-file "$arbeit/laufzeit" "$a" "$ziel"
