#!/usr/bin/env bash
# Downloads the Stremio version named in stremio-version.txt and puts our patches on it.
# stremio-version.txt: line 1 the tag, line 2 the commit it must be,
# line 3 the sha256 of Stremio's server.js (used by build.sh).
set -euo pipefail
cd "$(dirname "$0")/.."
root=$PWD
{ read -r tag; read -r commit; } < stremio-version.txt
dir=$root/build/stremio-$tag

if [ -e "$dir" ]; then
    echo "Already there: $dir. Move or remove it first; nothing was changed." >&2
    exit 1
fi

git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" https://github.com/Stremio/stremio-linux-shell "$dir"
found=$(git -C "$dir" rev-parse HEAD)
if [ "$found" != "$commit" ]; then
    echo "Stremio $tag is commit $found, expected $commit. Stopped." >&2
    exit 1
fi
git -C "$dir" submodule --quiet update --init --recursive --depth 1

shopt -s nullglob
count=0
for patch in "$root"/patches/*.patch; do
    git -C "$dir" apply --index --whitespace=nowarn "$patch" || { echo "Does not fit Stremio $tag: $patch" >&2; exit 1; }
    count=$((count + 1))
done
echo "Stremio $tag is in $dir, with $count of our patches."
