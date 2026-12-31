#!/usr/bin/env bash
# Opens the test Stremio with a line down the middle of the video:
# left = normal picture, right = the StremBloom glow. Real HDR video stays as it is.
# Use: scripts/compare.sh [nits]    how bright white may get on the right, standard 360
# HDR must be on for the screen. Close the other Stremio first.
set -euo pipefail
peak=${1:-360}
[[ $peak =~ ^[0-9]+$ ]] && ((peak >= 203 && peak <= 1000)) || { echo "Give a number from 203 to 1000."; exit 1; }
if flatpak ps --columns=application | grep -qE '^(com\.stremio\.Stremio|io\.github\.robinmiljoen\.StremBloom)'; then
    echo "A Stremio is still open. Close it first, also in the tray."
    exit 1
fi
log=$(cd "$(dirname "$0")/.." && pwd)/build/hdr-check.txt
mkdir -p "$(dirname "$log")"
echo "Close Stremio to stop. What goes to the screen is saved in $log"
flatpak run --user --env=WAYLAND_DEBUG=1 --env=RUST_LOG=info --env=STREMBLOOM_GLOW="$peak" --env=STREMBLOOM_SPLIT=1 \
    io.github.robinmiljoen.StremGlow 2>&1 |
    grep --line-buffered -E 'set_tf_named|set_primaries_named|VO: |No HDR' > "$log" || true
