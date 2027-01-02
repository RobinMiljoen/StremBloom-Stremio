#!/usr/bin/env bash
# "Open in SyncBloom", the whole way on an invisible screen: right-clicks a source of a free film in Stremio's own page,
# clicks our item, looks if SyncBloom opens that film in a private room, and if Stremio hears that it started and was watched. Not logged in. Look at the pictures too.
# It has its own Flatpak folder, network and settings: your own StremBloom and SyncBloom are not touched and may be open.
# Needs scripts/build.sh first, KDE, Xwayland, libXtst, pasta, mpv, and the GNOME 50 runtime for the whole system.
# Use: tests/open-in.sh <SyncBloom's folder> <folder for pictures>
#      WORD=kinomate tests/open-in.sh ...   as if the other app is still Kinomate 0.7, its old name
set -euo pipefail
cd "$(dirname "$0")/.."
SYNCBLOOM=$(realpath "${1:?the folder of SyncBloom}"); mkdir -p "${2:?folder for pictures}"
export WORD=${WORD:-syncbloom}; export SYNCBLOOM SHOTS T ID=io.github.robinmiljoen.StremGlow; SHOTS=$(realpath "$2"); T=$(mktemp -d)
run=$(mktemp -d "/run/user/$(id -u)/sg-open.XXXX")
clean() {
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
mkdir -p "$T/home/.config" "$T/c" "$T/d/applications" "$T/kino/.config"
printf '[server_data]\nhost = 127.0.0.1\nport = 18997\n[client_settings]\nname = tester\nroom = room\nforceguiprompt = False\nplayerpath = /usr/bin/mpv\n[general]\nlanguage = en\ncheckforupdatesautomatically = False\n' > "$T/kino/.config/syncbloom.ini"
cat > "$T/syncbloom" <<'K'
#!/bin/bash
printf '%s\n' "$@" >> "$T/asked"
exec env DISPLAY=:88 HOME="$T/kino" XDG_CONFIG_HOME="$T/kino/.config" QT_QPA_PLATFORM=xcb python3 "$SYNCBLOOM/syncplayClient.py" "$@" >> "$T/syncbloom.log" 2>&1
K
chmod +x "$T/syncbloom"
printf '[Desktop Entry]\nType=Application\nName=SyncBloom\nExec=%s %%u\nMimeType=x-scheme-handler/%s;\n' "$T/syncbloom" "$WORD" > "$T/d/applications/syncbloom.desktop"
update-desktop-database "$T/d/applications"
cat > "$T/x.py" <<'P'
import ctypes as c, sys, time
x = c.CDLL("libX11.so.6"); t = c.CDLL("libXtst.so.6"); x.XOpenDisplay.restype = c.c_void_p; x.XSync.argtypes = [c.c_void_p, c.c_int]
t.XTestFakeMotionEvent.argtypes = [c.c_void_p, c.c_int, c.c_int, c.c_int, c.c_ulong]
t.XTestFakeButtonEvent.argtypes = [c.c_void_p, c.c_uint, c.c_int, c.c_ulong]
d = x.XOpenDisplay(None); button = int(sys.argv[3])
t.XTestFakeMotionEvent(d, -1, int(sys.argv[1]), int(sys.argv[2]), 0); x.XSync(d, 0); time.sleep(.4)
t.XTestFakeKeyEvent.argtypes = [c.c_void_p, c.c_uint, c.c_int, c.c_ulong]
if button == 0:  # A click on the video, and the space bar
    for down in (1, 0): t.XTestFakeButtonEvent(d, 1, down, 0); x.XSync(d, 0); time.sleep(.1)
    for down in (1, 0): t.XTestFakeKeyEvent(d, 65, down, 0); x.XSync(d, 0); time.sleep(.1)
    sys.exit()
for down in (1, 0): t.XTestFakeButtonEvent(d, button, down, 0); x.XSync(d, 0); time.sleep(.1)
P
cat > "$T/in.sh" <<'I'
export DISPLAY=:88
Xwayland :88 -geometry 1280x800 -ac > /dev/null 2>&1 &
for _ in {1..20}; do [ -S /tmp/.X11-unix/X88 ] && break; sleep 0.3; done
python3 "$SYNCBLOOM/syncplayServer.py" --port 18997 --ipv4-only > /dev/null 2>&1 &
(sleep 3; exec python3 "$SYNCBLOOM/tests/friend.py" 18997 room "$T/friend.log" friend < <(sleep 115)) > "$T/friend.out" 2>&1 &
flatpak run --user --nosocket=wayland --socket=x11 --env=GDK_BACKEND=x11 --env=RUST_LOG=warn --env=HOME="$T/home" --filesystem="$T" --command=sh "$ID" \
    -c "export XDG_CONFIG_HOME=$T/home/.config XDG_DATA_HOME=$T/home/data GSETTINGS_BACKEND=keyfile; exec stremio --url 'http://127.0.0.1:11470/proxy/d=https%3A%2F%2Fweb.stremio.com/#/detail/movie/tt0063350/tt0063350'" > "$T/app.log" 2>&1 &
shot() { DISPLAY='' spectacle -b -n -f -o "$SHOTS/$1.png" 2>/dev/null; }
sleep 15; shot 1-page
python3 "$T/x.py" ${SOURCE:-900 380} 3; sleep 2; shot 2-menu
python3 "$T/x.py" ${ITEM:-900 525} 1
for _ in {1..20}; do [ -s "$T/asked" ] && break; sleep 0.5; done
sleep 14; shot 3-start; python3 "$T/x.py" ${JOIN:-165 168} 1
# It plays without a question: SyncBloom asks StremBloom over the socket if this link was clicked there
for _ in {1..30}; do grep -q '"tester": {.*"file": {"name"' "$T/friend.log" && break; sleep 1; done
sleep 2; python3 "$T/x.py" ${VIDEO:-530 450} 0
# SyncBloom tells by itself that the film started, after 5 seconds of playing
cat > "$T/state.py" <<'W'
import glob, json, os, sqlite3
state = None
for db in glob.glob(os.environ["T"] + "/home/data/**/localstorage.sqlite3", recursive=True):
    row = sqlite3.connect(db).execute("select value from ItemTable where key = 'library_recent'").fetchone()
    if row:
        text = row[0].decode("utf-16-le") if isinstance(row[0], bytes) else row[0]
        state = json.loads(text)["items"].get("tt0063350", {}).get("state")
print(json.dumps(state and {key: state[key] for key in ("timeOffset", "duration", "timesWatched")}))
W
for _ in {1..25}; do python3 "$T/state.py" > "$T/started" 2>&1; grep -q '"timeOffset": [1-9]' "$T/started" && break; sleep 1; done
shot 4-syncbloom
# What SyncBloom sends when a video is finished (syncplay/watched.py there)
python3 - > "$T/watched" 2>&1 <<'W'
import json, os, socket, urllib.parse
link = urllib.parse.parse_qs(urllib.parse.urlsplit(open(os.environ["T"] + "/asked").readline().strip()).query)["link"][0]
kind, meta, video = map(urllib.parse.unquote, urllib.parse.parse_qs(urllib.parse.urlsplit(link).query)["stremio"][0].split("/"))
s = socket.socket(socket.AF_UNIX); s.settimeout(40); s.connect(f"{os.environ['XDG_RUNTIME_DIR']}/app/{os.environ['ID']}/watched")
s.sendall(json.dumps(dict(id="test", type=kind, meta=meta, video=video, link=link, time=5400000, duration=5700000, played=5400000, finished=True)).encode() + b"\n")
print(kind, meta, video, s.recv(20).decode().strip())
W
shot 5-watched
# Yes is said once for a click, and never for another link
python3 - > "$T/again" 2>&1 <<'W'
import json, os, socket, urllib.parse
link = urllib.parse.parse_qs(urllib.parse.urlsplit(open(os.environ["T"] + "/asked").readline().strip()).query)["link"][0]
for question in (link, link + "&x=1", "http://127.0.0.1:11470/" + "a" * 40 + "/0", ""):
    s = socket.socket(socket.AF_UNIX); s.settimeout(5); s.connect(f"{os.environ['XDG_RUNTIME_DIR']}/app/{os.environ['ID']}/watched")
    s.sendall(json.dumps({"opened": question}).encode() + b"\n"); print(s.recv(20).decode().strip(), end=" ")
W
sleep 1
I
XDG_RUNTIME_DIR=$run XDG_CONFIG_HOME=$T/c XDG_CACHE_HOME=$T/k XDG_DATA_HOME=$T/d KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    timeout -k 2 110 pasta --config-net -t none -u none -T none -U none -q -- dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sgo --exit-with-session "bash $T/in.sh" 2> "$T/screen.log" || true
sed 's/\x1b\[[0-9;]*m//g' "$T/app.log" | grep -iE 'panicked|Invalid|Failed|Refused|TypeError' | sort | uniq -c | cut -c1-220 | head -10 || true
if [ "$(grep -cE '^'"$WORD"'://play\?link=http%3A%2F%2F127\.0\.0\.1%3A11470%2F[0-9a-f]{40}%2F[0-9]+' "$T/asked")" = 1 ]; then echo "ok    Linux started SyncBloom with the link"; else echo "WRONG no link"; cat "$T/asked"; exit 1; fi
link=$(grep -oE '[0-9a-f]{40}%2F[0-9]+' "$T/asked" | head -1 | sed 's/%2F/\//')
if grep '"tester": {.*"file": {' "$T/friend.log" | grep -q "11470/$link"; then echo "ok    a friend in the room sees that SyncBloom opened it"; else echo "WRONG SyncBloom did not open it"; for f in friend.log friend.out syncbloom.log; do echo "$f:"; tail -n 6 "$T/$f" | cut -c1-400; done; exit 1; fi
if [ "$(cat "$T/again")" = "no no no no " ]; then echo "ok    without a question, and only for the link that was clicked, once"; else echo "WRONG $(cat "$T/again")"; exit 1; fi
if grep -q '"timeOffset": [1-9].*"timesWatched": 0' "$T/started"; then echo "ok    a few seconds after the start it is in Continue Watching: $(cat "$T/started")"; else echo "WRONG not in Continue Watching after the start: $(cat "$T/started")"; tail -n 6 "$T/syncbloom.log" | cut -c1-400; exit 1; fi
if [ "$(cat "$T/watched")" = "movie tt0063350 tt0063350 ok" ]; then echo "ok    the link says which film it is, and Stremio hears that it is finished"; else echo "WRONG $(cat "$T/watched")"; exit 1; fi
db=$(find "$T/home/data" -name localstorage.sqlite3 | head -1)
if python3 - "$db" <<'W'; then echo "ok    it is watched in Stremio"; else echo "WRONG not watched in Stremio"; exit 1; fi
import json, sqlite3, sys
library, = sqlite3.connect(sys.argv[1]).execute("select value from ItemTable where key = 'library_recent'").fetchone()
state = json.loads(library.decode("utf-16-le") if isinstance(library, bytes) else library)["items"]["tt0063350"]["state"]
sys.exit(state["timesWatched"] != 1 or state["timeOffset"] != 0)
W
if grep -q Traceback "$T/syncbloom.log"; then echo "WRONG"; cat "$T/syncbloom.log"; exit 1; fi
