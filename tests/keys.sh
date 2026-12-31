#!/usr/bin/env bash
# Really presses Ctrl+G and Ctrl+Shift+G in StremBloom, in an invisible X screen, with its own settings.
# Good: "glow on, compare on, compare off, glow off". Needs KDE, Xwayland and libXtst. The picture is not judged here.
set -euo pipefail
id=io.github.robinmiljoen.StremGlow
export T; T=$(mktemp -d)
run=$(mktemp -d "/run/user/$(id -u)/sg-keys.XXXX")
clean() {
    for p in /proc/[0-9]*; do
        p=${p#/proc/}; [ "$p" = $$ ] && continue
        if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qxF "XDG_RUNTIME_DIR=$run"; then kill "$p" || true; fi
    done 2>/dev/null
    sleep 1; fusermount3 -uz "$run/doc" 2>/dev/null || true
    rm -rf "${run:?}" "${T:?}"
}
trap clean EXIT
mkdir -p "$T/home/.config" "$T/c"
cat > "$T/press.py" <<'P'
import ctypes as c, os, sys, time
x = c.CDLL("libX11.so.6"); t = c.CDLL("libXtst.so.6")
x.XOpenDisplay.restype = c.c_void_p; x.XDefaultRootWindow.argtypes = [c.c_void_p]; x.XDefaultRootWindow.restype = c.c_ulong
x.XKeysymToKeycode.argtypes = [c.c_void_p, c.c_ulong]; x.XSync.argtypes = [c.c_void_p, c.c_int]
x.XQueryTree.argtypes = [c.c_void_p, c.c_ulong] + [c.c_void_p] * 4; x.XSetInputFocus.argtypes = [c.c_void_p, c.c_ulong, c.c_int, c.c_ulong]
x.XGetGeometry.argtypes = [c.c_void_p, c.c_ulong] + [c.c_void_p] * 7
t.XTestFakeKeyEvent.argtypes = [c.c_void_p, c.c_uint, c.c_int, c.c_ulong]
d = x.XOpenDisplay(None); root = x.XDefaultRootWindow(d)
r, p, kids, n = c.c_ulong(), c.c_ulong(), c.POINTER(c.c_ulong)(), c.c_uint()
x.XQueryTree(d, root, c.byref(r), c.byref(p), c.byref(kids), c.byref(n))
def size(w):
    v = [c.c_ulong(), c.c_int(), c.c_int(), c.c_uint(), c.c_uint(), c.c_uint(), c.c_uint()]
    x.XGetGeometry(d, w, *[c.byref(i) for i in v]); return v[3].value * v[4].value
win = max((kids[i] for i in range(n.value)), key=size)
x.XSetInputFocus(d, win, 1, 0); x.XSync(d, 0); time.sleep(1)
f = os.environ["T"] + "/home/.config/glib-2.0/settings/keyfile"
def on(key): return os.path.exists(f) and f"\n{key}=true" in open(f, encoding="utf-8").read()
def press(*keys):
    codes = [x.XKeysymToKeycode(d, k) for k in keys]
    for k in codes: t.XTestFakeKeyEvent(d, k, 1, 0)
    for k in reversed(codes): t.XTestFakeKeyEvent(d, k, 0, 0)
    x.XSync(d, 0); time.sleep(1)
CTRL, SHIFT, G = 0xFFE3, 0xFFE1, 0x67
bad = 0
for name, keys, key, want in (("glow on", (CTRL, G), "glow", True), ("compare on", (CTRL, SHIFT, G), "glow-compare", True),
                              ("compare off", (CTRL, SHIFT, G), "glow-compare", False), ("glow off", (CTRL, G), "glow", False)):
    press(*keys); ok = on(key) == want; bad += not ok; print("ok   " if ok else "WRONG", name, flush=True)
sys.exit(bad)
P
cat > "$T/in.sh" <<I
export DISPLAY=:87
Xwayland :87 -geometry 1280x800 -ac > "$T/x.log" 2>&1 &
for _ in {1..20}; do [ -S /tmp/.X11-unix/X87 ] && break; sleep 0.3; done
flatpak run --user --nosocket=wayland --socket=x11 --env=GDK_BACKEND=x11 --env=HOME="$T/home" --filesystem="$T" --command=sh $id \
    -c "export XDG_CONFIG_HOME=$T/home/.config GSETTINGS_BACKEND=keyfile; exec stremio" > "$T/app.log" 2>&1 &
sleep 11
python3 "$T/press.py" > "$T/out.txt" 2>&1; echo "exit \$?" >> "$T/out.txt"
flatpak kill $id
I
FLATPAK_USER_DIR=$HOME/.local/share/flatpak XDG_RUNTIME_DIR=$run XDG_CONFIG_HOME=$T/c XDG_CACHE_HOME=$T/k XDG_DATA_HOME=$T/d \
    timeout -k 2 40 dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sgk --exit-with-session "bash $T/in.sh" 2> /dev/null || true
cat "$T/out.txt" || { cat "$T/x.log" "$T/app.log"; exit 1; }
grep -qx "exit 0" "$T/out.txt" || { tail -5 "$T/x.log" "$T/app.log"; exit 1; }
