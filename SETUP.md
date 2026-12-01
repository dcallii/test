# First-time setup

## 1. Put the project on GitHub

1. Create a new **public** repository on GitHub named `test`. Leave it empty: no README, no license.
2. The GitHub username (`dcallii`) is already filled in, in [image-template.env](image-template.env) and [disk_config/iso.toml](disk_config/iso.toml).
3. Push this folder to the repository.
4. On GitHub, open the repository's **Actions** tab and enable workflows if GitHub asks.

Each push to `main` starts **Build container image**, which takes about 15–30 minutes.

## 2. Make the image public

The first build publishes a package called `test` under your GitHub profile, in the **Packages** tab.
Open it, then go to **Package settings → Change visibility → Public**.
Installed machines download their updates from here, so it has to be public.

## 3. Build the installer ISO

Go to **Actions → Build disk images → Run workflow** and choose `amd64`.
When it finishes, download the `anaconda-iso` artifact from the run's page.

## 4. Try it in a VM first

Windows 11 Pro includes Hyper-V:

1. Enable Hyper-V in *Turn Windows features on or off*, then reboot.
2. In Hyper-V Manager, create a **Generation 2** VM with 8 GB of RAM and a 64 GB disk, and boot it from the ISO.
3. In the VM's settings, set Security → Secure Boot template to **Microsoft UEFI Certificate Authority**.

In a VM, Game Mode will be slow or may not start, because there is no real GPU. That's expected.
The VM is for checking that the system installs, boots and the desktop works.

## Optional: image signing

Builds skip signing until you add a key. Signing proves that updates really came from your repository.
We'll set it up before you install on real hardware.
