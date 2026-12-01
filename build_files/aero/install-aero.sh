#!/bin/bash
# Stage 2: put the compiled AeroThemePlasma (from build-aero.sh) into the OS image.
# /aero is the /out folder of the build stage, mounted by the Containerfile.

set -euxo pipefail

AERO=/aero
INFO="$AERO/usr/share/test/aero"

### 1. Runtime packages, at the exact versions the theme was compiled against.
# This must happen BEFORE copying our files, because our modified libplasma
# replaces files owned by Fedora's libplasma package.
mapfile -t PKGS < "$INFO/runtime-packages.txt"
dnf5 install -y "${PKGS[@]}"
# Extra runtime pieces used only from QML (ldd can't see these)
dnf5 install -y --skip-unavailable \
    qt6-qtmultimedia qt6-qt5compat qt6-qtvirtualkeyboard qt6-qtwayland \
    kf6-qqc2-desktop-style kf6-kirigami-addons plasma5support kvantum

### 2. Copy the compiled theme into the image.
cp -a "$AERO/." /

ldconfig
update-mime-database /usr/share/mime
gtk-update-icon-cache -f "/usr/share/icons/Windows 7 Aero" 2>/dev/null || true

### 3. Make the desktop session start the Windows 7 desktop.
# Bazzite's "Switch to Desktop" always starts the session named plasma.desktop,
# so that session is pointed at AeroThemePlasma. The normal KDE desktop stays
# available as "KDE Plasma (standard)" on the login screen, as a fallback.
S=/usr/share/wayland-sessions
test -f "$S/plasma.desktop"
test -f "$S/aerothemeplasma.desktop"
sed -e 's/^Name=.*/Name=KDE Plasma (standard)/' -e '/^Name\[/d' -e '/^Comment\[/d' \
    "$S/plasma.desktop" > "$S/plasma-standard.desktop"
sed -e 's/^Name=.*/Name=Test Desktop (Windows 7 style)/' \
    "$S/aerothemeplasma.desktop" > "$S/plasma.desktop"
rm "$S/aerothemeplasma.desktop"

### 4. Check that every compiled file can find the libraries it needs.
# Some plugins link to other plugins we ship (e.g. the smodglow effect needs the SMOD
# window decoration, which KWin loads first). Those live in plugin folders that ldd
# doesn't search, so anything we ship ourselves counts as present.
set +x  # this loop is noisy; only print problems
shipped_libs=$(grep -E '\.so(\.[0-9]+)*$' "$INFO/files.txt" | xargs -r -d '\n' -n1 basename | sort -u)
missing=0
while IFS= read -r f; do
    [[ -f "$f" && ! -L "$f" ]] || continue
    out=$(ldd "$f" 2>/dev/null) || continue   # not an ELF file
    while read -r lib _; do
        if ! grep -qxF "$lib" <<< "$shipped_libs"; then
            echo "MISSING LIBRARY for $f: $lib"
            missing=1
        fi
    done < <(grep 'not found' <<< "$out")
done < "$INFO/files.txt"
set -x
if [[ $missing -ne 0 ]]; then
    echo "Some AeroThemePlasma files are missing libraries, see above" >&2
    exit 1
fi
