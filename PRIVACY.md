# KaliDroid Privacy Policy

Last updated: 2026-12-22

KaliDroid is a free and open-source application (GPL-2.0) that runs a Kali
Linux virtual machine on your Android device.

## Data collection

KaliDroid does not collect, store, or transmit personal data. It has no
user accounts, no analytics, no advertising, and no tracking of any kind.

## Data stored on your device

The virtual machine's disk image, your files inside the guest, backups you
create, and app settings are stored locally on your device. KaliDroid can
access your Downloads folder only if you grant that permission, so the guest
can share files with Android. This data never leaves your device unless you
copy or share it yourself.

## Network access

Network traffic from KaliDroid is traffic you generate inside the guest
system (for example `apt` updates or tools you run), plus update checks
against this project's GitHub releases. Services you enable inside the guest,
such as SSH on port 9922, are under your control; change the default
password before exposing them to a network.

## Third parties

KaliDroid contains no third-party advertising, analytics, or tracking SDKs.

## Contact

Questions: open an issue at
https://github.com/saif01jo/kalidroid-/issues
