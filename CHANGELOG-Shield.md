# Retro Weather for Shield — Change Log

Retro Weather ported to **Android TV** for the NVIDIA SHIELDs, both running Android 11. Package name: `com.retroweather.tv`.
- **Shield 1:** SHIELD TV Pro (2019) at 192.168.1.148, on a 4K screen.
- **Shield 2:** at 192.168.1.139, on a 1080p screen. Added 2026-11-09.

To install on Shield 2: `tools\build_shield.ps1 -Device 192.168.1.139:5555`.

The APK is `RetroWeather-Shield.apk`. It's built and installed by `tools\build_shield.ps1`,
without Android Studio.

| Version | Date | Status on Shield |
|---|---|---|
| 1.5.1 | 2026-11-24 | Built, **not yet installed**: Shield 1 didn't answer; Shield 2 refused the connection (network debugging may be off). Tropical map fix plus the 1.5.0 clouds |
| 1.5.0 | 2026-11-23 | Built, **not yet installed**: both Shields were off the network. Clouds as a weather effect (and for snow); see CHANGELOG-Launcher.md 2.12.1 |
| 1.4.1 | 2026-11-17 | **Installed now on both Shields** (both report 1.4.1; not yet opened on them): DIM NOW switch, plus everything in 1.4.0 |
| 1.4.0 | 2026-11-16 | Built, never installed: dimmer settings, 14-day holiday countdowns with 4 new holidays, High Scores with month and day |
| 1.3.0 | 2026-11-14 | Installed on both Shields (both report 1.3.0; not yet opened on them): app 19.3 → 12.3 MB (plain audio instead of video copies), radar and satellite load only when needed, each source refreshes only as often as it changes, nearby-only FAA restrictions, night mode for data |
| 1.2.1 | 2026-11-12 | Installed on both Shields, verified: Down pressed 5 times opens the engineer's menu (the Shield keeps its own Menu button for Shield settings) |
| 1.2.0 | 2026-11-12 | Installed on both Shields: the 1.1.0 features plus the Konami Code (↑↑↓↓←→←→ Rewind Fast-Forward), Arcade Mode, High Scores, boot screen, engineer's menu (Menu ×5), 3 AM continue countdown. Fast-Forward and Menu no longer run the alert test (it's in the menu) |
| 1.1.0 | 2026-11-12 | Built, never installed: storm mode, regional observations, tides, satellite, TFRs, hourly voice, weather backgrounds, holiday themes, hurricane countdown |
| 1.0.3 | 2026-11-09 | Installed on both Shields. Shield 2: live Milton data on screen. Shield 1: four songs (Overnight Forecast, Slight Showers, Radar Room, The Room Behind the Radar Room), with Play/Pause showing each name; also centered layout, re-centered radar |
| 1.0.2 | 2026-11-09 | Built, never installed: two songs only |
| 1.0.1 | 2026-11-06 | Installed and verified: fits the 4K screen, live data, radar loop, music playing, alert chime and voice |
| 1.0.0 | 2026-11-06 | Installed; images and music missing, screen zoomed (fixed in 1.0.1) |

---

## 1.5.1 — 2026-11-24
**Fixed:** on the Tropical Update page, the National Hurricane Center's 7-day outlook map ran past the bottom of the panel, over its border. It's now 795x600, the map's own shape, and sits inside the border with an even margin.

## 1.5.0 — 2026-11-23
**Added** (same as Launcher 2.12.1 and phone 1.6.0): clouds drift behind the panels when it's partly cloudy, overcast, snowing, raining or stormy, tinted darker as the weather gets worse. PREVIEW WEATHER FX in the engineer's menu also offers PARTLY CLOUDY, CLOUDY and SNOW.

## 1.2.1 — 2026-11-12
**Added**
- **Down pressed 5 times within 3 seconds** opens the engineer's menu. The Shield remote's Menu button opens Shield settings, so Retro Weather never received it.
  - Menu ×5 still works on remotes that pass the button through.
  - The cheat code has only two Downs, so it doesn't open the menu.

## 1.0.1 — 2026-11-06
**Fixed**
- Images and music didn't load. Windows' `aapt2` packed asset paths with backslashes
  (`images\bg.png`), so all assets now live in one flat folder.
- The screen was zoomed in. The page now uses a fixed 1920-pixel layout, and the WebView fits it to the screen.

**Verified on the Shield:**
- Header, panel, ticker and weather icons render at 4K.
- Live Milton data: Current Conditions, Almanac with moon phase.
- The Santa Rosa County radar loop works.
- Music playback runs in the app.
- The alert test (fast-forward) plays the chime and speaks with Android text-to-speech.

## 1.0.0 — 2026-11-06
**Initial port of Retro Weather 1.6 (Roku)**
- **Android shell:** one full-screen Activity (`MainActivity.java`) hosting the web app.
  - Keeps the screen on while open.
  - Fetches data itself (no browser cross-site limits, proper User-Agent).
  - Speaks alerts with Android text-to-speech.
  - Forwards remote buttons to the app.
- **Web app** (`shield/assets`):
  - same 10 pages, layout, artwork and data sources as the Roku version
  - same ticker, music cycle (5 songs, All/Off/1–5), alert chime and speech, night dimming, 10-minute refresh
  - the Part 107 advisory
- **Remote:**
  - Left/Right: pages
  - Select: refresh
  - Play/Pause: music
  - Fast-forward or Menu: alert test
  - Back: exit
- Shows on the Shield and Projectivy home screens with its own banner.
- Signed with a local key (`shield\retroweather.keystore`).

**Known issue:** assets didn't load and the screen was zoomed. Fixed in 1.0.1.

---

### Toolchain (in `tools-android\`)
| Tool | Source |
|---|---|
| OpenJDK 17.0.21 | Microsoft Build of OpenJDK |
| Build tools 34.0.0, Android 14 platform | Google Android SDK (license accepted 2026-11-06) |
| ADB 37.0.1 | Google Platform Tools (in `platform-tools\`) |
