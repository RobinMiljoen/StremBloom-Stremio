#!/usr/bin/env bash
# Plays a clip in Stremio's own page and player, from the internet, without an account, on an invisible screen.
# Good: "playing", a time that goes on, a length of 20 s. Close StremBloom first.
# Use: tests/player.sh [picture.png]
set -euo pipefail
id=io.github.robinmiljoen.StremGlow
if curl -s -o /dev/null --max-time 2 http://127.0.0.1:11470/settings; then echo "A Stremio is open, stopped."; exit 1; fi
export T ID=$id SHOT=${1:-}; T=$(mktemp -d)
run=$(mktemp -d "/run/user/$(id -u)/sg-play.XXXX")
port=$((20000 + RANDOM % 900))
ffmpeg -v error -f lavfi -i testsrc2=s=1280x720:r=24:d=20 -f lavfi -i anullsrc -t 20 -c:v libx264 -pix_fmt yuv420p -c:a aac "$T/clip.mkv"
python3 -m http.server "$port" --bind 127.0.0.1 --directory "$T" > /dev/null 2>&1 & web=$!
clean() {
    kill "$web" || true
    for p in /proc/[0-9]*; do
        p=${p#/proc/}; [ "$p" = $$ ] && continue
        if tr '\0' '\n' < "/proc/$p/environ" 2>/dev/null | grep -qxF "XDG_RUNTIME_DIR=$run"; then kill "$p" || true; fi
    done 2>/dev/null
    sleep 1; fusermount3 -uz "$run/doc" 2>/dev/null || true
    rm -rf "${run:?}" "${T:?}"
}
trap clean EXIT
stream=$(python3 -c "import base64,json,sys,urllib.parse,zlib; print(urllib.parse.quote(base64.b64encode(zlib.compress(json.dumps({'url': sys.argv[1]}).encode())).decode(), safe=''))" "http://127.0.0.1:$port/clip.mkv")
export URL="http://127.0.0.1:11470/proxy/d=https%3A%2F%2Fweb.stremio.com/#/player/$stream"
mkdir -p "$T/home" "$T/c"
cat > "$T/in.sh" <<'I'
flatpak run --user --env=HOME="$T/home" --env=RUST_LOG=debug --filesystem="$T" --command=sh $ID \
    -c "export XDG_CONFIG_HOME=$T/home/.config XDG_DATA_HOME=$T/home/data XDG_CACHE_HOME=$T/home/cache GSETTINGS_BACKEND=keyfile; exec stremio --url '$URL'" > "$T/app.log" 2>&1 &
get() { gdbus call --session --dest org.mpris.MediaPlayer2.Stremio --object-path /org/mpris/MediaPlayer2 --method org.freedesktop.DBus.Properties.Get org.mpris.MediaPlayer2.Player "$1" 2>/dev/null || true; }
for _ in {1..28}; do case "$(get PlaybackStatus)" in *Playing*) echo playing; break ;; esac; sleep 1; done
sleep 1; a=$(get Position); sleep 2; b=$(get Position); echo "time: $a, later $b"; get Metadata | grep -o "mpris:length[^,}]*" || echo "NO LENGTH"
[ -z "$SHOT" ] || spectacle -b -n -f -o "$SHOT"
I
FLATPAK_USER_DIR=${FLATPAK_USER_DIR:-$HOME/.local/share/flatpak} XDG_RUNTIME_DIR=$run XDG_CONFIG_HOME=$T/c XDG_CACHE_HOME=$T/k XDG_DATA_HOME=$T/d KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1 \
    timeout -k 2 45 dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sgp --exit-with-session "bash $T/in.sh" 2> /dev/null || true
sed 's/\x1b\[[0-9;]*m//g' "$T/app.log" | grep -iE 'panicked|Unsupported|Invalid|TypeError' | sort | uniq -c | head -8 || true
