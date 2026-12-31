#!/usr/bin/env bash
# Starts the installed StremBloom like on a new PC, and checks that it runs. Needs a Wayland screen, invisible is fine.
# Use: tests/smoke.sh     Do not use it on a PC where you use StremBloom: it wants an app without saved data.
set -euo pipefail
id=io.github.robinmiljoen.StremGlow
data=$HOME/.var/app/$id
[ ! -e "$data" ] || { echo "$data exists already, stopped."; exit 1; }
if curl -s -o /dev/null --max-time 2 http://127.0.0.1:11470/settings; then echo "Another Stremio is open, stopped."; exit 1; fi
log=$(mktemp -d)
stop() { flatpak kill "$id" 2>/dev/null || true; sleep 2; }
trap stop EXIT

echo "1. No internet at the first start: it says so, and leaves nothing behind"
timeout 12 flatpak run --user --unshare=network "$id" > "$log/offline.txt" 2>&1 || true
stop
grep -q "could not be downloaded from Stremio" "$log/offline.txt" || { cat "$log/offline.txt"; exit 1; }
[ -z "$(ls "$data/data/stremio-server")" ] || { echo "Left a broken file"; exit 1; }

echo "2. With internet: Stremio's server is downloaded and answers"
flatpak run --user "$id" > "$log/online.txt" 2>&1 &
app=$!
for _ in {1..60}; do
    if curl -s -o /dev/null --max-time 2 http://127.0.0.1:11470/settings; then ok=1; break; fi
    sleep 1
done
[ "${ok:-}" ] || { echo "The server does not answer"; cat "$log/online.txt"; exit 1; }
sleep 10
kill -0 "$app" || { echo "The app stopped by itself"; cat "$log/online.txt"; exit 1; }
if grep -i "panicked" "$log/online.txt"; then exit 1; fi

echo "3. The video codecs are there"
flatpak run --user --command=sh "$id" -c 'ls /app/lib/codecs-extra/lib/libavcodec.so* /usr/lib/x86_64-linux-gnu/codecs-extra/lib/libavcodec.so* 2>/dev/null | grep -q .' || { echo "No codecs"; exit 1; }
echo "All good"
