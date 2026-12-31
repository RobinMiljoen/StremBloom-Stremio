#!/usr/bin/env bash
# Makes windows/strembloom.ico and windows/splash.png from icon/strembloom.svg. Needs rsvg-convert and python3.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -r "$work"' EXIT
sizes=(16 20 24 32 40 48 64 128 256)
for size in "${sizes[@]}"; do rsvg-convert -w "$size" -h "$size" icon/strembloom.svg > "$work/$size.png"; done
rsvg-convert -w 300 -h 300 icon/strembloom.svg > windows/splash.png
python3 - "$work" "${sizes[@]}" <<'P'
import struct, sys
from pathlib import Path
work, sizes = Path(sys.argv[1]), [int(size) for size in sys.argv[2:]]
pictures = [(work / f"{size}.png").read_bytes() for size in sizes]
place = 6 + 16 * len(sizes)
head = struct.pack("<HHH", 0, 1, len(sizes))
for size, picture in zip(sizes, pictures):
    head += struct.pack("<BBBBHHII", size % 256, size % 256, 0, 0, 1, 32, len(picture), place)
    place += len(picture)
Path("windows/strembloom.ico").write_bytes(head + b"".join(pictures))
P
