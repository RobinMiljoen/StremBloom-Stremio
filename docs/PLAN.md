# Plan

1. **Done 2026-12-30. Build the normal Stremio ourselves**, with no changes, next to the installed one. This shows that building works.
2. **Done 2026-12-30, also seen on a real HDR screen. Real HDR.** Give the video its own layer under the page and mark it as HDR. Test the buttons, subtitles, resizing and full screen on KDE.
3. **Done 2026-12-30. The glow for normal video**, in the player, with options. Tried on real anime.
4. **Updates.** Check for a new Stremio version and say if our changes still fit.
5. **Done 2026-12-30. Releases** with a ready download for Linux, built and tested by GitHub.
6. **Watching together.** The glow in SyncBloom, with mpv as the player.
7. **Later:** offer the HDR part to Stremio itself.
8. **Built 2026-12-31. Windows.** On Stremio's own Windows app, which already does HDR, so only the glow, its options, Open in SyncBloom and updates are ours. The glow waits until Windows has HDR on for the screen. Still to do: look at it on a real HDR screen.
9. **Built 2026-12-31. What was watched in SyncBloom.** `ipc/watched.js` (the same file on Linux and Windows) puts the film or episode in the link as `stremio=type/id/video`, and gives what SyncBloom reports to Stremio's own player model: load, seek, time, ended, unload. So Stremio does the counting and the syncing. It waits while someone plays a video in Stremio itself. Trackers have no message for "finished", they count when subtitles are asked for, so our page asks add-ons that are not Stremio's own for those when a video starts, and once more at the end (since 0.7.2; before only at the end). Test: `node tests/watched.mjs`. The way in is a socket (`$XDG_RUNTIME_DIR/app/<app id>/watched`) or a pipe on Windows (`io.github.robinmiljoen.strembloom.<user>.watched`): one line of JSON, and the answer is `ok`, `later` or `no`. On Linux SyncBloom also asks there if a link was clicked here (`{"opened": link}`, `yes` or `no`, patch `0012`): only the exact link, once per click, for 10 minutes. Not on Windows: another user of the PC could open that pipe first and say yes.

## Measured so far (2026-12-30)
The glow, on an AMD RX 7700 XT with `scripts/test-glow.py`: tones up to 30% of normal white do not change, white goes from 203 to about 400 nits, colours stay the same. Small differences (grain) get at most 1.9 times stronger. The first version started at half of white and made them 2.5 times stronger, which was visible as noise. A full red, green or blue gets as much glow as white. With the smoothing (mpv's `deband`) noise in a plain sky goes back to about the level without glow, and drawn lines stay sharp (`scripts/test-sky.py`).

HDR in Stremio, on an invisible KDE screen (KWin 6.8.4, same card): the original draws HDR video in its window as normal video. With patch 0001 the video has its own layer and mpv describes it to KDE as BT.2020 with PQ, when told to (that screen itself has no HDR). Buttons over the video, full screen and back, a second video, closing, and the normal player with `STREMBLOOM_HDR=0` all work. Hardware decoding stays on.

Glow in Stremio, built 2026-12-30: off unless switched on in Stremio's Preferences (`STREMBLOOM_GLOW` does the same, for `scripts/compare.sh`). On the invisible screen it switches on for normal video and off for real HDR video, also when the second video is of the other kind. `scripts/compare.sh` shows both halves. Still to do: only on a screen that has HDR on.

Static: compression leaves specks around edges. The glow used to lift every dot by itself, which made them stand out. Now it follows the average of the 5 by 5 dots around it that look alike, and also takes out dots that differ only a little in colour (comparing brightness alone made equally bright colours mix, `scripts/test-colours.py`). In screenshots of Mushoku Tensei, specks near clouds went from 177 (first glow) to 27, the original has 65. Drawn lines stay as sharp. The cleaning also works in dark parts, which get no glow. The standard is light on purpose, to stay close to the original: static 30, skies 0. Smoothing skies took away the softest lines and hardly any static (`scripts/test-soft-lines.py`).

Seen on a real OLED with HDR on (KDE, AMD), 2026-12-30: the video arrives as BT.2020 with PQ, and in the half-and-half view the glow side is clearly brighter, less gray and shows more detail in snow.

Speed, 2026-12-30: 175 frames per second at 4K with glow, cleaning and smoothing, on an AMD RX 7700 XT.

## Not known yet
- How a real HDR film looks: only normal video with the glow was watched so far.
- Long videos, hiding to the tray and other graphics cards with the new layer.
