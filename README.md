# NexiliumOS

**A customizable Linux distribution that is also fast.**

NexiliumOS is based on Debian Sid. You choose the desktop and the kernel while
installing, and only that desktop stays on the disk. The goal is a system that is
easy to use from the first boot, that you can shape to your taste, and that still
runs well on older or slower computers.

## Highlights

- **Customizable:** five desktops, two kernels, or a minimal base to build your own system on.
- **Fast:** lightweight desktops for modest hardware, and no leftovers from the desktops you didn't pick.
- **Easy to use:** try it live before installing, then follow a graphical installer.
- **Up to date:** packages come straight from Debian Sid.
- **Works with your hardware:** non-free firmware for Wi-Fi, graphics, audio and Bluetooth is included.
- **Installs offline or online:** KDE Plasma and the minimal install need no internet.

> [!WARNING]
> NexiliumOS is at an early stage and has only been tested in virtual machines.
> Debian Sid is also a rolling development branch, so an update may occasionally
> break something. Back up your data before installing.

## Download

Get the latest version from the [Releases](https://github.com/zanfss0/NexiliumOS/releases) page.

GitHub limits each file to 2 GB, so the ISO comes as a zip in two volumes:

1. Download the `.zip` and `.z01` files into the same folder.
2. Open the `.zip` with [7-Zip](https://www.7-zip.org) or WinRAR and extract it.
   The extractor built into Windows doesn't support multi-volume zips. On Linux,
   run `7z x` followed by the name of the `.zip` file.
3. Compare the ISO's SHA256 with the one in `SHA256SUMS`.
4. Write the ISO to a USB drive, or open it in a virtual machine.

## Requirements

| | Minimum |
|---|---|
| Processor | 64-bit (x86_64) |
| Memory | 1 GB to run the installer; more is recommended for the live KDE Plasma session |
| Disk | 15 GB |
| Firmware | BIOS or UEFI, with Secure Boot disabled (the image's GRUB isn't signed) |

## Installing

Boot the ISO, open **Install NexiliumOS** on the desktop and choose a mode:

- **Offline:** KDE Plasma or the minimal install, without downloading anything.
- **Online:** any desktop and kernel below. Requires an internet connection.

The live session user is `liveuser`, with the password `live`. That account is not
copied to the installed system.

### Desktops

| Desktop | Best for |
|---|---|
| KDE Plasma (default) | A modern, full-featured and highly configurable desktop |
| MATE | Older or slower computers, with a classic layout |
| Xfce4 | Older or slower computers, light and configurable |
| Cinnamon | People coming from Windows or Linux Mint |
| Budgie (labwc) | A simple look, on Wayland |
| Minimal install | Advanced users: just the base system in text mode, no desktop or graphical login |

### Kernels

| Kernel | Where it comes from |
|---|---|
| Stable (default) | The latest one in Debian Sid, with the best support for new hardware |
| LTS | The 6.12 series from Debian 13, with security fixes and fewer changes |

The included firmware works with both kernels.

## Customizing the system

- **fastfetch** shows the NexiliumOS logo by default. To change it, create
  `~/.config/fastfetch/config.jsonc`.
- **The wallpaper** is only applied on first login, so it never overrides your choice.
- **Your own edition:** change the files below and build a new ISO.

| Path | Contents |
|---|---|
| `config/packages.list` | Packages included in the image |
| `config/rootfs/` | Files copied to the root of the system |
| `config/calamares/` | Installer configuration |
| `config/os-release` | System name and version |
| `config/grub-live.cfg` | ISO boot menu |
| `scripts/build.sh` | Builds the ISO |
| `scripts/chroot-setup.sh` | Configures the system inside the chroot |
| `scripts/check.sh` | Checks scripts and configs without building the ISO |

## Building the ISO

On a Debian or Ubuntu host with about 20 GB free:

```bash
sudo apt-get install debootstrap debian-archive-keyring squashfs-tools \
    grub-pc-bin grub-efi-amd64-bin grub-common xorriso mtools
sudo bash scripts/build.sh
```

The result is `output/NexiliumOS.iso`, along with its `.sha256`. Pushes to `main`
that change more than documentation also build the ISO on GitHub Actions; the
download link is in the run's summary.

### Publishing a release

Update the version in `config/os-release` and in
`config/calamares/branding/nexiliumos/branding.desc`, then create a tag on `main`
(the name must start with `v`):

```bash
git tag v1.1
git push origin v1.1
```

GitHub Actions builds the ISO, zips it in volumes of up to 2 GB and publishes the
release with its SHA256. The text comes from `.github/release-notes.md`.

## Contributing

Bug reports and suggestions are welcome in the
[Issues](https://github.com/zanfss0/NexiliumOS/issues). Before opening a pull
request, run `bash scripts/check.sh` (requires `shellcheck` and `python3-yaml`).

## License

The scripts and configuration in this repository are distributed under the
[GPL-3.0](LICENSE). Packages included in the ISO keep their own licenses; non-free
firmware is proprietary and redistributed under each vendor's terms.
