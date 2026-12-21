#!/bin/sh
# Build the Kali Linux ARM64 guest rootfs (phase 3). Runs inside the
# builder stage of Dockerfile.rootfs-kali; produces /work/rootfs, which
# the Dockerfile packs into alpine-rootfs.squashfs (asset name unchanged
# per docs/kalidroid-rootfs-design.md).
#
# Host-arch note: the guest CI job runs on a native arm64 runner, so
# the builder stage is arm64 Debian and mmdebstrap maintainer scripts
# run natively. On an x86_64 host this still works IF binfmt_misc for
# arm64 is registered on the host (qemu-user-static); the Dockerfile
# installs qemu-user-static but cannot register binfmt from inside a
# container.
set -eu
ROOTFS=/work/rootfs
: "${SYSTEM_VERSION:?SYSTEM_VERSION must be set (app versionCode)}"
ROOT_PASSWORD="${ROOT_PASSWORD:-kalidroid}"

# Package set per design doc, size-conscious, Install-Recommends off.
# Containers: podman + docker.io + lxc included (app features/backup
# depend on them); kali-linux-core included for Kali identity/tools.
# kali-linux-default deliberately NOT included (size); users can
# apt install into the persistent overlay. Trim here after the first
# measured squashfs size if it overshoots the ~450 MB budget.
PACKAGES="systemd systemd-sysv udev dbus kmod iproute2 iputils-ping \
procps psmisc e2fsprogs util-linux openssh-server sudo adduser \
ca-certificates curl wget git vim-tiny less iptables nftables \
bridge-utils dnsmasq-base tigervnc-standalone-server pulseaudio \
pulseaudio-utils xterm dbus-x11 xfonts-base fonts-dejavu-core \
kali-archive-keyring kali-linux-core podman docker.io lxc \
lxc-templates fuse-overlayfs slirp4netns uidmap netavark aardvark-dns \
udhcpc busybox-static"

# Kali archive keyring pinned in the builder image (Dockerfile fetched
# it over HTTPS from archive.kali.org); mmdebstrap verifies the
# kali-rolling InRelease against it. kali-archive-keyring in PACKAGES
# installs the same keyring inside the guest for later apt use.
# shellcheck disable=SC2086
mmdebstrap \
    --architectures=arm64 \
    --variant=minbase \
    --components=main,contrib,non-free,non-free-firmware \
    --keyring=/usr/share/keyrings/kali-archive-keyring.gpg \
    --aptopt='APT::Install-Recommends "false"' \
    --aptopt='Acquire::Retries "3"' \
    --setup-hook='mkdir -p "$1/var/lib/misc"' \
    --include="$(echo $PACKAGES | tr ' ' ',')" \
    kali-rolling "$ROOTFS" \
    "deb http://http.kali.org/kali kali-rolling main contrib non-free non-free-firmware"

# Guest apt sources (signed-by the in-guest keyring package).
mkdir -p "$ROOTFS/etc/apt/sources.list.d"
cat > "$ROOTFS/etc/apt/sources.list.d/kali.sources" <<'EOF'
Types: deb
URIs: http://http.kali.org/kali
Suites: kali-rolling
Components: main contrib non-free non-free-firmware
Signed-By: /usr/share/keyrings/kali-archive-keyring.gpg
EOF
rm -f "$ROOTFS/etc/apt/sources.list"

# Static helpers + shell helpers (files/ mirrors the guest layout).
cp -a /work/files/. "$ROOTFS/"
chmod 0755 "$ROOTFS/usr/local/bin/podroid-"* \
           "$ROOTFS/usr/local/lib/podroid/"*.sh \
           "$ROOTFS/etc/podroid/migrations/"*.sh 2>/dev/null || true
chmod 0644 "$ROOTFS/etc/podroid/forwards.conf" \
           "$ROOTFS/etc/profile.d/podroid-color.sh" \
           "$ROOTFS/etc/profile.d/podroid-x11.sh" \
           "$ROOTFS/etc/containers/storage.conf" \
           "$ROOTFS/etc/ssh/sshd_config.d/podroid.conf"
