#!/bin/bash
# Build script for the "Test" distro.
# This runs inside the image while it is being built (see Containerfile).
# Everything here ends up baked into the OS that gets installed.

set -ouex pipefail

# Copy our own files (system_files/ in the repo) into the image.
# Put config files under system_files/etc/... or system_files/usr/... and they land at /etc/... or /usr/...
cp -avf "/ctx/system_files"/. /

### Phase 1: base packages
# The base (Bazzite-Deck) already ships Steam, Gamescope Game Mode, KDE Plasma,
# Mesa/AMD drivers, Proton tools and automatic updates. We only add extras here.

# Kvantum: theme engine used by the Windows 7 / Aero theme.
dnf5 install -y kvantum

### Phase 2: Windows 7 desktop (AeroThemePlasma)
# Compiled in a separate build stage (aero/build-aero.sh); this installs the result
# and makes "Switch to Desktop" open the Windows 7-style desktop.
/ctx/aero/install-aero.sh

### Phase 3 (not yet): Pop!_OS-style extras
# - Optional auto-tiling for KDE (Pop!_OS-style)
# - Simple power profiles (Pop!_OS-style)

#### Services
systemctl enable podman.socket
