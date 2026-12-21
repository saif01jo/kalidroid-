#!/bin/sh
# Adapted from build-rootfs/files/etc/init.d/podroid-downloads (OpenRC).
# AVF-only gating is the unit's ConditionKernelCommandLine; this script
# just runs the 9p-over-vsock rendezvous in the foreground.
mkdir -p /mnt/downloads 2>/dev/null

# One-time cleanup of the stray container-count file an older Podroid
# version wrote into the user's real Downloads dir. Detached because
# the 9p mount completes asynchronously; rm -f is idempotent.
( _i=0
  while [ "$_i" -lt 30 ] && ! mountpoint -q /mnt/downloads 2>/dev/null; do
      sleep 1
      _i=$((_i + 1))
  done
  rm -f /mnt/downloads/Podroid/container-count 2>/dev/null
) &

exec /usr/local/bin/podroid-vsock-agent downloads-9p
