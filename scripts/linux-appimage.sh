#!/bin/sh
# Baut das AppImage von Manta im Container: optimierter Release-Bau, Icon,
# Desktop-Eintrag. Auf dem Rechner wird nichts installiert.
#
#   scripts/linux-appimage.sh    -> dist/Manta-<Version>-x86_64.AppImage
#                                   dist/Manta-<Version>-x86_64.AppImage.sha256
#
# Der Inhalt: usr/bin/manta, der Desktop-Eintrag (packaging/linux/manta.desktop)
# und das Icon in den üblichen Größen. Bibliotheken sind nicht eingepackt:
# Manta ist bis auf glibc statisch gebunden und lädt X11, xkbcommon und
# OpenGL zur Laufzeit vom System, wie jedes Desktop-Programm.
set -eu
cd "$(dirname "$0")/.."
mkdir -p dist
exec scripts/linux-docker.sh sh -euc '
    # Die Bildschirmfotos des Handbuchs als WebP einbetten (rund ein Drittel
    # kleiner); ohne cwebp im Image bricht der Bau ab, statt still PNG zu nehmen.
    MANTA_REQUIRE_CWEBP=1 cargo build --release -p manta
    VERSION=$(cargo metadata --no-deps --format-version 1 |
        python3 -c "import json,sys; print(next(p[\"version\"] for p in json.load(sys.stdin)[\"packages\"] if p[\"name\"] == \"manta\"))")
    APPDIR=target/appimage/Manta.AppDir
    rm -rf target/appimage
    mkdir -p "$APPDIR/usr/bin" "$APPDIR/usr/share/applications" "$APPDIR/usr/share/licenses/manta"
    install -m 755 target/release/manta "$APPDIR/usr/bin/manta"
    install -m 755 packaging/linux/AppRun "$APPDIR/AppRun"
    install -m 644 packaging/linux/manta.desktop "$APPDIR/usr/share/applications/manta.desktop"
    install -m 644 LICENSE "$APPDIR/usr/share/licenses/manta/LICENSE"
    desktop-file-validate "$APPDIR/usr/share/applications/manta.desktop"
    ln -s usr/share/applications/manta.desktop "$APPDIR/manta.desktop"
    for size in 16 32 48 64 128 256 512; do
        dir="$APPDIR/usr/share/icons/hicolor/${size}x${size}/apps"
        mkdir -p "$dir"
        convert crates/app/assets/app-icon.png -resize "${size}x${size}" "$dir/manta.png"
    done
    ln -s usr/share/icons/hicolor/256x256/apps/manta.png "$APPDIR/manta.png"
    ln -s manta.png "$APPDIR/.DirIcon"
    OUT="dist/Manta-$VERSION-x86_64.AppImage"
    # Feste Zeitstempel und Besitzer: Derselbe Bau ergibt dasselbe Abbild.
    mksquashfs "$APPDIR" target/appimage/manta.squashfs -root-owned -noappend \
        -comp zstd -Xcompression-level 19 -b 1M -mkfs-time 0 -all-time 0 -quiet -no-progress
    cat /usr/local/share/appimage-runtime-x86_64 target/appimage/manta.squashfs > "$OUT"
    chmod 755 "$OUT"
    (cd dist && sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256")
    echo "Startprogramm (type2-runtime): $(sha256sum /usr/local/share/appimage-runtime-x86_64 | cut -d" " -f1)"
    ls -l "$OUT"
    cat "$OUT.sha256"
'
