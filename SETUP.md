# Setup

## Why the image is private

The Windows 7 desktop (AeroThemePlasma) includes Microsoft's Windows 7 icons, sounds and window artwork.
Those are fine on your own PC but must not be shared publicly, so:

- The **image** (the `test` package on GitHub) is **private**. Only you can download it.
- The **repository** (this code) is **public**: it contains only build scripts, no Windows files.
  Public repositories get unlimited free build minutes.
- The **installer ISO** is built on your own PC (in WSL), never on GitHub, because anyone can
  download the build results of a public repository. The GitHub installer workflow refuses to run.

## 1. The project on GitHub (done)

- Repository: `github.com/dcallii/test` (public)
- Each push to `main` starts **Build container image** (about 30–45 minutes with the Windows 7 desktop).

## 2. Make the image private

On GitHub: your profile → **Packages** → **test** → **Package settings** → **Change visibility** → **Private**.
Do this *before* the first build that includes the Windows 7 desktop is published.

## 3. Build the installer ISO (on this PC, in WSL)

One-time setup, in the Ubuntu (WSL) terminal:

```
sudo apt update
sudo apt install -y podman just jq
```

Then build. This compiles the whole OS on your PC and turns it into an installer
(roughly 20–40 minutes the first time):

```
cd /mnt/e/OS/test
just rebuild-iso
```

The installer appears in `E:\OS\test\output\` (the `output` folder is never uploaded to GitHub).

## 4. Try it in a VM first

Windows 11 Pro includes Hyper-V:

1. Enable Hyper-V in *Turn Windows features on or off*, then reboot.
2. In Hyper-V Manager, create a **Generation 2** VM with 8 GB of RAM and a 64 GB disk, and boot it from the ISO.
3. In the VM's settings, set Security → Secure Boot template to **Microsoft UEFI Certificate Authority**.

In a VM, Game Mode will be slow or may not start, because there is no real GPU. That's expected.
The VM is for checking that the system installs, boots and the desktop works.

## 5. After installing: connect to updates (one time)

Because the image is private, the installed PC needs a GitHub login to download updates.

1. On GitHub: **Settings → Developer settings → Personal access tokens → Tokens (classic) →
   Generate new token (classic)**. Name it `test-updates`, tick **only** `read:packages`, and set
   no expiration (or remember to renew it). Copy the token.
2. On the installed PC, open a terminal (Konsole) and run:

   ```
   test-connect-updates
   ```

   Enter your computer password when asked, then paste the token.

If you installed from an older ISO that doesn't have `test-connect-updates` yet, download it from
this repository and run it:

```
curl -fsSLo /tmp/test-connect-updates https://raw.githubusercontent.com/dcallii/test/main/system_files/usr/bin/test-connect-updates
sudo bash /tmp/test-connect-updates
```

## Using the desktop

- **Game Mode → Steam menu → Power → Switch to Desktop** opens the Windows 7-style desktop.
- The first time, a setup wizard runs and applies the Windows 7 look.
- If the Windows 7 desktop ever breaks, sign out and choose **KDE Plasma (standard)** on the login screen.
- To get back to Game Mode, use the **Return to Gaming Mode** shortcut on the desktop.

## Optional: image signing

Builds skip signing until you add a key. Signing proves that updates really came from your repository.
We'll set it up before you install on real hardware.
