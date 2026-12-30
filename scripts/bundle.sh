#!/usr/bin/env bash
# Makes the file people can download, from the last build: build/StremGlow-<version>.flatpak
# Use: scripts/bundle.sh, after scripts/build.sh. The version is in VERSION.
set -euo pipefail
cd "$(dirname "$0")/.."
file=build/StremGlow-$(cat VERSION).flatpak
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo build/repo "$file" io.github.robinmiljoen.StremGlow
ls -lh "$file"
