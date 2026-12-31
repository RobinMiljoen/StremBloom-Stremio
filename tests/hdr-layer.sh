#!/bin/bash
# Plays two test clips in io.github.robinmiljoen.StremGlow on an invisible KDE screen, apart from the real desktop.
# Use: tests/hdr-layer.sh name hdr|sdr pq|normal [extra flatpak arguments]
#   pq: mpv is told to send HDR, because the invisible screen has none itself.
# Good: "app exit 0", all six /say steps (with "time goes on"), and with pq: set_primaries_named(6) and set_tf_named(11).
# Pictures and logs: build/hdrtest/<name>. Needs KDE (kwin_wayland, spectacle), ffmpeg and python3.
R=$(cd "$(dirname "$0")/.." && pwd) || exit 1
# This test empties its own folder, so no spaces or odd characters in its path.
case "$R" in *[!A-Za-z0-9/._-]*) echo "Put StremBloom in a folder without spaces or special characters for this test."; exit 1 ;; esac
[[ $1 =~ ^[A-Za-z0-9]+$ && $2 =~ ^(hdr|sdr)$ && $3 =~ ^(pq|normal)$ ]] || { echo "Use: tests/hdr-layer.sh name hdr|sdr pq|normal"; exit 1; }
T=$R/build/hdrtest; mkdir -p $T; cp $R/tests/hdr-page.html $T/page.html
[ -f $T/sdr.mkv ] || ffmpeg -v error -f lavfi -i testsrc2=s=1280x720:r=24:d=4 -c:v libx264 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 $T/sdr.mkv
[ -f $T/hdr.mkv ] || ffmpeg -v error -f lavfi -i testsrc2=s=1280x720:r=24:d=4 -c:v libx265 -x265-params log-level=error:colorprim=bt2020:transfer=smpte2084:colormatrix=bt2020nc -pix_fmt yuv420p10le -color_primaries bt2020 -color_trc smpte2084 -colorspace bt2020nc $T/hdr.mkv
N=$1; CLIP=$2; MODE=$3; shift 3; O=$T/$N; rm -rf $O; mkdir -p $O/config $O/cache $O/home/.config/mpv
RUN=$(mktemp -d "/run/user/$(id -u)/sg-test.XXXX") || exit 1
export XDG_RUNTIME_DIR=$RUN XDG_CONFIG_HOME=$O/config XDG_CACHE_HOME=$O/cache XDG_DATA_HOME=$O/data FLATPAK_USER_DIR=$HOME/.local/share/flatpak KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
[ $MODE = pq ] && printf 'target-trc=pq\ntarget-prim=bt.2020\n' > $O/home/.config/mpv/mpv.conf
PORT=$((18000 + RANDOM % 900))
python3 -m http.server $PORT --bind 127.0.0.1 --directory $T > $O/http.log 2>&1 & H=$!
# KDE starts helpers for the invisible screen that outlive it: stop those with our own runtime folder.
stop_helpers() {
    for p in /proc/[0-9]*; do
        p=${p#/proc/}; [ $p = $$ ] && continue
        tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qxF "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" && kill $p 2>/dev/null
    done
}
trap 'kill $H; stop_helpers 2>/dev/null; sleep 1; fusermount3 -uz $XDG_RUNTIME_DIR/doc 2>/dev/null; rm -rf $XDG_RUNTIME_DIR' EXIT
cat > $O/in.sh <<I
( for s in 5 8 11 14; do sleep 3; [ \$s = 5 ] && sleep 2; spectacle -b -n -f -o $O/shot-\$s.png 2>/dev/null; done ) &
WAYLAND_DEBUG=1 timeout -k 2 26 flatpak run --user --env=RUST_LOG=debug --env=WAYLAND_DEBUG=1 --env=HOME=$O/home --filesystem=$T $* --command=sh io.github.robinmiljoen.StremGlow -c "export XDG_CONFIG_HOME=$O/home/.config GSETTINGS_BACKEND=keyfile; exec stremio --url 'http://127.0.0.1:$PORT/page.html?clip=$CLIP'" > $O/app.log 2>&1
echo "app exit \$?" > $O/exit
I
timeout -k 2 40 dbus-run-session kwin_wayland --virtual --width 1280 --height 800 --no-lockscreen --socket sg --exit-with-session "bash $O/in.sh" 2> $O/kwin.log
cat $O/exit; grep -oE '/say[^ ]*' $O/http.log | tr '\n' ' '; echo
grep -oE '(get_subsurface|place_below|set_tf_named|set_primaries_named|set_luminances)\(.*' $O/app.log | sed 's/#[0-9]*//g' | sort | uniq -c | head -14
sed 's/\x1b\[[0-9;]*m//g' $O/app.log | grep -vE '^\[[0-9:. ]+\] *\{' | grep -iE 'No HDR|panick| error|\[e\]|VO: |hardware dec|protocol error|video layer' | cut -c1-200 | sort | uniq -c | sort -rn | head -14; ls $O/*.png 2>/dev/null
