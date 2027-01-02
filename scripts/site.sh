#!/usr/bin/env bash
# Signs a build. Makes build/site, the place StremBloom updates from, with the newest version only,
# and build/signed/, the file people download. Who installs that gets updates from our own page.
# Use: GNUPGHOME=folder scripts/site.sh file.flatpak     The folder has our private key.
set -euo pipefail
cd "$(dirname "$0")/.."
file=$1
address=https://robinmiljoen.github.io/StremBloom-Stremio
id=io.github.robinmiljoen.StremGlow
key=$(gpg --show-keys --with-colons strembloom.gpg | awk -F: '/^fpr/{print $10; exit}')
sign=(--gpg-sign="$key" --gpg-homedir="${GNUPGHOME:?}")

rm -rf build/site build/signed
mkdir -p build/site build/signed
ostree --repo=build/site/repo init --mode=archive
flatpak build-import-bundle --no-update-summary "${sign[@]}" build/site/repo "$file"
flatpak build-update-repo --title=StremBloom --generate-static-deltas "${sign[@]}" build/site/repo
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo --repo-url="$address/repo" \
    --gpg-keys=strembloom.gpg build/site/repo "build/signed/$(basename "$file")" "$id"
cat > build/site/StremBloom.flatpakref <<R
[Flatpak Ref]
Title=StremBloom
Name=$id
Branch=master
Url=$address/repo
SuggestRemoteName=strembloom
Homepage=https://github.com/RobinMiljoen/StremBloom-Stremio
IsRuntime=false
GPGKey=$(base64 --wrap=0 strembloom.gpg)
RuntimeRepo=https://dl.flathub.org/repo/flathub.flatpakrepo
R
cp build/site/StremBloom.flatpakref build/signed/   # also in the release: GitHub counts downloads there, not on our page
cp VERSION build/site/version.txt   # the app reads this every time it opens
cat > build/site/index.html <<H
<!doctype html><meta charset="utf-8"><title>StremBloom</title>
<p>StremBloom updates come from here. <a href="https://github.com/RobinMiljoen/StremBloom-Stremio">About StremBloom</a></p>
H
