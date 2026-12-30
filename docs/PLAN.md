# Plan

1. **Build the normal Stremio ourselves**, with no changes, next to the installed one. This shows that building works.
2. **Real HDR.** Give the video its own layer under the page and mark it as HDR. Test the buttons, subtitles, resizing and full screen on KDE.
3. **The glow for normal video.** Put `shaders/anime-glow.glsl` in the player, with a switch and a strength. Try it on real anime.
4. **Updates.** Check for a new Stremio version and say if our changes still fit.
5. **Syncplay.** Try the glow with mpv as the player, so watching together looks the same.
6. **Later:** offer the HDR part to Stremio itself. A Windows version only if it is needed: Stremio's Windows app already has HDR settings.

## Measured so far (2026-12-30)
The glow, on an AMD RX 7700 XT with `scripts/test-glow.py`: tones up to half of normal white do not change, white goes from 203 to about 400 nits, colours stay the same.

## Not known yet
- How the glow looks on real anime. White scenes and flashes may be too bright.
- What it does to white subtitles.
- If the video layer works well on KDE with AMD.
