# Changelog

All notable changes to KaliDroid are documented here.

## Unreleased

- Improved the README presentation with screenshots, clearer download and
  checksum links, an Arabic summary, and bug-report guidance.
- Removed references to files that are not present in the repository.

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
