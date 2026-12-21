# Changelog

All notable changes to KaliDroid are documented here.

## Unreleased

- Improved the README presentation with screenshots, clearer download and
  checksum links, an Arabic summary, and bug-report guidance.
- Removed references to files that are not present in the repository.

## 1.3.0-kalidroid.1

- **Built from source** for the first time: app compiled from a Podroid 1.3.0
  fork, Kali guest image produced by the scripted `build-rootfs-kali/`
  pipeline (mmdebstrap from Kali's official repos).
- New experimental **UML backend** alongside AVF/pKVM and QEMU.
- Guest now runs **systemd** with native units; **OpenSSH** replaces dropbear
  (SSH still on port 9922, login `root` / `kalidroid`).
- KaliDroid identity throughout: in-app guide rewritten for Kali/apt/systemd,
  backup folder `Download/KaliDroid/backups` (legacy folder still read),
  `kalidroid-backup` / `kalidroid-docs` guest tools.
- APK size down to ~437 MB from ~550 MB.
- **New signing key** (the 1.2.9 key was lost): back up your VM, uninstall
  1.2.9 builds, then install 1.3.0.
- Historical apktool patch scripts archived under `legacy-1.2.9/`.

## 1.2.9-kalidroid.7

- Current public release.
- Kali Linux ARM64 guest in a virtual machine on Android, without root.
- AVF/pKVM backend when supported, with QEMU fallback.
- Separate application ID (`org.kalidroid.app`) so KaliDroid can coexist with
  the official Podroid app.
- In-app update checks point to this repository's releases.

## 1.2.9-kalidroid.5

- Fixed the three startup crashes found in early builds:
  - Restored `foregroundServiceType=specialUse` after apktool dropped it.
  - Stopped renaming internal broadcast actions that R8 had baked into switch
    statements.
  - Stored large assets uncompressed so the rootfs is not extracted again on
    every launch.
