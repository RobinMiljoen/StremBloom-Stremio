#!/usr/bin/env bash
# Builds a Stremio folder and installs it for this user as "io.github.robinmiljoen.StremGlow",
# next to the normal Stremio, which is not touched.
# Use: scripts/build.sh [folder]      (standard: the folder get-stremio.sh made)
# Needs, from Flathub: org.flatpak.Builder org.gnome.Sdk//50 org.gnome.Platform//50
#   org.freedesktop.Sdk.Extension.rust-stable//25.08 org.freedesktop.Platform.codecs-extra//25.08-extra
# Undo: flatpak uninstall --user io.github.robinmiljoen.StremGlow
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
{ read -r tag; read -r _; read -r server_sum; } < stremio-version.txt
dir=$(realpath "${1:-build/stremio-$tag}")
manifest=flatpak/com.stremio.Stremio.Devel.json
generator=$root/build/stremio-$tag/flatpak/flatpak-builder-tools/cargo/flatpak-cargo-generator.py

if [ ! -x build/hostvenv/bin/python ]; then
    python3 -m venv build/hostvenv
    build/hostvenv/bin/pip --quiet install aiohttp==3.14.5 toml==0.10.2
fi
cd "$dir"
cp "$root/shaders/anime-glow.glsl" data/
cp "$root/icon/strembloom.svg" data/
"$root/build/hostvenv/bin/python" "$generator" Cargo.lock -o flatpak/cargo-sources.json 2> "$root/build/cargo-sources.log"

version=$(sed -n '/package.metadata.server/,$p' Cargo.toml | grep -m1 '^version' | cut -d'"' -f2)
url=https://dl.strem.io/server/$version/desktop/server.js
printf '%s %s\n' "$url" "$server_sum" > data/stremio-server.txt
printf 's/@VERSION@/%s/;s/@DATE@/%s/\n' "$(cat "$root/VERSION")" "$(date -I)" > data/strembloom-version.sed
cp "$root/VERSION" data/strembloom-version.txt
cp "$root/CHANGELOG.md" data/strembloom-changelog.md

flatpak run org.flatpak.Builder --user --install --force-clean --ccache --disable-rofiles-fuse \
    --state-dir="$root/build/flatpak-state" --repo="$root/build/repo" "$root/build/flatpak-app" "$manifest"
