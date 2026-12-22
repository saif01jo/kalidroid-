<div align="center">
  <img src="kali-emblem.png" width="140" alt="KaliDroid emblem">
  <h1>KaliDroid</h1>
  <p><strong>Run a full Kali Linux virtual machine on Android, without root.</strong></p>
  <p>
    <a href="../../releases/latest"><strong>Download the latest release</strong></a>
    ·
    <a href="SHA256SUMS">Verify the APK checksum</a>
    ·
    <a href="../../issues">Report a bug</a>
  </p>
  <p>
    <a href="https://kalidroid.en.uptodown.com/android">
      <img src="https://img.shields.io/badge/Get_it_on-Uptodown-00A9E0?style=for-the-badge&logo=uptodown&logoColor=white" alt="Get KaliDroid on Uptodown">
    </a>
  </p>
</div>

> **بالعربي:** KaliDroid بشغّل Kali Linux كامل على أندرويد بدون روت، ومش عن طريق Termux أو PRoot. التطبيق مبني من السورس، وبيشغّل كالي داخل آلة افتراضية حقيقية باستخدام AVF/pKVM إذا الجهاز بدعمها، أو QEMU، أو محرك UML التجريبي. يعني برامج الكالي بتشتغل كأنها على جهاز حقيقي، مع SSH ومشاركة ملفات وتكامل USB لاختبار الواي فاي.

## Screenshots

| Login | System information |
|---|---|
| <img src="login.jpg" width="360" alt="KaliDroid login screen"> | <img src="fastfetch.jpg" width="360" alt="KaliDroid fastfetch output"> |

