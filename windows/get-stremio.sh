#!/usr/bin/env bash
# Downloads the Stremio for Windows named in windows/stremio-version.txt to build/windows, and puts our changes on it.
# Line 1 the tag, line 2 the commit it must be. Works in Git Bash too.
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
{ read -r tag; read -r commit; } < windows/stremio-version.txt
dir=$root/build/windows

if [ -e "$dir" ]; then
    echo "Already there: $dir. Move or remove it first; nothing was changed." >&2
    exit 1
fi

# Not the history and not the files for ARM: together more than 500 MB.
git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" --filter=blob:none --no-checkout \
    -c core.autocrlf=false https://github.com/Stremio/stremio-shell-ng "$dir"
found=$(git -C "$dir" rev-parse HEAD)
if [ "$found" != "$commit" ]; then
    echo "Stremio $tag is commit $found, expected $commit. Stopped." >&2
    exit 1
fi
git -C "$dir" sparse-checkout set --no-cone '/*' '!/bin-arm64/' '!/mpv-arm64/' '!/libmpv-2_arm64.zip'
git -C "$dir" -c advice.detachedHead=false checkout --quiet "$tag"

shopt -s nullglob
for patch in windows/patches/*.patch; do
    git -C "$dir" apply --index --whitespace=nowarn "$root/$patch" || { echo "Does not fit Stremio $tag: $patch" >&2; exit 1; }
done

# The same scripts for Stremio's page as on Linux, straight from those patches.
ours=$dir/src/stremio_app/strembloom
for name in settings:0007-find-settings open_in:0008-open-in-syncbloom; do
    git -C "$dir" apply --whitespace=nowarn --include="src/app/ipc/${name%%:*}.js" "$root/patches/${name#*:}.patch"
    mv "$dir/src/app/ipc/${name%%:*}.js" "$ours/"
done
rmdir "$dir/src/app/ipc" "$dir/src/app"
cp VERSION "$dir/strembloom-version.txt"
cp shaders/anime-glow.glsl "$dir/"
cp windows/strembloom.ico "$dir/images/stremio.ico"
cp windows/splash.png "$dir/images/stremio.png"
echo "Stremio $tag for Windows is in $dir, with our changes."
