# StremGlow

Make films, series and above all anime look as good as they can on an HDR screen, inside Stremio on Linux.

That means real HDR where the video has it, and a glow for video that was never made in HDR, such as most anime.

StremGlow is a small set of changes on top of the official [Stremio for Linux](https://github.com/Stremio/stremio-linux-shell). It is meant to stay the Stremio you know, with your own add-ons.

**Status: early test version, works on one PC** (KDE, AMD, an OLED screen with HDR on). Normal video with the glow was watched on it, a real HDR film not yet. There is no ready app to download, you build it yourself. See [the plan](docs/PLAN.md).

**Not made by Stremio, and not connected to them.** The name and logo of Stremio are theirs.

## What it will do
- **HDR films and series:** shown as real HDR, inside Stremio.
- **Normal video, such as anime:** bright parts like lights, magic and the sky may glow. Dark and middle tones stay as they are. You can turn it off and choose how strong it is. It is an effect: it cannot bring back detail that was never in the video.

## Ideas for later
- **Syncplay:** the same glow when watching together. Syncplay can use mpv as its player, and mpv can load our shader. VLC cannot. Not tested yet.

## What is here
| Path | What it is |
|---|---|
| `stremio-version.txt` | The Stremio version we build on |
| `scripts/get-stremio.sh` | Downloads that version and puts our changes on it |
| `scripts/build.sh` | Builds it and installs it next to the normal Stremio, as `com.stremio.Stremio.Devel` |
| `scripts/compare.sh` | Opens our Stremio with a line down the middle: left normal, right with the glow |
| `patches/` | Our changes to Stremio. 0001: the video on its own layer, for HDR, and the glow |
| `shaders/anime-glow.glsl` | The glow for normal video, first version |
| `mpv/glow.conf` | The glow for mpv itself, also for Syncplay |
| `scripts/test-sky.py`, `scripts/test-edges.py` | Measure static in skies and around edges, and sharpness of lines, with the glow |
| `scripts/test-colours.py` | Checks that colours next to each other do not mix in the glow |
| `tests/options.sh` | Changes the options while a video is open, on an invisible KDE screen |
| `tests/hdr-layer.sh` | Plays test clips in our Stremio on an invisible KDE screen |
| `scripts/test-glow.py` | Measures the glow, without opening a window |

## Build it
```bash
scripts/get-stremio.sh
scripts/build.sh
flatpak run --user com.stremio.Stremio.Devel
```
The tools it needs, and how to remove everything, are at the top of `scripts/build.sh`. The options are in Stremio's own Preferences (the menu at the top right, or Ctrl+comma), under "Picture (StremGlow)": HDR, the glow for normal video and its strength, cleaning up static, a line down the middle to compare, and smoothing skies (that one also works without the glow, 0 is off). Only use the glow on a screen with HDR on. Start it with `--env=STREMGLOW_HDR=0` to get Stremio's normal player back.

## When Stremio gets an update
1. Put the new version and its commit in `stremio-version.txt`.
2. Run `scripts/get-stremio.sh`. It stops with a message if one of our changes no longer fits.
3. Fix that change if needed, build and test.

## Made with AI
The changes in this project were written with AI (Claude). They build on the work of Stremio, Stremio Turbo and mpv. Every project we used or learned from is in [NOTICE.md](NOTICE.md).

## Licence
StremGlow is free. Use it, copy it and change it as you like. Please don't sell it. (That is a request, not an extra rule: the licence below is what counts.)

[GPL-3.0](LICENSE), the same as Stremio for Linux.
