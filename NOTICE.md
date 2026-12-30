# Whose work this builds on

## Changed or used
| Project | Licence | What for |
|---|---|---|
| [Stremio for Linux](https://github.com/Stremio/stremio-linux-shell), by Stremio (Smart Code OOD) | GPL-3.0-only | The app we change. Downloaded by our script, not kept here |
| [Stremio Turbo](https://github.com/brunokinast/stremio-turbo) | GPL-3.0, its mpv folder as mpv | The video layer (`src/app/video/layer.rs`) and the change to mpv (`flatpak/mpv-wayland-wid.patch`), both in `patches/0001` |
| [mpv](https://github.com/mpv-player/mpv) | GPL-2.0-or-later, parts LGPL-2.1-or-later | The video player inside Stremio, changed by that patch |

## Learned from, no code copied
| Project | Licence | What we learned |
|---|---|---|
| [AIOStreams, pull request 2168](https://github.com/Viren070/AIOStreams/pull/2168) | AGPL-3.0 | On KDE the HDR video needs its own layer |
| [Mydia](https://github.com/getmydia/mydia) | AGPL-3.0 | The same method in a released app |
| [media_kit_hdr](https://github.com/getmydia/media_kit_hdr) | MIT | How the layer is marked as HDR |
| [Stremio TV](https://github.com/Plasma-Bigscreen-Suite/stremio-tv) | MIT | The same method in another Stremio app |
| [Starsync RS](https://github.com/Foxyz1302/starsync-rs) | none given | Brightening only the bright half of normal video |

Stremio's streaming server (`server.js`) is not in this repository. It is not in our download either: the app gets it from Stremio at the first start.