# argv0-dispatch symlinks onto the multi-call host bridge binary
# (binary itself COPY'd in by the Dockerfile from vsock-builder).
# User-facing kalidroid-* aliases (originals keep working).
ln -sf podroid-backup "$ROOTFS/usr/local/bin/kalidroid-backup"
ln -sf podroid-docs "$ROOTFS/usr/local/bin/kalidroid-docs"
for n in notify forward open power headless server phone-ip; do
    ln -sf podroid-hostd "$ROOTFS/usr/local/bin/podroid-$n"
done
chmod 0755 "$ROOTFS/usr/local/bin/podroid-vsock-agent" \
           "$ROOTFS/usr/local/bin/podroid-hostd" \
           "$ROOTFS/usr/local/bin/podroid-overlay-normalize" 2>/dev/null || true
printf '%s\n' "$SYSTEM_VERSION" > "$ROOTFS/etc/podroid/system-version"
chmod 0644 "$ROOTFS/etc/podroid/system-version"

# Offline docs served by podroid-docs (staged by build-all.sh).
mkdir -p "$ROOTFS/usr/share/doc/podroid"
cp /work/docs-guide/*.html /work/docs-guide/style.css \
   "$ROOTFS/usr/share/doc/podroid/"
chmod 0644 "$ROOTFS/usr/share/doc/podroid/"*

# Identity: hostname, banner, root password (published default).
echo "kalidroid" > "$ROOTFS/etc/hostname"
printf '127.0.0.1 localhost kalidroid\n::1 localhost ip6-localhost\n' \
    > "$ROOTFS/etc/hosts"
cat > "$ROOTFS/etc/issue" <<'EOF'
Welcome to KaliDroid (Kali Linux \r \m \l)

  Default login:  root  /  kalidroid
  Change root password:    passwd
  Create a regular user:   adduser <name> && adduser <name> sudo
                           (sudo group -> can run sudo)

EOF
cat > "$ROOTFS/etc/motd" <<'EOF'
KaliDroid — Kali Linux in a VM on your phone.
Default root password is "kalidroid"; change it with: passwd
EOF
ROOT_HASH=$(openssl passwd -6 "$ROOT_PASSWORD")
sed -i "s|^root:[^:]*:|root:${ROOT_HASH}:|" "$ROOTFS/etc/shadow"
# sudo group rule (Debian sudo package also ships %sudo; keep explicit).
mkdir -p "$ROOTFS/etc/sudoers.d"
echo "%sudo ALL=(ALL:ALL) ALL" > "$ROOTFS/etc/sudoers.d/podroid-sudo"
chmod 0440 "$ROOTFS/etc/sudoers.d/podroid-sudo"

# SSH host keys must NOT be baked into the squashfs (every install
# would share them); podroid-ssh-hostkeys generates them on first
# boot into the persistent overlay, like dropbear did.
rm -f "$ROOTFS/etc/ssh/ssh_host_"*_key "$ROOTFS/etc/ssh/ssh_host_"*_key.pub

# systemd: default target + enable units via wants symlinks (builder
# cannot systemctl-enable reliably for a foreign rootfs in general;
# symlinks are what systemctl enable does anyway).
ln -sf /usr/lib/systemd/system/multi-user.target \
    "$ROOTFS/etc/systemd/system/default.target"
WANTS="$ROOTFS/etc/systemd/system/multi-user.target.wants"
mkdir -p "$WANTS"
for u in podroid-migrate podroid-bootstrap podroid-network \
         podroid-resize podroid-hostd podroid-vsock podroid-downloads \
         podroid-x11 podroid-ssh-hostkeys podroid-ready ssh; do
    ln -sf "../$u.service" "$WANTS/$u.service"
done
# Console gettys: wrapper self-selects via podroid.tty= (see getty).
ln -sf ../podroid-getty@.service "$WANTS/podroid-getty@hvc0.service"
ln -sf ../podroid-getty@.service "$WANTS/podroid-getty@ttyS0.service"
# Container runtimes if the packages shipped the units.
for u in docker containerd lxc lxc-net; do
    if [ -e "$ROOTFS/usr/lib/systemd/system/$u.service" ]; then
        ln -sf "/usr/lib/systemd/system/$u.service" "$WANTS/$u.service"
    else
        echo "WARN: $u.service not in image, skipping enable symlink"
    fi
done

# Mask units that fight the VM model / burn first-boot CPU.
for u in systemd-networkd.service systemd-networkd.socket \
         systemd-resolved.service \
         getty@tty1.service getty@tty2.service getty@tty3.service \
         getty@tty4.service getty@tty5.service getty@tty6.service \
         console-getty.service \
         serial-getty@ttyAMA0.service serial-getty@hvc0.service \
         serial-getty@ttyS0.service \
         apt-daily.timer apt-daily.service \
         apt-daily-upgrade.timer apt-daily-upgrade.service \
         man-db.timer dpkg-db-backup.timer logrotate.timer \
         e2scrub_all.timer fstrim.timer \
         systemd-timesyncd.service systemd-udev-settle.service \
         ssh.socket dnsmasq.service; do
    ln -sf /dev/null "$ROOTFS/etc/systemd/system/$u"
done
# Remove any enable-symlinks package postinsts created for masked units.
rm -f "$ROOTFS/etc/systemd/system/timers.target.wants/apt-daily.timer" \
      "$ROOTFS/etc/systemd/system/timers.target.wants/apt-daily-upgrade.timer" \
      "$ROOTFS/etc/systemd/system/sockets.target.wants/ssh.socket" \
      "$ROOTFS/etc/systemd/system/multi-user.target.wants/systemd-networkd.service" \
      "$ROOTFS/etc/systemd/system/multi-user.target.wants/systemd-resolved.service" \
      "$ROOTFS/etc/systemd/system/getty.target.wants/getty@tty1.service"

# machine-id: empty file = systemd generates a transient one at boot
# and commits it to the overlay; never bake a shared ID.
: > "$ROOTFS/etc/machine-id"
rm -f "$ROOTFS/var/lib/dbus/machine-id"
# No fstab entries: initramfs mounts root/persist before switch_root.
: > "$ROOTFS/etc/fstab"
echo "Etc/UTC" > "$ROOTFS/etc/timezone"
ln -sf /usr/share/zoneinfo/Etc/UTC "$ROOTFS/etc/localtime"

# File capabilities for rootless podman (preserved by mksquashfs
# without -no-xattrs), setuid sudo guard — same as Alpine build.
if command -v setcap >/dev/null 2>&1; then
    setcap cap_setuid+ep "$ROOTFS/usr/bin/newuidmap" 2>/dev/null || true
    setcap cap_setgid+ep "$ROOTFS/usr/bin/newgidmap" 2>/dev/null || true
fi
chmod u+s "$ROOTFS/usr/bin/sudo" 2>/dev/null || true
mkdir -p "$ROOTFS/var/lib/containers/storage" \
         "$ROOTFS/run/containers/storage" \
         "$ROOTFS/run/libpod" "$ROOTFS/run/crun" \
         "$ROOTFS/mnt/persist" "$ROOTFS/mnt/downloads"

# Shrink: docs/man/locale, apt lists + cache (apt update on first use).
rm -rf "$ROOTFS/usr/share/man" "$ROOTFS/usr/share/locale" \
       "$ROOTFS/usr/share/info" \
       "$ROOTFS/var/lib/apt/lists/"* \
       "$ROOTFS/var/cache/apt/archives/"*.deb
# Keep /usr/share/doc/podroid (offline guide); strip package docs.
find "$ROOTFS/usr/share/doc" -mindepth 1 -maxdepth 1 \
    ! -name podroid -exec rm -rf {} + 2>/dev/null || true

echo "Kali rootfs assembled at $ROOTFS (system-version $SYSTEM_VERSION)"
du -sh "$ROOTFS" || true
