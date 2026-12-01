#!/bin/bash
# Stage 1: compile AeroThemePlasma (Windows 7 desktop for KDE Plasma) from source.
#
# Each component is installed twice:
#   - into this build stage, so later components can build against it
#   - into /out, which is copied into the final OS image by install-aero.sh
#
# Upstream install guide: https://gitgud.io/wackyideas/aerothemeplasma/-/blob/Plasma/6.8/INSTALL.md

set -euxo pipefail

# Must match the KDE Plasma version in the base image (Fedora 45 ships Plasma 6.8).
BRANCH="Plasma/6.8"
SRC=/src
OUT=/out
INFO="$OUT/usr/share/test/aero"

mkdir -p "$SRC" "$INFO"

# Remember what the base image already has, before adding compilers and -devel packages.
rpm -qa --qf '%{NAME}\n' | sort -u > /tmp/base-packages.txt

### Build dependencies (list from the upstream Fedora instructions, plus git and ninja).
# --skip-unavailable: the upstream list is community-maintained and includes a few
# old names that no longer exist in Fedora 45.
dnf5 install -y --skip-unavailable \
    git ninja-build gcc gcc-c++ cmake make extra-cmake-modules unzip kvantum \
    plasma-workspace-devel libksysguard-devel qt6-qtmultimedia-devel qt6-qt5compat-devel \
    libplasma-devel qt6-qtbase-devel qt6-qtwayland-devel plasma-activities-devel \
    kf6-kpackage-devel kf6-kglobalaccel-devel qt6-qtsvg-devel wayland-devel \
    plasma-wayland-protocols kf6-ksvg-devel kf6-kcrash-devel kf6-kguiaddons-devel \
    kf6-kcmutils-devel kf6-kio-devel kdecoration-devel kf6-ki18n-devel \
    kf6-knotifications-devel kf6-kirigami-devel kf6-kiconthemes-devel gmp-ecm-devel \
    libepoxy-devel kwin-devel kf6-karchive kf6-karchive-devel plasma-wayland-protocols-devel \
    qt6-qtbase-private-devel kf6-knewstuff-devel kf6-knotifyconfig-devel kf6-attica-devel \
    kf6-krunner-devel kf6-kdbusaddons-devel kf6-sonnet-devel plasma5support-devel \
    plasma-activities-stats-devel polkit-qt6-1-devel libdrm-devel kf6-kitemmodels-devel \
    kf6-kstatusnotifieritem-devel kf6-frameworkintegration-devel layer-shell-qt-devel \
    kf6-qqc2-desktop-style kf6-kirigami-addons libnotificationmanager-devel \
    wayland-protocols-devel vulkan-headers qt6-qtvirtualkeyboard

# Show what we are compiling against (useful when reading build logs).
rpm -q kwin kwin-devel libplasma libplasma-devel plasma-workspace qt6-qtbase || true

### Clone, build and install one component.
#   build_component <name> <git url> <branch or ""> [extra cmake args...]
build_component() {
    local name="$1" url="$2" branch="$3"
    shift 3
    # Some components (e.g. aeroshell-sddm-kcm) have no Plasma/x.y branch; like upstream's
    # install.sh, fall back to their default branch in that case.
    if [[ -n "$branch" ]] && git ls-remote --exit-code --heads "$url" "$branch" > /dev/null; then
        git clone --depth 1 --branch "$branch" "$url" "$SRC/$name"
    else
        [[ -n "$branch" ]] && echo "WARNING: $name has no branch $branch, using its default branch"
        git clone --depth 1 "$url" "$SRC/$name"
    fi
    echo "$name $(git -C "$SRC/$name" rev-parse HEAD)" >> "$INFO/source-versions.txt"

    cmake -S "$SRC/$name" -B "$SRC/$name/build" -G Ninja \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX=/usr \
        "$@"
    cmake --build "$SRC/$name/build"
    cmake --install "$SRC/$name/build"
    DESTDIR="$OUT" cmake --install "$SRC/$name/build"
}

# Same components and order as upstream install.sh
build_component libplasma                 https://gitgud.io/aeroshell/libplasma.git                 "$BRANCH"
build_component uac-polkit-agent          https://gitgud.io/aeroshell/uac-polkit-agent.git          "$BRANCH" -DCMAKE_INSTALL_LIBEXECDIR=libexec/kf6
build_component smod                      https://gitgud.io/aeroshell/smod.git                      "$BRANCH"
build_component aeroshell-workspace       https://gitgud.io/aeroshell/aeroshell-workspace.git       "$BRANCH"
build_component aeroshell-kwin-components https://gitgud.io/aeroshell/aeroshell-kwin-components.git "$BRANCH" -DKWIN_BUILD_WAYLAND=ON
build_component aeroshell-sddm-kcm        https://gitgud.io/aeroshell/aeroshell-sddm-kcm.git        "$BRANCH"
build_component aerothemeplasma-icons     https://gitgud.io/aeroshell/atp/aerothemeplasma-icons.git ""
build_component aerothemeplasma-sounds    https://gitgud.io/aeroshell/atp/aerothemeplasma-sounds.git ""
build_component aerothemeplasma           https://gitgud.io/wackyideas/aerothemeplasma.git          "$BRANCH" -DCMAKE_INSTALL_LIBEXECDIR=libexec

### Work out which packages the final image needs at runtime.
# 1) Exact versions of the packages we compiled against, for every package the base image
#    already has. KWin plugins only load into the exact KWin build they were compiled for,
#    so if building pulled in a newer KWin/KDE/Qt, the final image gets that same version.
#    (Packages that only came in as build tools are not listed, so they stay out.)
rpm -qa --qf '%{NAME} %{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' \
    | grep -E '^(kwin|kdecoration|libplasma|plasma-|libksysguard|layer-shell-qt|polkit-qt6|kf6-|qt6-)' \
    | awk 'NR==FNR {base[$1]=1; next} ($1 in base) {print $2}' /tmp/base-packages.txt - \
    | sort -u > "$INFO/runtime-packages.txt"

# 2) Every shared library our compiled files link to, mapped to its package.
find "$OUT" -type f \( -name '*.so*' -o -perm -u+x \) -print0 \
    | xargs -0 -r ldd 2>/dev/null \
    | awk '/=> \// {print $3}' | sort -u \
    | xargs -r rpm -qf --qf '%{NAME}-%{VERSION}-%{RELEASE}.%{ARCH}\n' 2>/dev/null \
    | grep -v 'not owned' >> "$INFO/runtime-packages.txt" || true
sort -u -o "$INFO/runtime-packages.txt" "$INFO/runtime-packages.txt"

# List of every file we ship, used by install-aero.sh to check nothing is missing.
(cd "$OUT" && find . -type f -o -type l | sed 's|^\.||' | grep -v '^/usr/share/test/' | sort) > "$INFO/files.txt"

echo "AeroThemePlasma build complete: $(wc -l < "$INFO/files.txt") files"