KaliDroid is an unofficial Kali Linux build of [Podroid](https://github.com/ExTV/Podroid).
**This is a modified fork, not the official app.** It is not affiliated with or
supported by the Podroid author, Kali Linux, or Offensive Security.

## What's new in 1.3.0 — built from source

Up to `1.2.9-kalidroid.7`, KaliDroid was a patched rebuild of an upstream
binary APK (apktool + modification scripts, kept in this repository for
transparency). **Starting with 1.3.0, KaliDroid is built entirely from
source**: the app is compiled from a fork of the Podroid 1.3.0 codebase, and
the Kali guest image is produced by a documented, reproducible build script
instead of a hand-made rootfs.

### What's new in this release (1.3.0-kalidroid.1)

- **Built from source** for the first time — no more patched binary.
- **New UML backend** (experimental): run Kali on devices without
  hardware virtualization.
- **systemd guest**: proper service management with `systemctl`.
- **OpenSSH** replaces dropbear; SSH stays on port 9922.
- **Scripted, reproducible Kali image** built from Kali's official repos.
- **KaliDroid identity everywhere**: guide, backup folder
  (`Download/KaliDroid/backups`), and `kalidroid-backup`/`kalidroid-docs`
  tools; no leftover Alpine/Podroid branding in the UI.
- **Smaller APK**: ~417 MB, down from ~550 MB.
- **New signing key** — uninstall 1.2.9 builds first (back up your VM).

| | 1.2.9-kalidroid.7 (old) | 1.3.0-kalidroid.1 (new) |
|---|---|---|
| Build method | apktool-patched upstream binary | **Compiled from source** (Gradle + CI) |
| Guest image | Hand-built Kali squashfs, undocumented recipe | **Scripted build** (`build-rootfs-kali/`, mmdebstrap from Kali's official repos) |
| Guest init | Mixed/legacy service setup | **systemd** with native units for every KaliDroid service |
| Backends | AVF/pKVM, QEMU | AVF/pKVM, QEMU, **+ experimental UML** (no virtualization hardware needed) |
| SSH server | dropbear | **OpenSSH** |
| Default password | `kalidroid` | `kalidroid` |
| Backup folder | `Download/Podroid/backups` | **`Download/KaliDroid/backups`** (old folder still read) |
| Guest tools | `podroid-backup`, `podroid-docs` | **`kalidroid-backup`, `kalidroid-docs`** |
| In-app guide | Alpine/apk documentation | **Rewritten for Kali/apt/systemd** |
| APK size | ~550 MB | **~417 MB** |
| Signing key | Lost — cannot be reused | **New release key** (see upgrade note below) |

### Engineering highlights

- **Reproducible guest build**: `build-rootfs-kali/` bootstraps Kali Rolling
  (arm64) with `mmdebstrap` from Kali's official archive, pinned to the Kali
  archive keyring, then layers the KaliDroid guest contract on top: systemd
  units, OpenSSH, Podman/Docker/LXC, `kali-linux-core`, VNC + PulseAudio for
  the X11 viewer, and the `kalidroid-*` helper tools. Anyone can rebuild the
  exact guest image from this repository.
- **Contract-preserving port**: the guest keeps the host↔guest contract
  (console readiness markers, persistent ext4 overlay over a read-only
  squashfs, versioned migrations, SSH on guest :22 → host 9922) while
  replacing the Alpine/OpenRC internals with Kali/systemd equivalents.
- **CI builds**: GitHub Actions builds the kernel + initramfs and the Kali
  rootfs on native arm64 runners, cross-compiles QEMU and UML, runs the unit
  tests, and assembles the APK — no hand-patched binaries anymore.
- **Verified on device**: 1.3.0 boots to a Kali Rolling terminal on an
  HONOR 400 Pro (QEMU backend), with `root@kalidroid` login and fastfetch
  reporting Kali GNU/Linux Rolling aarch64.

> **Upgrade note (important):** the signing key of the 1.2.9 builds was
> lost, so 1.3.0 is signed with a **new key**. Android refuses to update
> across signing keys: back up your VM data first (`kalidroid-backup` /
> `podroid-backup` to Downloads), uninstall the old KaliDroid, then install
> 1.3.0. Your backups in `Download/Podroid/backups` are still detected.

## System features

Inside the VM you get a real Kali Linux system, not a stripped-down shell:

- **Full Kali Rolling userspace** (arm64) with `kali-linux-core`
  preinstalled and the complete Kali archive available through apt —
  `apt install kali-linux-default` or any individual tool, persisted
  across reboots in the VM overlay.
- **systemd as PID 1**, with native units for SSH, networking, downloads
  sharing, X11, backups, and first-boot setup. `systemctl` works the way
  it does on a real Kali machine.
- **Real kernel, real isolation**: the guest runs its own Linux kernel in a
  virtual machine (AVF/pKVM or QEMU) or under User-Mode Linux — Kali tools
  that need raw sockets, packet capture, or kernel features behave like
  they do on hardware, unlike Termux/PRoot environments.
- **USB passthrough** (QEMU/AVF backends): attach a USB Wi-Fi adapter or
  other hardware and use it from inside Kali for wireless testing.
- **OpenSSH server** on host port 9922, plus configurable TCP/UDP port
  forwarding into the guest.
- **Containers inside the guest**: Podman, Docker, and LXC are preinstalled.
- **X11 desktop viewer** with sound (PulseAudio): install a desktop such
  as Xfce with apt and use it from the app.
- **Downloads sharing**: the phone's Downloads folder is visible inside
  Kali, so files move between Android and the guest without cables.
- **Persistent overlay**: the rootfs is a read-only squashfs with a
  writable ext4 overlay — your installed tools, users, and files survive
  reboots and app updates, and versioned migrations upgrade the guest
  in place.
- **Backup and restore**: snapshot the whole VM to
  `Download/KaliDroid/backups` with `kalidroid-backup` and restore it on
  any install.
- **Offline guide**: `kalidroid-docs` serves the full user guide from
  inside the guest, no internet needed.

## Highlights

- Full Kali Linux ARM64 guest (Kali Rolling) using a squashfs rootfs, with a
  real kernel and complete userspace inside a virtual machine — not Termux,
  not PRoot, no chroot hacks.
- No root required. Run Kali's toolset as if on a real machine.
- Three backends: AVF/pKVM hardware virtualization when the device supports
  it, QEMU emulation as the universal fallback, and an experimental UML
  (User-Mode Linux) backend for devices without virtualization support.
- USB passthrough on the QEMU/AVF backends — plug in a Wi-Fi adapter and test
  wireless security from inside Kali.
- SSH on port 9922, TCP/UDP port forwarding, Downloads folder sharing, X11
  desktop viewer with sound, and container support (Podman, Docker, LXC)
  inside the guest.
- Backup/restore of the whole VM to `Download/KaliDroid/backups`.
- Separate application ID (`org.kalidroid.app`), so it can coexist with the
  official Podroid app.
- In-app update checks point to this repository's releases.
- KaliDroid identity throughout: launcher icon, notifications, in-app guide,
  guest banner, hostname, and helper tools.

## Requirements

| Item | Requirement |
|---|---|
| Package | `org.kalidroid.app` |
| Current version | 1.3.0-kalidroid.1 (41) |
| Guest | Kali Linux Rolling, ARM64 squashfs rootfs, systemd |
| Android | 8.0 (API 26) or newer |
| Architecture | arm64-v8a only |
| Free storage | At least 2 GB for first boot |
| Root | Not required |

## Status

Experimental, but no longer a patched binary: 1.3.0 is compiled from source
and the guest image is script-built and reproducible. Booting has been
confirmed on an HONOR 400 Pro using the QEMU backend. AVF/pKVM needs a
device with virtualization support (Pixel-class); the UML backend is
experimental. Reports from other devices are welcome, especially with the
device model, Android version, and backend used.

## Install

1. Download the APK from [Releases](../../releases/latest), or get it from [Uptodown](https://kalidroid.en.uptodown.com/android).
2. Optionally verify it against [SHA256SUMS](SHA256SUMS).
3. Uninstall any KaliDroid build signed with a different key first (this
   includes all 1.2.9 builds). Back up your VM data before uninstalling.
   The official Podroid uses a different application ID, so it can stay
   installed.
4. Open the app and grant the permissions it asks for.
5. Keep the app in the foreground during first boot.

If you use the **AVF (pKVM)** backend, Android requires a one-time grant per
install. The app shows the exact command, or you can use Shizuku:

```sh
adb shell pm grant org.kalidroid.app android.permission.MANAGE_VIRTUAL_MACHINE
adb shell pm grant org.kalidroid.app android.permission.USE_CUSTOM_VIRTUAL_MACHINE
```

Without the grant, the app falls back to the QEMU backend automatically.

## First login and security

Default guest login:

```text
Username: root
Password: kalidroid
```

SSH uses port 9922 with the same password:

```sh
ssh root@<phone-ip> -p 9922        # password: kalidroid
```

Change the password immediately with `passwd`, especially before exposing
the virtual machine to your network. You can also create a regular user:

```sh
adduser <name>
usermod -aG sudo <name>
```

Install more Kali tools inside the guest with apt, for example
`apt update && apt install kali-linux-default`. The guest is a minimal
Kali installation (`kali-linux-core`) to keep the APK size down; everything
you install persists in the VM overlay.

## Differences from Podroid

- Kali Linux Rolling guest (systemd, apt, OpenSSH) instead of Alpine
  (OpenRC, apk, dropbear).
- Guest image built by `build-rootfs-kali/` in this repository, not shipped
  as an opaque binary.
- Guest hostname `kalidroid`, KaliDroid login banner, and default root
  password `kalidroid` instead of upstream's `podroid`.
- New application ID (`org.kalidroid.app`) so it does not overwrite Podroid.
- In-app update checks, help, and bug-report links point to this repository.
- Launcher name, icon, notification channel, About text, in-app guide, and
  backup folder (`Download/KaliDroid/backups`) carry the KaliDroid identity.
- Guest helper tools are exposed as `kalidroid-backup` and `kalidroid-docs`.

The VM engine itself — QEMU/AVF/UML backends, terminal, port forwarding, USB
passthrough — is upstream Podroid code, credited below. A few internal,
invisible identifiers (log tags, internal file paths) keep their upstream
names to avoid breaking the host↔guest contract.

## Building from source

The full source is in this repository. The build needs Docker, JDK 17+,
Android SDK platform 36, and NDK r27c; guest stages (kernel, initramfs, Kali
rootfs) build on arm64, native stages (QEMU, UML) cross-compile from x86.
CI (`.github/workflows/`) runs the same pipeline on GitHub Actions. The Kali
guest recipe lives in `build-rootfs-kali/` with its design notes in
`docs/kalidroid-rootfs-design.md`.

The historical apktool patch scripts (`legacy-1.2.9/apply.py` … `apply7.py`,
`changes.diff`, `patch_fgs.py`) remain in the repository as the record of
how the 1.2.9 builds were made; they are no longer used.

## Known issues and notes

- First boot takes longer (rootfs extraction + SSH host key generation).
  Keep the app in the foreground until the console appears.
- 1.3.0 uses a new signing key; see the upgrade note above.
- AVF/pKVM availability depends on the device and Android build. QEMU is the
  fallback; UML is experimental and has no USB passthrough.
- The guest is minimal Kali (`kali-linux-core`); install tool metapackages
  with apt as needed.

## Reporting bugs

Please use this repository's [Issues](../../issues), not the upstream tracker.
The upstream author cannot support builds with a Kali guest.

A useful bug report includes:

- Device model and Android version.
- KaliDroid version.
- Backend used: AVF/pKVM, QEMU, or UML.
- What you expected, what happened, and the exact error message.
- Relevant logs or screenshots, with personal information removed.

## License and credits

Podroid is licensed under the **GNU GPL v2**; KaliDroid is distributed under
the same license, with full corresponding source in this repository. Kali
Linux is a trademark of **Offensive Security**; this is an unofficial fork,
not endorsed by Offensive Security, and the Kali dragon mark is used only
to show that the guest system is Kali Linux.

Built on [Podroid](https://github.com/ExTV/Podroid) by ExTV — the VM engine,
backends, and terminal are upstream work. KaliDroid adds the Kali guest, the
source-build pipeline, and the KaliDroid identity.
