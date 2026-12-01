# Test

A personal Linux distro for an all-AMD gaming desktop (Ryzen 7 7800X3D + Radeon RX 7900 XT).

| Want | Where it comes from |
|---|---|
| Console-style Steam game library (Game Mode) | SteamOS-style Gamescope session, via the Bazzite-Deck base |
| Updates that can be rolled back; a system that is hard to break | Fedora Atomic / bootc (same idea as SteamOS) |
| Windows 7-style desktop: taskbar, Start menu, Aero glass | KDE Plasma + AeroThemePlasma, compiled into the image |
| Pop!_OS-style simplicity, optional tiling, power profiles | KDE add-ons (phase 3) |

## How it works

The whole OS is described by two files:

- [Containerfile](Containerfile): which base the distro is built on
- [build_files/build.sh](build_files/build.sh): what we add, remove or patch on top of it

Files in `system_files/` are copied into the OS as is. For example, `system_files/etc/foo` becomes `/etc/foo`.

When you push to GitHub, GitHub Actions builds a new OS image. Installed machines pick up the new image as an update. If an update breaks something, choose the previous version in the boot menu.

See [SETUP.md](SETUP.md) for first-time setup.

## Roadmap

1. **Phase 1:** Build pipeline working, ISO installs in a VM
2. **Phase 2:** Windows 7 / Aero desktop (AeroThemePlasma) *(current)*
3. **Phase 3:** Pop!_OS-style tiling and power profiles; our own branding
4. **Phase 4:** Install on real hardware (dual-boot first), then switch over from Windows
