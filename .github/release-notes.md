**NexiliumOS @VERSION@** is a customizable and fast Linux distribution based on Debian Sid, with a choice of five desktops and two kernels.

## Download

GitHub limits each file to 2 GB, so the ISO comes as a zip in two volumes:

1. Download `NexiliumOS-@VERSION@.zip` **and** `NexiliumOS-@VERSION@.z01` into the same folder.
2. Open the `.zip` with [7-Zip](https://www.7-zip.org) or WinRAR and extract it. The extractor built into Windows doesn't support multi-volume zips. On Linux: `7z x NexiliumOS-@VERSION@.zip`

SHA256 of `NexiliumOS-@VERSION@.iso`:
`@SHA256@`

To check it, use `certutil -hashfile NexiliumOS-@VERSION@.iso SHA256` on Windows or `sha256sum NexiliumOS-@VERSION@.iso` on Linux.

## What's included

- **Desktops:** KDE Plasma, MATE, Xfce4, Cinnamon, Budgie (labwc), or a minimal text-mode install.
- **Kernels:** stable, the latest from Debian Sid, or LTS (6.12).
- Non-free firmware for Wi-Fi, graphics, audio and Bluetooth.
- Offline installation (KDE or minimal) or online (every desktop and kernel).

Installer requirements: 1 GB of RAM and 15 GB of disk, with Secure Boot disabled. Live session user: `liveuser`, password `live`.

## Testing and limitations

This ISO was built automatically by GitHub Actions with that day's Debian Sid packages. The tests below were run on earlier ISOs built with the same scripts.

**Tested in virtual machines:** the ISO boots on BIOS and UEFI, and all six system types were installed and booted.

**Not tested yet:**
- Real hardware.
- The installer's partitioning, user, language and keyboard steps.
- Installing on UEFI or on an encrypted disk.

Back up your data and, if possible, try it in a virtual machine first. Report problems in the [Issues](https://github.com/zanfss0/NexiliumOS/issues).

License: GPL-3.0.
