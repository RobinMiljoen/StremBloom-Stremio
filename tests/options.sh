#!/bin/bash
# Test Stremio on an invisible screen with its own settings, and change the options while a video is open,
# from the menu (compare on and off, glow on and off) and from the settings.
# Good: after each "==" line mpv gets the new settings, and the pictures show the Preferences window.
R=$(cd "$(dirname "$0")/.." && pwd) || exit 1
# This test empties its own folder, so no spaces or odd characters in its path.
case "$R" in *[!A-Za-z0-9/._-]*) echo "Put StremBloom in a folder without spaces or special characters for this test."; exit 1 ;; esac
O=$R/build/opttest; rm -rf $O; mkdir -p $O/home; cp $R/tests/hdr-page.html $O/page.html
ffmpeg -v error -f lavfi -i testsrc2=s=1280x720:r=24:d=30 -c:v libx264 -pix_fmt yuv420p -color_primaries bt709 -color_trc bt709 -colorspace bt709 $O/sdr.mkv
sed -i "s/at(6,.*//;s/at(9,.*//;s/at(11,.*//;s/at(14,/at(24,/" $O/page.html
RUN=$(mktemp -d "/run/user/$(id -u)/sg-opt.XXXX") || exit 1
export XDG_RUNTIME_DIR=$RUN XDG_CONFIG_HOME=$O/c XDG_CACHE_HOME=$O/k XDG_DATA_HOME=$O/d FLATPAK_USER_DIR=$HOME/.local/share/flatpak KWIN_SCREENSHOT_NO_PERMISSION_CHECKS=1
export PORT=$((19000 + RANDOM % 900))
python3 -m http.server $PORT --bind 127.0.0.1 --directory $O > $O/http.log 2>&1 & H=$!
cat > $O/in.sh <<'I'
A=io.github.robinmiljoen.StremGlow
timeout -k 2 31 flatpak run --user --env=RUST_LOG=debug --env=HOME=$O/home --command=sh --filesystem=$O $A -c "export XDG_CONFIG_HOME=$O/home/.config GSETTINGS_BACKEND=keyfile; exec stremio --url 'http://127.0.0.1:$PORT/page.html?clip=sdr'" >> $O/app.log 2>&1 & 
sleep 6; echo "== start" >> $O/app.log
K=$O/home/.config/glib-2.0/settings/keyfile
put(){ mkdir -p $(dirname $K); echo "== $*" >> $O/app.log; printf "[com/stremio/stremio]\n$(printf '%s\\n' "$@")" > $K.new; mv $K.new $K; sleep 2; }
gdbus call --session --dest $A --object-path /io/github/robinmiljoen/StremGlow --method org.gtk.Actions.Activate show-preferences '[]' '{}' >> $O/app.log 2>&1
sleep 2; spectacle -b -n -f -o $O/off.png
act(){ echo "== menu: $1" >> $O/app.log; gdbus call --session --dest $A --object-path /io/github/robinmiljoen/StremGlow --method org.gtk.Actions.Activate $1 '[]' '{}' > /dev/null 2>> $O/app.log; sleep 1; }
act glow-compare; act glow-compare; act glow; act glow
put glow=true
put glow=true glow-peak=500 glow-compare=true
spectacle -b -n -f -o $O/on.png
put glow=true static-cleaning=0 sky-smoothing=0
put glow=false
wait
I
export O; timeout -k 2 45 dbus-run-session kwin_wayland --virtual --width 1280 --height 900 --no-lockscreen --socket sgo --exit-with-session "bash $O/in.sh" 2>/dev/null
kill $H || echo 'WRONG: the web server of this test did not run'; for p in /proc/[0-9]*; do p=${p#/proc/}; [ $p = $$ ] && continue; tr '\0' '\n' < /proc/$p/environ 2>/dev/null | grep -qxF "XDG_RUNTIME_DIR=$XDG_RUNTIME_DIR" && kill $p; done 2>/dev/null
sleep 1; fusermount3 -uz $XDG_RUNTIME_DIR/doc 2>/dev/null; rm -rf $XDG_RUNTIME_DIR
sed 's/\x1b\[[0-9;]*m//g' $O/app.log | grep -E '^== |property: (glsl|target-trc|deband=)|CRITICAL|panick|Error:' | grep -v a11y | cut -c1-150; ls $O/*.png
