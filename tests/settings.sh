#!/usr/bin/env bash
# Our item in Stremio's own settings menu, and What's new, on an invisible screen: opens the settings page,
# clicks "HDR and glow", closes our window, and opens What's new from the title bar. Look at the pictures.
# Then the same menu as someone who is logged in gets it (settings-page.html), which must open Preferences too.
# It has its own Flatpak folder, your own StremBloom is not touched. Close StremBloom first (they share a port).
# Needs scripts/build.sh first, KDE, Xwayland and libXtst, and the GNOME 50 runtime for the whole system.
# Use: tests/settings.sh folder
set -euo pipefail
cd "$(dirname "$0")/.."
export ID=io.github.robinmiljoen.StremGlow T SHOTS=${1:?folder for pictures}; T=$(mktemp -d)
if curl -s -o /dev/null --max-time 2 http://127.0.0.1:11470/settings; then echo "A Stremio is open, stopped."; rmdir "$T"; exit 1; fi
run=$(mktemp -d "/run/user/$(id -u)/sg-set.XXXX")
web=
clean() {
    [ -z "$web" ] || kill "$web" || true
    for p in /proc/[0-9]*; do
        p=${p#/proc/}; [ "$p" = $$ ] && continue
        if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qxF "XDG_RUNTIME_DIR=$run"; then kill "$p" || true; fi
    done 2>/dev/null
    sleep 1; fusermount3 -uz "$run/doc" 2>/dev/null || true
    chmod -R u+w "${T:?}" 2>/dev/null || true; rm -rf "${run:?}" "${T:?}"
}
trap clean EXIT
export FLATPAK_USER_DIR=$T/flatpak
flatpak remote-add --user --no-gpg-verify build "$PWD/build/repo"
flatpak install --user --noninteractive build $ID > /dev/null
cat > "$T/x.py" <<'P'
import ctypes as c, sys, time
x = c.CDLL("libX11.so.6"); t = c.CDLL("libXtst.so.6"); x.XOpenDisplay.restype = c.c_void_p; x.XSync.argtypes = [c.c_void_p, c.c_int]
x.XKeysymToKeycode.argtypes = [c.c_void_p, c.c_ulong]
t.XTestFakeMotionEvent.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_ulong]
t.XTestFakeButtonEvent.argtypes = t.XTestFakeKeyEvent.argtypes = [c.c_void_p, c.c_uint, c.c_int, c.c_ulong]
d = x.XOpenDisplay(None)
if sys.argv[1] == "esc":
    k = x.XKeysymToKeycode(d, 0xff1b)
    for down in (1, 0): t.XTestFakeKeyEvent(d, k, down, 0); x.XSync(d, 0); time.sleep(.1)
else:
    t.XTestFakeMotionEvent(d, -1, int(sys.argv[1]), int(sys.argv[2]), 0); x.XSync(d, 0); time.sleep(.4)
    for down in (1, 0): t.XTestFakeButtonEvent(d, 1, down, 0); x.XSync(d, 0); time.sleep(.1)
P
mkdir -p "$T/home/.config" "$T/c" "$SHOTS"
port=$((22000 + RANDOM % 900)); export LOGGED_IN=http://127.0.0.1:$port/settings-page.html
python3 -m http.server "$port" --bind 127.0.0.1 --directory tests > "$T/web.log" 2>&1 & web=$!
cat > "$T/in.sh" <<'I'
export DISPLAY=:87
Xwayland :87 -geometry 1280x800 -ac > /dev/null 2>&1 &
for _ in {1..20}; do [ -S /tmp/.X11-unix/X87 ] && break; sleep 0.3; done
flatpak run --user --nosocket=wayland --socket=x11 --env=GDK_BACKEND=x11 --env=RUST_LOG=warn --env=HOME="$T/home" --filesystem="$T" --command=sh "$ID" \
    -c "export XDG_CONFIG_HOME=$T/home/.config XDG_DATA_HOME=$T/home/data GSETTINGS_BACKEND=keyfile; exec stremio --url 'http://127.0.0.1:11470/proxy/d=https%3A%2F%2Fweb.stremio.com/#/settings'" > "$T/app.log" 2>&1 &
app=$!
shot() { DISPLAY= spectacle -b -n -f -o "$SHOTS/$1.png" 2>/dev/null; }
sleep 12; shot 1-menu
python3 "$T/x.py" ${ITEM:-200 306}; sleep 2; shot 2-clicked
python3 "$T/x.py" esc; sleep 1
python3 "$T/x.py" 1186 20; sleep 1; shot 3-title-menu
python3 "$T/x.py" ${NEWS:-1090 180}; sleep 2; shot 4-news
kill -0 $app && echo "ok    the app kept running" || echo "WRONG the app stopped"
flatpak kill "$ID"; sleep 1
flatpak run --user --nosocket=wayland --socket=x11 --env=GDK_BACKEND=x11 --env=HOME="$T/home" --filesystem="$T" --command=sh "$ID" \
    -c "export XDG_CONFIG_HOME=$T/home/.config XDG_DATA_HOME=$T/home/data GSETTINGS_BACKEND=keyfile; exec stremio --url '$LOGGED_IN#/settings'" > /dev/null 2>&1 &
for _ in {1..12}; do grep -q '/result?' "$T/web.log" && break; sleep 1; done; sleep 1; shot 5-logged-in
I
XDG_RUNTIME_DIR=$run XDG_CONFIG_HOME=$T/c XDG_CACHE_HOME=$T/k XDG_DATA_HOME=$T/d KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    timeout -k 2 55 dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sgs --exit-with-session "bash $T/in.sh" 2> /dev/null || true
if grep -q '/result?ok' "$T/web.log"; then echo "ok    logged in: one item, above Preferences"; else echo "WRONG logged in: the item is not there"; fi
sed 's/\x1b\[[0-9;]*m//g' "$T/app.log" | grep -iE 'panicked|Invalid|strembloom-changelog|preferences' | sort | uniq -c | cut -c1-220 | head -10 || true
