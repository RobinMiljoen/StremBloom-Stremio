# Whose work this builds on

## Changed or used
| Project | Licence | What for |
|---|---|---|
| [Stremio for Linux](https://github.com/Stremio/stremio-linux-shell), by Stremio (Smart Code OOD) | GPL-3.0-only | The app we change. Downloaded by our script, not kept here |
| [Stremio for Windows](https://github.com/Stremio/stremio-shell-ng), by Stremio (Smart Code OOD) | GPL-3.0 | The Windows app we change, with the mpv, FFmpeg and Node.js files that are in its project. Downloaded by our script, not kept here |
| [Stremio Turbo](https://github.com/brunokinast/stremio-turbo) | GPL-3.0, its mpv folder as mpv | The video layer (`src/app/video/layer.rs`) and the change to mpv (`flatpak/mpv-wayland-wid.patch`), both in `patches/0001` |
| Stremio [pull request 207](https://github.com/Stremio/stremio-linux-shell/pull/207), by PittsGitHub | GPL-3.0-only | `patches/0002`, not changed |
| Stremio [pull request 161](https://github.com/Stremio/stremio-linux-shell/pull/161), by kKaskak | GPL-3.0-only | `patches/0003`, not changed |
| Stremio [pull request 203](https://github.com/Stremio/stremio-linux-shell/pull/203), by assembledev | GPL-3.0-only | `patches/0004`, fitted around our HDR layer |
| [mpv](https://github.com/mpv-player/mpv) | GPL-2.0-or-later, parts LGPL-2.1-or-later | The video player inside Stremio, changed by that patch |
| Stremio's logo, `icon/stremio-logo.svg` | Stremio's | `icon/strembloom.svg` is the same logo, only the colours are ours |

## Learned from, no code copied
| Project | Licence | What we learned |
|---|---|---|
| [AIOStreams, pull request 2168](https://github.com/Viren070/AIOStreams/pull/2168) | AGPL-3.0 | On KDE the HDR video needs its own layer |
| [Mydia](https://github.com/getmydia/mydia) | AGPL-3.0 | The same method in a released app |
| [media_kit_hdr](https://github.com/getmydia/media_kit_hdr) | MIT | How the layer is marked as HDR |
| [Stremio TV](https://github.com/Plasma-Bigscreen-Suite/stremio-tv) | MIT | The same method in another Stremio app |
| [Starsync RS](https://github.com/Foxyz1302/starsync-rs) | none given | Brightening only the bright half of normal video |

Stremio's streaming server (`server.js`) is not in this repository. It is not in our downloads either: on Linux the app gets it from Stremio at the first start, on Windows the installer does.
