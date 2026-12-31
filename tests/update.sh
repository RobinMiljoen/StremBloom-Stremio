#!/usr/bin/env bash
# A real update on an invisible screen, from a source on this PC with its own test key: installs the last build,
# offers a newer one, clicks the Update button and checks that the newer one is installed.
# It has its own Flatpak folder, your own StremBloom is not touched. Needs scripts/build.sh first, KDE, Xwayland
# and libXtst, and the GNOME 50 runtime installed for the whole system.
# Use: tests/update.sh [folder for pictures]        Good: "ok" four times.
# With NEWEST=0.0.1 in front there is nothing newer: then the button must not be in the pictures.
set -euo pipefail
cd "$(dirname "$0")/.."
id=io.github.robinmiljoen.StremGlow
export ID=$id T SHOTS=${1:-} R=$PWD; T=$(mktemp -d)
if curl -s -o /dev/null --max-time 2 http://127.0.0.1:11470/settings; then echo "A Stremio is open, stopped."; exit 1; fi
run=$(mktemp -d "/run/user/$(id -u)/sg-up.XXXX")
port=$((21000 + RANDOM % 900))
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

# A key only for this test
export GNUPGHOME=$T/gnupg; mkdir -m 700 "$GNUPGHOME"
key() { gpg --batch --quiet --passphrase '' --quick-generate-key "$1" rsa2048 sign never 2>/dev/null; }
number() { gpg --list-keys --with-colons "$1" | awk -F: '/^fpr/{print $10; exit}'; }
key test; gpg --export test > "$T/test.gpg"
ref=app/$id/x86_64/master
# offer <key name>: the app of the last build as a new, signed version in the source
offer() {
    local by; by=$(number "$1")
    flatpak build-commit-from --force --no-update-summary --timestamp=NOW --gpg-homedir="$GNUPGHOME" --gpg-sign="$by" \
        --src-repo=build/repo "$T/site/repo" "$ref" > /dev/null
    flatpak build-update-repo --gpg-homedir="$GNUPGHOME" --gpg-sign="$by" "$T/site/repo" > /dev/null
}
mkdir "$T/site"; ostree --repo="$T/site/repo" init --mode=archive
offer test
export PAGE=http://127.0.0.1:$port
cp VERSION "$T/site/version.txt"
export FLATPAK_USER_DIR=$T/flatpak
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$T/site" > /dev/null 2>&1 & web=$!
sleep 1
flatpak remote-add --user --gpg-import="$T/test.gpg" strembloom "http://127.0.0.1:$port/repo"
flatpak install --user --noninteractive strembloom $id > /dev/null
flatpak info --user -c $id > "$T/old"
sleep 1; offer test
echo "${NEWEST:-99.0.10}" > "$T/site/version.txt"

cat > "$T/click.py" <<'P'
import ctypes as c, sys, time
x = c.CDLL("libX11.so.6"); t = c.CDLL("libXtst.so.6"); x.XOpenDisplay.restype = c.c_void_p; x.XSync.argtypes = [c.c_void_p, c.c_int]
t.XTestFakeMotionEvent.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_ulong]; t.XTestFakeButtonEvent.argtypes = [c.c_void_p, c.c_uint, c.c_int, c.c_ulong]
d = x.XOpenDisplay(None); t.XTestFakeMotionEvent(d, -1, int(sys.argv[1]), int(sys.argv[2]), 0); x.XSync(d, 0); time.sleep(.4)
for down in (1, 0): t.XTestFakeButtonEvent(d, 1, down, 0); x.XSync(d, 0); time.sleep(.1)
P
mkdir -p "$T/home/.config" "$T/c"
cat > "$T/in.sh" <<'I'
export DISPLAY=:88 HOSTPATH=$PATH
Xwayland :88 -geometry 1280x800 -ac > /dev/null 2>&1 &
/usr/lib/flatpak-portal --replace --no-idle-exit -v > "$T/portal.log" 2>&1 &
flatpak permission-set flatpak updates "$ID" yes   # the question Flatpak asks is answered beforehand
for _ in {1..20}; do [ -S /tmp/.X11-unix/X88 ] && break; sleep 0.3; done
flatpak run --user --nosocket=wayland --socket=x11 --env=GDK_BACKEND=x11 --env=RUST_LOG=warn --env=STREMBLOOM_PAGE="$PAGE" --env=HOME="$T/home" --filesystem="$T" --command=sh "$ID" \
    -c "export XDG_CONFIG_HOME=$T/home/.config XDG_DATA_HOME=$T/home/data GSETTINGS_BACKEND=keyfile; exec stremio" > "$T/app.log" 2>&1 &
app=$!
shot() { [ -z "$SHOTS" ] || DISPLAY= spectacle -b -n -f -o "$SHOTS/$1.png" 2>/dev/null; }
sleep 14; shot 1-button
python3 "$T/click.py" "${X:-1120}" "${Y:-20}"
for _ in {1..12}; do [ "$(flatpak info --user -c "$ID")" != "$(cat "$T/old")" ] && break; sleep 1; done
sleep 1; shot 2-after
[ "$(flatpak info --user -c "$ID")" != "$(cat "$T/old")" ] && echo "ok    the newer version is installed" || echo "WRONG still the old version"
kill -0 $app && echo "ok    the app kept running" || echo "WRONG the app stopped"
python3 "$T/click.py" "${X:-1120}" "${Y:-20}"; sleep 3
kill -0 $app 2>/dev/null && echo "WRONG a second click did not close it" || echo "ok    a second click closes it"
I
XDG_RUNTIME_DIR=$run XDG_CONFIG_HOME=$T/c XDG_CACHE_HOME=$T/k XDG_DATA_HOME=$T/d KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    timeout -k 2 46 dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sgu --exit-with-session "bash $T/in.sh" 2> /dev/null || true
sed 's/\x1b\[[0-9;]*m//g' "$T/app.log" | grep -iE 'update|panicked' || true
[ -z "$SHOTS" ] || cp "$T/portal.log" "$T/app.log" "$SHOTS/"

echo "== something signed with another key is refused"
key other; offer other
before=$(flatpak info --user -c $id); flatpak update --user --noninteractive $id > "$T/refused.txt" 2>&1 || true
if [ "$(flatpak info --user -c $id)" = "$before" ] && grep -qiE 'signature|gpg|public key|remote fetch error' "$T/refused.txt"; then echo "ok    refused"; else echo "WRONG"; cat "$T/refused.txt"; fi
