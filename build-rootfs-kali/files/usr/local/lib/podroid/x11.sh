#!/bin/sh
# Adapted from build-rootfs/files/etc/init.d/podroid-x11 (OpenRC) for
# systemd: same Xvnc + PulseAudio invocation, but foreground — start
# both, poll liveness like the OpenRC script did, then wait so systemd
# supervises the pair (Type=simple, Restart=on-failure).
XVNC_DISPLAY=:0
XVNC_GEOMETRY=1280x720
XVNC_PORT=5900
PA_PORT=4713
PA_RUNTIME=/run/podroid-pulse
PA_LOGFILE=/var/log/pulse.log
XVNC_LOGFILE=/var/log/xvnc.log

# Per-boot DPI from the kernel cmdline (digit-only capture, as before).
XVNC_DPI=$(sed -n 's/.*podroid\.x11\.dpi=\([0-9]*\).*/\1/p' /proc/cmdline 2>/dev/null)
[ -z "$XVNC_DPI" ] && XVNC_DPI=96

# /tmp is on the persistent overlay: wipe stale X lock/socket.
rm -f /tmp/.X0-lock /tmp/.X11-unix/X0

mkdir -p "$PA_RUNTIME"
chmod 755 "$PA_RUNTIME"

# Xvnc: no auth, RFB on 5900 (SLIRP loopback only, as before).
/usr/bin/Xvnc $XVNC_DISPLAY \
    -geometry $XVNC_GEOMETRY \
    -depth 24 \
    -SecurityTypes None \
    -localhost no \
    -rfbport $XVNC_PORT \
    -AlwaysShared \
    -dpi $XVNC_DPI \
    -AcceptSetDesktopSize >>"$XVNC_LOGFILE" 2>&1 &
XVNC_PID=$!

# PulseAudio as root without system mode (as before).
PULSE_RUNTIME_PATH="$PA_RUNTIME" \
XDG_RUNTIME_DIR="$PA_RUNTIME" \
/usr/bin/pulseaudio \
    --daemonize=no \
    --disallow-exit \
    --exit-idle-time=-1 \
    --load="module-null-sink sink_name=podroid_sink rate=44100 channels=2 format=s16le" \
    --load="module-simple-protocol-tcp source=podroid_sink.monitor record=true rate=44100 format=s16le channels=2 listen=0.0.0.0 port=$PA_PORT" \
    --load="module-native-protocol-unix" >>"$PA_LOGFILE" 2>&1 &
PA_PID=$!

trap 'kill $XVNC_PID $PA_PID 2>/dev/null; exit 0' TERM INT

# Liveness poll (same rationale as OpenRC: backgrounding hides an
# immediate crash). Fail the unit if either died on launch so systemd
# restarts us instead of leaving a half-dead GUI.
sleep 1
if ! kill -0 "$XVNC_PID" 2>/dev/null; then
    echo "podroid-x11: Xvnc failed to start (see $XVNC_LOGFILE)" > /dev/console
    kill "$PA_PID" 2>/dev/null
    exit 1
fi
if ! kill -0 "$PA_PID" 2>/dev/null; then
    echo "podroid-x11: pulseaudio failed to start (see $PA_LOGFILE)" > /dev/console
    kill "$XVNC_PID" 2>/dev/null
    exit 1
fi

# Supervise: exit (non-zero) as soon as either daemon dies.
while kill -0 "$XVNC_PID" 2>/dev/null && kill -0 "$PA_PID" 2>/dev/null; do
    sleep 2
done
echo "podroid-x11: a daemon exited, restarting unit" > /dev/console
kill $XVNC_PID $PA_PID 2>/dev/null
exit 1
