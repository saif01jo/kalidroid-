<div align="center">

# KaliDroid

**Kali Linux in a real VM on your Android phone. No root.**

A full Kali Linux Rolling (ARM64) guest with its own kernel — not a chroot
or proot trick — so **Podman, Docker and LXC** behave exactly like they do
on a server, alongside the Kali toolset.

[![License](https://img.shields.io/badge/license-GPLv2-blue?style=flat-square)](LICENSE)
![Android 8+](https://img.shields.io/badge/Android-8%2B-3DDC84?style=flat-square&logo=android&logoColor=white)
![arm64](https://img.shields.io/badge/arch-arm64-orange?style=flat-square)

[**Download APK**](https://github.com/saif01jo/kalidroid-/releases/latest)

</div>

## What you get

- **Kali Linux Rolling** guest (systemd, apt) with `kali-linux-core`
  pre-installed; install the rest of the Kali toolset with `apt`
- **Podman, Docker and LXC** — pre-installed, ready the moment it boots
- **A real VM** — Kali on a custom kernel via QEMU, hardware-accelerated
  AVF on supported pKVM devices, or an experimental opt-in **UML**
  backend (no USB passthrough) selectable in Settings
- **In-app terminal** — full xterm-256color, color themes, fonts, live resize
- **X11 desktop** — run GUI Linux apps in a built-in viewer with touch,
  keyboard, mouse and audio
- **USB passthrough** (QEMU), **SSH** (port 9922), **port forwarding**
  and a **guest-to-Android bridge**
- **Container backup** to `Download/KaliDroid/backups`, a live VM/device
  status view and **Downloads-folder sharing** with the guest
- **English and 中文**, no root, any arm64 device on Android 8+

## Quick start

1. [Download the APK](https://github.com/saif01jo/kalidroid-/releases/latest) and install it.
2. Tap **Start VM**, wait for **Ready!**, open the terminal.
3. Default login: `root` / `kalidroid` — change it with `passwd`.

```sh
# Kali tools and containers, straight away
apt update && apt install nmap
podman run --rm alpine echo "hello from a container"

# SSH in from your laptop (enable SSH in the setup wizard or Settings)
ssh root@<phone-ip> -p 9922        # password: kalidroid

# back up containers to Download/KaliDroid/backups
kalidroid-backup all

# read the bundled documentation with no network connection
kalidroid-docs                     # serves docs/guide at http://127.0.0.1:9980
```

Setup, the backends, networking, the X11 viewer and troubleshooting are
covered by the bundled guide (`docs/guide/`, also served in-guest by
`kalidroid-docs`).

## Build

```sh
git clone https://github.com/saif01jo/kalidroid-.git
cd kalidroid-
./build-all.sh all     # kernel, Kali rootfs, QEMU and APK (needs Docker + Android SDK/NDK)
```

The Kali guest rootfs is built by `build-rootfs-kali/` (mmdebstrap from
the official Kali repositories); see `docs/kalidroid-rootfs-design.md`.

## Credits & attribution

KaliDroid is based on the open-source [Podroid](https://github.com/ExTV/Podroid)
project by ExTV and contributors, used under the GPL. The Kali guest,
rebrand and this fork are maintained by
[saif01jo](https://github.com/saif01jo). Full component credits are in
[CREDITS.md](CREDITS.md).

## License

[GPLv2](LICENSE).
