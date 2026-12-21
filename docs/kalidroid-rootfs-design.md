# Kali guest rootfs — design (phase 3, not yet implemented)

Goal: replace the Alpine squashfs asset with a Kali Linux ARM64 squashfs
built by a documented, repeatable script, without changing the contract
between the Android app and the guest. The app only knows asset names,
console markers, ports and `podroid-*` helper names — all of those stay.

## Contract that must not change

From `CLAUDE.md`, `init-podroid` and `build-rootfs/`:

- Asset name stays `app/src/main/assets/alpine-rootfs.squashfs`
  (renaming it touches extraction code for zero user benefit), stored
  uncompressed in the APK so `AssetManager.openFd()` works.
- Boot: initramfs `init-podroid` mounts persistent ext4 (`/dev/vda`,
  UML `/dev/ubda`) + read-only squashfs (`/dev/vdb` / `/dev/ubdb`),
  stacks a **plain** overlay (never metacopy/index/redirect), runs
  `podroid-overlay-normalize` once, then `switch_root` to `/sbin/init`.
  On Kali `/sbin/init` is systemd instead of busybox+OpenRC.
- Console markers the app scans for: `Starting SSH...`,
  `Almost ready...`, `Ready!` (in that order, on `/dev/console`).
- SSH on guest port 22, forwarded to host 9922; root login with the
  published default password (README), user told to change it.
- Guest helpers by exact name: `podroid-hostd` (+ argv0 symlinks
  `podroid-notify`, `podroid-forward`, `podroid-open`, `podroid-power`,
  `podroid-headless`, `podroid-server`, `podroid-phone-ip`),
  `podroid-vsock-agent`, `podroid-overlay-normalize`, `podroid-backup`,
  `podroid-docs`, `podroid-getty`, `podroid-login`, `podroid-resize`.
  The three C helpers are musl-static and run unchanged on glibc.
- `/etc/podroid/system-version` baked from `versionCode` (41) and
  `/etc/podroid/migrations/<v>.sh` applied once, in order, before
  bootstrap, advancing `/mnt/persist/.podroid/applied-version`
  atomically. Pure file additions need no migration script.
- Downloads share at `Download/Podroid/backups` (unchanged path),
  host bridge transports per backend (hvc2 / vsock 9101 / ttyS2),
  Xvnc on 127.0.0.1:5900 + PulseAudio 4713 for the X11 viewer.

## Build script design

New `build-rootfs-kali/` mirroring `build-rootfs/` so upstream merges
stay clean, plus a `rootfs-kali` stage in `build-all.sh` (or a
`KALIDROID_GUEST=kali` switch in `build_rootfs()`):

1. Docker stage on `debian:bookworm` (x86_64 host) with `mmdebstrap`,
   `qemu-user-static` + binfmt for arm64 maintainer scripts,
   `squashfs-tools`, `openssl`.
2. `mmdebstrap --architectures=arm64 --variant=minbase
   --include=<packages> kali-rolling rootfs
   "deb http://http.kali.org/kali kali-rolling main contrib non-free
   non-free-firmware"` with the Kali archive keyring pinned.
   Package set (first cut, size-budgeted to stay near the current
   ~450 MB squashfs): `systemd systemd-sysv udev dbus kmod iproute2
   iputils-ping procps psmisc e2fsprogs util-linux openssh-server
   sudo adduser ca-certificates curl wget git vim-tiny less
   iproute2 iptables nftables bridge-utils dnsmasq-base
   tigervnc-standalone-server pulseaudio xterm dbus-x11
   kali-linux-core` — trim after first size measurement; heavy
   metapackages (`kali-linux-default`) only if size allows, users can
   `apt install` the rest into the persistent overlay.
3. Copy the static helpers from the existing vsock-builder stage
   (reuse `build-rootfs/Dockerfile.rootfs` stage 1 as-is), the
   `podroid-*` shell helpers, profile.d scripts, forwards.conf,
   migrations and docs-guide, exactly like `build-rootfs.sh` does.
4. Install systemd units (below) and enable them with direct
   `multi-user.target.wants` symlinks — the x86_64 builder cannot
   chroot into arm64 to run `systemctl enable` reliably.
5. Identity: hostname `kalidroid`, `/etc/issue` + motd banner,
   root password set from a build arg (default published one),
   `PermitRootLogin yes` in sshd config (matches current behaviour;
   README tells users to change the password / add a user).
6. Mask units that fight the VM model: `systemd-networkd` (our
   network unit owns addressing), `systemd-resolved` stub conflicts,
   getty on tty1..6, `apt-daily*` timers (first-boot CPU), udev
   settle. Keep journald volatile (overlay is the only disk).
7. `mksquashfs rootfs alpine-rootfs.squashfs -comp zstd
   -Xcompression-level 19 -all-root -noappend` (kernel ships
   `CONFIG_SQUASHFS_ZSTD=y`; keep xattrs for file capabilities).

## systemd units (one per OpenRC service, same names)

Ordering mirrors the OpenRC `depend()` graph:

| Unit | Type | After / Before |
|---|---|---|
| `podroid-migrate.service` | oneshot | before bootstrap; runs migrations, advances applied-version |
| `podroid-bootstrap.service` | oneshot, RemainAfterExit | cgroups, devpts/shm, sysctl, zram, rshared mounts, Downloads 9p/hostfs mount |
| `podroid-network.service` | oneshot, RemainAfterExit | after bootstrap; eth0/vec0 10.0.2.15, route, resolv.conf from cmdline DNS |
| `podroid-resize.service` | simple | after bootstrap; hvc1 RESIZE -> stty hvc0 |
| `podroid-hostd.service` | simple | after bootstrap; host bridge daemon |
| `podroid-vsock.service` | simple, ConditionKernelCommandLine=podroid.backend=avf | vsock agent |
| `podroid-downloads.service` | oneshot | AVF 9p Downloads mount |
| `podroid-x11.service` | simple | after bootstrap+network; Xvnc + pulseaudio |
| `ssh.service` | (distro unit) | enabled; host key generation on first boot into overlay |
| `podroid-getty@.service` | respawn on hvc0 / ttyS0 | wrapper picks tty from `podroid.tty=` cmdline, as today |
| `podroid-ready.service` | oneshot | after network+ssh+x11+hostd; OOM-protect infra, emit the three console markers |

Each unit's `ExecStart` runs the same shell logic as today's OpenRC
script body, extracted to `/usr/local/lib/podroid/<name>.sh` so the
logic is shared and reviewable instead of duplicated in unit files.

## Risks / open questions for implementation

- systemd in a UML guest: every guest process is a host process;
  systemd's process count vs Android phantom-process limits must be
  measured on device (UML stays opt-in regardless).
- First boot: openssh host keys + apt lists in the overlay make
  first boot slower than Alpine; keep app foregrounded (already in
  README) and measure.
- Size: Kali minbase + core tools vs 450 MB budget; decide package
  list by measurement, not by wish list.
- `podroid-docs` serves the Podroid guide; ship a KaliDroid guide or
  point it at the repo README instead.
- Upgrade path for existing .7 users is already broken by the lost
  signing key (uninstall/reinstall), so guest migration from the old
  Kali image only matters for backups restored via `podroid-backup`.
