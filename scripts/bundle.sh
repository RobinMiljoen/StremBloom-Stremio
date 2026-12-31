#!/usr/bin/env bash
# Puts the last build in one file: build/StremBloom-<version>.flatpak, not signed and without updates.
# Use: scripts/bundle.sh, after scripts/build.sh. For the file people download, scripts/site.sh comes after this.
set -euo pipefail
cd "$(dirname "$0")/.."
file=build/StremBloom-$(cat VERSION).flatpak
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo build/repo "$file" io.github.robinmiljoen.StremGlow
ls -lh "$file"
