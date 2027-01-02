# What is new

A new number in `VERSION`, with its part here, makes a new release by itself.

## 0.7.2
**AniList knows it as soon as an episode starts in SyncBloom,** on Linux and Windows. You need SyncBloom 0.9.4 or newer.
- Add-ons such as animeo hear it after a few seconds of playing, just as if you played it in Stremio. Before, they only heard it when the episode was finished.
- It is in Continue Watching right away too.
- **Linux: Open in SyncBloom plays right away,** without the question "Another app wants to play a video". SyncBloom asks StremBloom if you clicked that video. Links from websites still ask first. On Windows the question stays for now.

## 0.7.1
**Linux: a switch for a page that freezes.** You could still scroll, but clicking did nothing and new items did not load. We saw it on a 280 Hz screen with the computer on Power Save. It is a mistake in WebKit, the part that draws the page.
- **Do you have this?** First turn off **Power Save** in your system settings (Balanced is fine).
- **Want to keep Power Save on?** Click the gear, **HDR and glow**, and switch on **Fix a frozen page**. If you can't click there: use the three lines in the title bar, then Preferences. Quit StremBloom, also in the tray, and start it again.
- It is off at first. With it, the menus move at 60 pictures per second at most. The video is not changed.
- **Windows:** removing StremBloom right after an update does not leave files behind any more.

## 0.7.0
**What you watch in SyncBloom counts in Stremio now,** on Linux and Windows. You need SyncBloom 0.9 or newer.
- **How far you were, watched, and the next episode:** just as if you played it in Stremio. Use **Open in SyncBloom**, a copied link does not say which episode it is.
- **AniList and other lists:** add-ons such as animeo hear it when the episode is finished.
- Switch it off in SyncBloom: **Keep track in Stremio** in its menu.

## 0.6.0
**StremBloom is there for Windows too.** Download `StremBloom-Setup.exe`. It installs next to the normal Stremio.
- **The glow on Windows**, with its strength, Clean up static and Compare. It is in Stremio's settings under **HDR and glow**, and on Ctrl+G and Ctrl+Shift+G. Real HDR video is something Stremio for Windows can do by itself.
- **Open in SyncBloom** and updates with one click work on Windows as well.
- **First version for Windows:** tested on a computer without an HDR screen. Tell us how the glow looks on yours.
- **Linux:** nothing new in the app.

## 0.5.0
**StremGlow is called StremBloom now.** It is the same app, and you stay logged in.
- **Install this one by hand once:** StremGlow can't find it by itself, because the page with the updates has a new address. How: see Install on github.com/RobinMiljoen/StremBloom-Stremio. After that, the Update button works again.
- **A new icon:** Stremio's logo in other colours, without the yellow and black stripes. Those only meant "test version". The stripes in the title bar are gone too.
- **Open in SyncBloom:** Kinomate has a new name too, SyncBloom. The button works with both.

## 0.4.0
- **Open in Kinomate:** right-click a source to play it in [Kinomate](https://github.com/RobinMiljoen/Kinomate), and watch it together with friends. It is above "Copy stream link", and only there when Kinomate 0.7 or newer is installed.

## 0.3.5
- **HDR and glow** in Stremio's settings now also shows up when you are logged in. In 0.3.4 it only did without an account.

## 0.3.4
- **The settings are easier to find:** "StremGlow: HDR and glow" is in Stremio's own settings menu now, behind the gear. The three lines in the title bar still work too.
- **What's new** in the menu with the three lines shows what every version changed.
- After an update the button says **Close to update**, because that is what it does.

## 0.3.3
- Nothing new in the app, only made to try the faster Update button for real.

## 0.3.2
- **The Update button** now appears within seconds of opening StremGlow. Before, it took half an hour.

## 0.3.1
- Nothing new in the app. This is the first version you can get with the Update button, made to try that for real.

## 0.3.0
**Install this one by hand once more. After that, updating is one click.**
- **An Update button** appears in the title bar when there is a new StremGlow. Discover and `flatpak update` can update it too.
- **Play Next** no longer makes the player lose track of the video (fix by PittsGitHub).
- **Downloading a video** no longer has to end in a "404": newer streaming server from Stremio.
- **KDE's media controls** show where you are in the video, and how long it is (fix by assembledev).
- **Safer:** Stremio's page can only give the player the few commands it needs (fix by kKaskak of Stremio).

## 0.2.0
See the difference yourself, while you watch:
- **Compare** is in the menu at the top right now, and on Ctrl+Shift+G, also in full screen. Left is the normal picture, right the glow. It works right away, also when the glow is off.
- **Ctrl+G** switches the glow off and on. It is in the menu too.
- Compare is off again the next time you start StremGlow.
- Both do nothing with real HDR video, that stays as it is.

## 0.1.0
The first version you can download. Early test version, tried on one PC (KDE Plasma, AMD card, OLED screen).
- Real HDR for films and series, inside Stremio.
- A glow for normal video, such as most anime. Off at first: Preferences, "Glow for normal video".
- Options for the strength of the glow, static, stripes in skies, and a line to compare.
- Its own name, StremGlow, so it stands next to every other Stremio.
