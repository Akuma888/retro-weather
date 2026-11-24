# Retro Radio in the Retro Weather Android app — Plan

Status: **built as Retro Weather 1.7.0 (Shield and phone), all three milestones in one release** (2026-11-24). Verified on Shield 1: hold OK opens the picker, stations play, the ticker names them. Installed on Shield 2 and the phone; not yet tried by touch on the phone or tablet (the tablet was unreachable).

## Goal

The Retro Radio from the Roku Launcher (2.15.6), inside the Retro Weather APK. It has SomaFM stations, presets, genres, now-playing song names and office hours. You can listen while the weather pages rotate, and the ticker names the station and song, like on the Roku.

## How the Android app works today (checked in the code)

- **The app is a web page in a full-screen WebView.** The page is `shield/assets/index.html`, `app.js` and `style.css`. `MainActivity.java` (320 lines) is a thin host, and the phone build uses the same files with a different manifest.
- **What Java does for the page:**
  - Network requests, via `Android.fetch(id, url)`, so there are no browser CORS limits and the User-Agent is right.
  - Text-to-speech for alerts.
  - Forwarding remote buttons to `onRemote(name)`.
  - The phone's location.
- **Music is an HTML5 `Audio` object in `app.js`.**
  - Play/Pause cycles ALL SONGS, then each song, then OFF.
  - The music pauses when the app goes to the background (`onAppPause`) and comes back on resume.
- **Ticker and menu:** the scrolling ticker is a web animation (`setTicker`, `renderTicker`). The engineer's menu opens with Down ×5 or Menu ×5.

So this is a **port**, not a copy. The Roku radio is BrightScript; the Android one would be JavaScript in `app.js`. The logic is the same: the SomaFM list, the Radio Browser search, the song lookup, presets and office hours. Most of it is small.

## Recommended design

### 1. Playback: the page's own audio player (WebView `Audio`)
- **How it plays:** a second `Audio` object plays the stream address directly. SomaFM's MP3 streams play in a browser, and its picky User-Agent check accepts the WebView's normal one.
- **Only one at a time:** the radio and the built-in songs never play together. Turning the radio on stops the songs, the same rule as on the Roku.
- **When it plays:** only while Retro Weather is on screen. It pauses when you leave and comes back when you return, which matches how the songs behave today. Keeping it playing after leaving the app is a bigger change (milestone R4 below).
- **Station lists and song names:** these go through `Android.fetch`, which already exists, so no new Java is needed.

### 2. How you reach it with the Shield remote
- **Play/Pause:** cycles ALL SONGS, each song, **RETRO RADIO** (the last station you played), then OFF. The radio is just another music choice.
- **Hold OK for about a second:** opens the **Retro Radio picker**. A short OK still refreshes the forecast. This needs a small Java change, because long presses are dropped today. Up can't be used: it starts the Konami Code.
- **The picker:** an overlay on the weather screen with the same SOMAFM / PRESETS / GENRES lists as the Roku. Left/Right switch lists, Up/Down scroll, OK plays, and Back closes it. **OK on the station that's playing** adds or removes it as a preset.
- **Rewind/Fast-forward:** step through presets. This only works on remotes with those buttons; the Shield's small triangle remote has none, so the picker is the main way in.
- **Engineer's menu:** gets a **RETRO RADIO** row, which opens the picker as a fallback, and a **RADIO STOPS AT** row (office hours: OFF by default, or 2:00 PM to 11:00 PM).

### 3. On screen
- **The ticker** adds "NOW ON RETRO RADIO: [station] ... NOW PLAYING: [artist - title]". Songs come from SomaFM every 20 seconds, and new text joins at the end of a pass, like the Roku.
- **A toast** shows the station name when it starts, and "COULDN'T PLAY THIS STATION" if a stream fails.

### 4. Phone build
The picker also works by touch:
- **Opening it:** tap a new 📻 button next to ♪ on the ticker bar. A long press on ♪ still opens the engineer's menu.
- **In the picker:** tap the tabs, swipe the list, and tap a station to play it.

## Milestones

| # | What | Done when |
|---|---|---|
| R1 | ✅ **Player and SomaFM:** the radio as a Play/Pause choice, the SomaFM list in the picker, plays and stops cleanly against the songs, and the ticker shows the station and song | A SomaFM station plays on the Shield, the ticker names it, and Play/Pause cycles through cleanly |
| R2 | ✅ **Presets and genres:** 6 presets saved on the device, the Radio Browser genre lists (MP3 and AAC stations only at first) | Presets survive a restart, and a genre station plays |
| R3 | ✅ **Phone touch controls and polish:** the FM button (an emoji might show as a square on the tablet), touch picker, error messages, and change log and version bump (Shield and phone 1.7.0) | Works on the phone and tablet by touch |
| R4 | *(not planned: you chose "only while on screen")* **Keep playing in the background:** a native Android player in a foreground service with a notification, so music continues after you leave Retro Weather or while the Shield's screen saver runs | The radio keeps playing on the Shield's home screen |

R1–R3 change mostly `app.js`, `index.html` and `style.css`, plus about 15 lines of Java for the long-press OK. R4 is a real Java feature (a media service), which is why it's separate and optional.

## Things to check while building

- **HLS stations:** some Radio Browser stations are HLS (`.m3u8`). Android's WebView may not play them, depending on the Shield's WebView version, so R2 starts with MP3 and AAC only and tests HLS before adding it.
- **Installing on the Shields:** both were unreachable last time (192.168.1.148 and .139; one refused the connection). Network debugging needs to be on in each Shield's developer options before the APK can be installed from this PC. The Shield 1.5.1 update is also still waiting to go on.
- **Screen saver:** the Retro Weather screen saver (`WeatherDream.java`) is a separate screen. In R1–R3 the radio doesn't play there; that comes with R4.

## Questions for you

1. **Background play (R4):** answered: **only while Retro Weather is on screen.** R4 is not planned.
2. **Office hours at home:** answered: **yes, add them** (OFF by default).
3. **Presets:** start empty (the default); add them with OK on the playing station.
4. **Phone:** answered: **the phone and tablet get it too.**
