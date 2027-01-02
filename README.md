<h1><picture><source media="(prefers-color-scheme: dark)" srcset="icon/title-dark.png"><img src="icon/title-light.png" width="430" alt="StremBloom"></picture></h1>

For Linux and Windows. HDR for the official [Stremio for Linux](https://github.com/Stremio/stremio-linux-shell), and a glow for [Stremio for Linux](https://github.com/Stremio/stremio-linux-shell) and [for Windows](https://github.com/Stremio/stremio-shell-ng) that makes normal video, such as most anime, look good on an HDR screen.

It is a small set of changes on top of Stremio. It stays the Stremio you know, with your own account and add-ons, and it installs next to your normal Stremio, with the same rights on your PC.

> **Early test version.** Tried on one PC: KDE Plasma on Wayland, an AMD card and an OLED screen. Normal video with the glow was watched on it. A real HDR film and hiding to the tray were not tested yet. **The Windows version is newer still:** GitHub clicks through it on a Windows computer before every release, but nobody has seen its glow on a real HDR screen yet.

**Not made by Stremio, and not connected to them.** The name and logo of Stremio are theirs. Our icon is their logo in other colours, to show what StremBloom is built on.

## What it does
- **HDR films and series** go to the screen as real HDR, inside Stremio. (On Windows, Stremio does that by itself.)
- **The glow** is for video that was never made in HDR. Bright parts get brighter than normal white, dark parts stay as they are. It is an effect (inverse tone mapping): it guesses, and it cannot bring back detail that is not in the video. It switches itself off for real HDR video.
- **Static** (small dots from compression) is taken out a little while the glow is on.

- **Open in SyncBloom:** right-click a source to watch it together with friends in [SyncBloom](https://github.com/RobinMiljoen/SyncBloom-Syncplay). Only there if SyncBloom is on your PC, in a version that can do this.
- **What you watch in SyncBloom counts in Stremio** (SyncBloom 0.9 or newer): how far you were, watched, and the next episode in Continue Watching. Add-ons that keep a list, such as animeo for AniList, hear it as soon as the episode starts. Open the video with Open in SyncBloom, because a copied link does not say which episode it is.

## Windows
You need Windows 10 (version 1809 or newer) or 11, a normal 64-bit PC, and for the glow a screen with HDR **switched on** in Windows (Win+Alt+B).
1. Download `StremBloom-Setup.exe` from the [newest release](https://github.com/RobinMiljoen/StremBloom-Stremio/releases/latest) and open it. Windows may warn, because the file is not signed: click **More info**, then **Run anyway**. It needs no administrator, but it does need internet: Stremio's streaming server comes from Stremio itself, and is checked.
2. Start **StremBloom** and log in. Your add-ons come with your account. The normal Stremio stays as it is.
3. For the glow: click the gear, then **HDR and glow** under StremBloom. Or press **Ctrl+G**. It is also in the menu of the icon in the tray.

**Update:** Stremio's own message about a new version appears, and a click on it downloads StremBloom's new version from this page, installs it and opens it again. To know this, StremBloom reads one small file from our page on GitHub when it opens and twice a day.
**Remove it:** in Windows' Settings, under Apps. It asks if your login and options may go too.
**Not on Windows:** HDR on or off (Stremio decides that by your screen), Smooth skies (Stremio for Windows already does this a little), and What's new inside the app (the button opens the releases page).

The rest of this page is about Linux, except the options: those are the same.

## What you need
- Linux with KDE Plasma 6 on Wayland, and a screen with HDR **switched on** in the system settings. Other desktops are not tested. Without support for HDR colours, the video is shown the normal way.
- A normal 64-bit PC (x86_64), and `flatpak`.
- About 2 GB of free space, less if you already have other Flatpak apps.

## Install
1. Open a terminal and type:
   ```bash
   flatpak install --user https://github.com/RobinMiljoen/StremBloom-Stremio/releases/latest/download/StremBloom.flatpakref
   ```
2. Or download the `.flatpak` file from the [newest release](https://github.com/RobinMiljoen/StremBloom-Stremio/releases/latest) and type `flatpak install --user ./StremBloom-*.flatpak` in the folder with that file.
3. Close your normal Stremio, also in the tray, and start **StremBloom** from the app menu. The first start needs internet: it downloads the part that loads videos (7 MB) from Stremio itself, and checks that it is the right file.
4. Log in. Your add-ons come with your account.
5. For the glow: click the gear, then **HDR and glow** under StremBloom, and switch on **Glow for normal video**. Or press **Ctrl+G**. Everything is also in the menu with the three lines, in the title bar.
6. To see the difference: **Compare** in the same menu, or **Ctrl+Shift+G**, also in full screen. Left is the normal picture, right the glow.

**Update:** when there is a new version, a blue button **Update StremBloom** appears in the title bar when you open StremBloom. Nothing installs without your click. To know this, StremBloom reads one small file with the newest version number from our page on GitHub each time it opens. It sends nothing about you, but GitHub sees your internet address, like with any website. Discover and `flatpak update` can do it too. Your login and settings stay. **Do you have StremGlow,** the old name? That one can't find new versions any more. Remove it once without `--delete-data` (`flatpak uninstall --user io.github.robinmiljoen.StremGlow`) and install StremBloom: you stay logged in. The commands still say StremGlow, because your login belongs to that hidden name.

## The options
Click the gear, then **HDR and glow**. Or the three lines in the title bar, then Preferences. They change while you watch, except HDR and Fix a frozen page. The glow (Ctrl+G) and Compare (Ctrl+Shift+G) are in the menu too.

| Option | Standard | What it does |
|---|---|---|
| Fix a frozen page | off | For when you can scroll but not click. Turning off Power Save in your system settings can fix that too, try it first. With the switch, menus move at 60 pictures per second then, video stays the same. Needs a restart of StremBloom, also in the tray. Linux only |
| HDR | on | Off gives you the player of the normal Stremio. Needs a restart of Stremio |
| Glow for normal video | off | The glow. Only use it on a screen with HDR on |
| Glow strength | 360 | How bright white gets, in nits. 203 is no change. More than your screen can show has no use |
| Clean up static | 30 | Takes out small dots. Lower it if soft details disappear, 0 is off |
| Compare | off | A line down the middle: left without the glow, right with it. Also works with the glow off, and is off again at the next start |
| Smooth skies | 0 | Against stripes in plain areas. Takes soft details away. Also works without the glow |

## Remove it
```bash
flatpak uninstall --user --delete-data io.github.robinmiljoen.StremGlow
```
Your normal Stremio is not touched.

## If something is wrong
- **You can scroll, but not click (Linux):** turn off Power Save in your system settings. We saw this on a 280 Hz screen with Power Save on. Or keep it on, and use the switch: three lines in the title bar, Preferences, **Fix a frozen page**. Then quit StremBloom, also in the tray, and start it again.
- **The picture looks washed out or too bright:** check that HDR is on for your screen, or switch the glow off.
- **No picture:** start it with `flatpak run --user --env=STREMBLOOM_HDR=0 io.github.robinmiljoen.StremGlow`. That uses Stremio's normal player.
- **You want to share a log:** read it first. A log made with `RUST_LOG` can hold links you watched and IP addresses. Without it, almost nothing is logged.
- **Videos do not load:** close your other Stremio, they share the part that loads videos.

## Found a bug, or have an idea?
Please tell us! [Open an issue](https://github.com/RobinMiljoen/StremBloom-Stremio/issues/new) for anything: a bug, a feature you miss, or something that could be easier or clearer. Small things are welcome too. You only need a free GitHub account.

For a bug, please write what you did, what happened, your version of StremBloom, and if you use Windows or Linux. If it is about the picture: also your graphics card and screen. Issues are public, so leave out personal things, such as your login and links you watched.

## For mpv and Syncplay
Copy `mpv/glow.conf` and `shaders/anime-glow.glsl` to `~/.config/mpv/glow/`, then:
```bash
mpv --include=~/.config/mpv/glow/glow.conf video.mkv
```
Ctrl+g switches the glow. In Syncplay, choose mpv as the player and give it the same `--include` argument.

## What is here
| Path | What it is |
|---|---|
| `stremio-version.txt` | The Stremio version we build on |
| `scripts/get-stremio.sh` | Downloads that version and puts our changes on it |
| `scripts/build.sh` | Builds it and installs it as `io.github.robinmiljoen.StremGlow` |
| `scripts/bundle.sh` | Puts the build in one file |
| `scripts/site.sh` | Signs it, and makes the page where updates come from |
| `strembloom.gpg` | The public half of the key that updates are signed with |
| `scripts/compare.sh` | Opens it with the glow and the line down the middle |
| `patches/` | The changes to Stremio and its mpv: `0001` HDR, glow and options, `0002` to `0005` fixes from others and a newer server, `0006` the update button, `0007` our item in Stremio's settings and What's new, `0008` Open in SyncBloom, `0009` no stripes in the title bar, those mean "test version", `0010` what was watched in SyncBloom, `0011` the switch Fix a frozen page, `0012` SyncBloom can ask if a link was clicked here |
| `windows/` | Everything for Windows: Stremio's version (`stremio-version.txt`), our changes (`patches/`), `get-stremio.sh`, `build.ps1`, the installer (`installer.iss`) and `test.py`, which uses the installed app |
| `icon/` | Stremio's logo, the same one in our colours, and the title above (`scripts/make-title.py`) |
| `shaders/anime-glow.glsl` | The glow |
| `mpv/glow.conf` | The glow for mpv itself |
| `scripts/test-*.py` | Measure the glow: brightness, colours, static, soft detail. They open no window |
| `tests/hdr-layer.sh`, `tests/options.sh` | Try the built app on an invisible KDE screen |
| `tests/open-in.sh` | Really clicks Open in SyncBloom, and looks if SyncBloom opens the video and if Stremio hears that it was watched |
| `tests/player.sh` | Plays a clip in Stremio's own page and player |
| `tests/update.sh` | Does a real update with the button |
| `tests/settings.sh` | Clicks our item in Stremio's settings and opens What's new |
| `tests/keys.sh` | Really presses Ctrl+G and Ctrl+Shift+G |
| `tests/smoke.sh` | Does a fresh install start? GitHub runs it before every release |
| `.github/workflows/release.yml` | Builds, signs, tests and makes the release and the update |
| `.github/workflows/windows.yml` | Builds and tests the Windows version, for `release.yml` and the branch `windows-test` |
| `.github/workflows/new-stremio.yml` | Looks every Monday for a new Stremio and opens an issue |
| `VERSION`, `CHANGELOG.md` | The number of StremBloom itself, and what is new |
| `docs/PLAN.md` | What was done, measured and is still open |

## Build it yourself
Needs `git`, `python3` (with `venv`) and about 9 GB of free space.
```bash
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user flathub org.flatpak.Builder org.gnome.Sdk//50 org.gnome.Platform//50 org.freedesktop.Sdk.Extension.rust-stable//25.08 org.freedesktop.Platform.codecs-extra//25.08-extra
git clone https://github.com/RobinMiljoen/StremBloom-Stremio
cd StremBloom
scripts/get-stremio.sh
scripts/build.sh
```
This installs it as well.

**On Windows:** with Git, Rust and Inno Setup 6, run `windows/get-stremio.sh` in Git Bash and then `windows/build.ps1` in PowerShell. That makes `build\StremBloom-Setup.exe`.

## Make a release
Put a new number in `VERSION` and a part with that number in `CHANGELOG.md`, and push to `main`. GitHub builds the files for Linux and Windows, installs them on clean PCs and tries them. Only if both work, they appear under Releases and as an update.

## When Stremio gets an update
1. Put the new version, its commit and the sha256 of its `server.js` in `stremio-version.txt`.
2. Run `scripts/get-stremio.sh`. It stops with a message if one of our changes no longer fits.
3. Fix that change if needed, build and test, then make a release.

For Windows the same, with `windows/stremio-version.txt` (version and commit) and `windows/get-stremio.sh`.

## Made with AI
The changes in this project were written with AI (Claude). They build on the work of Stremio, Stremio Turbo and mpv. Every project we used or learned from is in [NOTICE.md](NOTICE.md).

## Licence
StremBloom is free. Use it, copy it and change it as you like. Please don't sell it. (That is a request, not an extra rule: the licence below is what counts.)

[GPL-3.0](LICENSE), the same as Stremio for Linux.
