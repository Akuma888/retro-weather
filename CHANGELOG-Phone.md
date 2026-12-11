# Retro Weather for Android Phones — Change Log

Retro Weather for Android phones, installed on the Samsung Galaxy S25 Ultra. Package: `com.retroweather.phone`.
It follows the phone's **current location** instead of the fixed Milton, FL location the TV versions use.

- Same code as the Shield app (`shield\src`, `shield\assets`), with its own manifest (`phone\AndroidManifest.xml`).
- Build and install: `tools\build_shield.ps1 -Variant phone`. The script finds the phone's wireless-debugging port itself.
- APK: `phone\build\RetroWeather-Phone.apk`, also copied to Downloads.

| Version | Date | Status on phone |
|---|---|---|
| 1.9.0 | 2026-12-11 | **Installed on the phone and the tablet**: alert notifications (P3); test notification verified on the tablet |
| 1.8.4 | 2026-12-11 | **Installed on the phone and the tablet**: fixes the app not opening on the phone; verified it opens |
| 1.8.3 | 2026-12-11 | **Installed on the phone and the tablet**: the home-screen widget (P2), verified on the tablet at 4×4 |
| 1.8.1 | 2026-12-11 | **Installed on the phone and the tablet**: the background check (P1), verified on the tablet with the app closed |
| 1.8.0 | 2026-12-11 | **Installed on the phone and the tablet**; tried on the tablet. Rain heads-up, hold to pin a page, reminders in the ticker |
| 1.7.0 | 2026-11-24 | **Installed on the phone** (not yet tried on it); the tablet wasn't reachable. Retro Radio with the FM button |
| 1.6.1 | 2026-11-24 | **Installed on the phone and the tablet**: the tropical outlook map fits inside the panel |
| 1.6.0 | 2026-11-23 | **Installed on the phone and the tablet**: clouds as a weather effect (and for snow) |
| 1.5.0 | 2026-11-18 | **Installed now on the phone and the Galaxy Tab A 10.1 tablet** (SM-T510, 192.168.1.237); the tablet lists the screen saver |
| 1.4.1 | 2026-11-16 | Installed on the phone: adds a DIM NOW switch to the engineer's menu, plus everything in 1.4.0 |
| 1.4.0 | 2026-11-16 | Built, never installed: dimmer settings, 14-day holiday countdowns with 4 new holidays, High Scores with month and day |
| 1.3.0 | 2026-11-13 | **Installed now** (tested in the browser preview; not yet looked at on the phone): app 19.3 → 12.3 MB, much less data |
| 1.2.1 | 2026-11-13 | Installed and verified on the phone: engineer's menu rows are tap to select, hold to change |
| 1.2.0 | 2026-11-12 | Installed and verified: the swipe code turns on Arcade Mode, a long press on ♪ opens the engineer's menu with no copy bar, and Back closes the menu |
| 1.1.0 | 2026-11-12 | Installed and verified: hurricane countdown in the header, upcoming TFR in the ticker, location found |
| 1.0.3 | 2026-11-09 | Installed and verified: ♪ shows Song 3: Radar Room and Song 4: The Room Behind the Radar Room |
| 1.0.2 | 2026-11-09 | Installed and verified: ♪ shows Song 1: Overnight Forecast, then Song 2: Slight Showers |
| 1.0.1 | 2026-11-09 | Installed and verified: centered layout, location found (Milton, FL), local radar centered on it |
| 1.0.0 | 2026-11-09 | Installed; picture pushed to the left on the wide screen (fixed in 1.0.1) |

---

## 1.9.0 — 2026-12-11
**Added (milestone P3): weather alert notifications while the app is closed.** The background check posts each new National Weather Service alert for the last place the app saw, once. Tapping it opens Retro Weather on the alert page. Warnings use a high-priority "Weather warnings" channel; watches use "Weather watches".
- Engineer's menu (phone and tablet): **PHONE ALERTS** (OFF / WARNINGS / WARNINGS + WATCHES, default WARNINGS), **QUIET HOURS** (OFF / 9 PM - 7 AM / 10 PM - 7 AM / 11 PM - 6 AM; warnings always sound, watches wait until morning), and **TEST ALERT** (posts a sample notification).
- Android 13 and newer asks once for permission to show notifications.

**Fixed:** with the extra rows, the engineer's menu text overlapped; the text now shrinks with the rows.

## 1.8.4 — 2026-12-11
**Fixed:** on the S25 (newer Android), the app closed as soon as it opened while the widget still worked. Android now requires the network-state permission to schedule the background check; it's added, and a scheduling failure can no longer close the app.

## 1.8.3 — 2026-12-11
**Added (milestone P2): a home-screen widget.** Retro Weather's blue panel with the yellow border: the weather icon, the temperature, the town, the condition with today's high and low, and when it last updated. The most serious weather alert shows as a red stripe. Shrunk to 2×1 it shows the icon and temperature; 4×2 and up adds the next 3 days, and on big sizes (like 4×4 on the tablet) everything is drawn about twice as large. Tapping it opens the app. It updates after each background check.

**Fixed:** degree signs in the widget showed as "Â°" (the build now reads Java files as UTF-8).

## 1.8.1 — 2026-12-11
**Added (milestone P1 of PHONE-WIDGET-ALERTS-PLAN.md): a background check.** About every 15 minutes, with a network and with the app closed, it fetches the weather and the National Weather Service's alerts for the last place the app saw. The results are saved for the coming widget and alert notifications. The engineer's menu shows **BACKGROUND CHECK** (the time of the last check, OK or FAILED); OK on it runs one now.

## 1.8.0 — 2026-12-11
- **Rain heads-up:** when it's dry and rain is due within 45 minutes (Open-Meteo's 15-minute forecast), the ticker leads with "HEADS UP: RAIN STARTING IN ABOUT 20 MINUTES". Once per shower a chime and a voice say so too, but not at night while the screen is dimmed, and not again until it has been dry for an hour. The engineer's menu has a **RAIN HEADS-UP** switch for the voice (on by default).
- **Pin a page:** **Holding the screen** for a moment keeps the page that's showing, with "PINNED" in the corner, until you hold it again. A weather alert starting or ending unpins it so the alert page comes up.
- **Reminders in the ticker,** worked out from the forecast: "FREEZE TONIGHT: COVER PLANTS, BRING PETS IN, PROTECT PIPES" (32° or below), "FROST POSSIBLE TONIGHT" (36° or below), "UMBRELLA TODAY" (50% or more), "VERY HIGH UV TODAY" (UV 8+), "HEAT INDEX UP TO ..." (103° or more) and "GUSTS TO ... MPH" (35 mph or more). After 8 PM the umbrella and wind ones look at tomorrow.

## 1.7.0 — 2026-11-24
**Added: Retro Radio** (see RADIO-ANDROID-PLAN.md), the Roku Launcher's radio inside Retro Weather.
- **Stations:** SomaFM's stations (most listeners first), up to 6 presets saved on the device, and 12 genres from the free Radio Browser directory (MP3 and AAC stations only).
- **Plays only while Retro Weather is on screen.** It pauses when you leave and tunes back in, live, when you return. The radio and the built-in songs never play at the same time, and alerts mute the radio while they're read out.
- **Ticker:** adds "NOW ON RETRO RADIO: [station] ... NOW PLAYING: [artist - title]" (songs for SomaFM stations, checked every 20 seconds). New text joins at the end of a pass, so it doesn't jump.
- **Play/Pause** cycles All Songs, **Retro Radio** (the last station), Off, then each song.
- **Office hours:** the engineer's menu's **RADIO STOPS AT** turns the radio off for the day at a set time (OFF by default, or 2:00 PM to 11:00 PM). It also has a **RETRO RADIO** row that opens the picker.
- The page sends no Referer header, which SomaFM's streams turn away from local pages.
- **Touch:** tap the new **FM** button next to ♪ for the picker. Tap a tab, tap a station to play it, tap it again to add or remove a preset, drag up or down to scroll, and tap X CLOSE.

## 1.6.1 — 2026-11-24
**Fixed:** on the Tropical Update page, the National Hurricane Center's 7-day outlook map ran past the bottom of the panel, over its border. It's now 795x600, the map's own shape, and sits inside the border with an even margin.

## 1.6.0 — 2026-11-23
**Added: clouds behind the panels**
- A band of clouds drifts slowly across the background, like the rain, fog and lightning effects.
  - **Partly cloudy:** light white clouds.
  - **Overcast:** gray clouds.
  - **Snow:** pale gray clouds. Snow had no effect before.
  - **Rain and drizzle:** dark clouds over the rain.
  - **Thunderstorms:** the darkest clouds, with rain and lightning.
- The engineer's menu **PREVIEW WEATHER FX** now also offers PARTLY CLOUDY, CLOUDY and SNOW.

**Checked: the effects follow the weather**
- Every weather update re-runs the effects: every 10 minutes, every 2 in storm mode and every 30 at night.
- Each effect switches off when the weather changes. In the browser preview, stepping through clear, partly cloudy, overcast, fog, drizzle, rain, heavy rain, snow, showers, a thunderstorm and back to clear switched every layer correctly.

## 1.5.0 — 2026-11-18
**Added**
- **Screen saver mode** (`WeatherDream.java`). Choose Retro Weather under **Settings → Display → Screen saver**, and it shows the weather whenever the device is charging and idle.
  - It runs the same app and data, at the location the device already knows, or Milton.
  - A touch ends it, like any screen saver.
- **Also on the tablet:** this build now runs on the Samsung Galaxy Tab A 10.1 (2019) as well as the phone.

## 1.3.0 — 2026-11-13
**Faster, lighter** (same as Launcher 2.10.1; details in CHANGELOG-Launcher.md)
- **Music:** plays plain audio files instead of video copies. The phone already keeps the screen on by itself. The app is 37% smaller: 19.3 → 12.3 MB.
- **Radar and satellite:** pictures load only when their page is coming up, and only new frames download.
- **Data sources:** each one refreshes only as often as it changes. A regular refresh now makes 2 requests instead of 16. If the phone moves more than 5 miles, everything is fetched again.
- **Flight restrictions:** the FAA is asked only for nearby ones.
- **Night mode for data:** while the screen is dimmed (11 PM to 6 AM), the weather refreshes every 30 minutes and radar and satellite sit out, unless a warning is active.

## 1.2.1 — 2026-11-13
**Changed**
- **Engineer's menu on the phone:**
  - **Tap** a row to select it.
  - **Hold** it for half a second to change it; the row flashes and the phone gives a short buzz.
  - Sliding your finger cancels.
  - A hint at the top says "TAP = SELECT, HOLD = CHANGE".

**Fixed**
- Touches on a row's text didn't reach the row, which made rows hard to select.

## 1.2.0 — 2026-11-12
**Added** (same features as Launcher 2.9.1, details in CHANGELOG-Launcher.md)
- **Konami Code on the phone:** swipe up, up, down, down, left, right, left, right, then tap twice (B, A). It toggles Arcade Mode.
- **Engineer's menu:** long-press the ♪ button. Tap a row to change it; the phone's Back button closes it.
  - The alert test that the long press used to run is now in this menu.
- Text selection and the copy bar are turned off, so long presses don't bring them up.

## 1.1.0 — 2026-11-12
**Added** (same features as Launcher 2.8.1, details in CHANGELOG-Launcher.md)
- **Everywhere:** storm mode, satellite loop, flight restrictions within 40 miles of wherever you are, weather-reactive background, holiday headers, and the hurricane-season countdown.
- **Near home only:** Regional Observations and Pensacola Bay Tides. They show only within 80 miles of Pensacola Beach, like the Beach page.
- **Hourly voice:** on the phone, it speaks only when the music is on.

## 1.0.3 — 2026-11-09
**Added**
- **Song 3: Radar Room** and **Song 4: The Room Behind the Radar Room**.
- The ♪ button cycles: All songs → Off → Song 1 → 2 → 3 → 4.

## 1.0.2 — 2026-11-09
**Changed**
- Only two songs remain: **Song 1:** *Overnight Forecast (1996)*, **Song 2:** *Slight Showers (1994)*.
  The three generated jazz loops are gone.
- The ♪ button cycles: All songs → Off → Song 1 → Song 2.
- The app is about 5 MB smaller.

## 1.0.1 — 2026-11-09
**Fixed**
- On the phone's wide screen (19.5:9), the 16:9 picture sat against the left edge. It's now centered with even bars on both sides.
  The Shield gets the same fix the next time it's rebuilt; it changes nothing on a 16:9 TV.

**Verified on the phone:**
- Location permission was granted ("While using the app", precise).
- The log shows `location: Milton, FL (30.710, -87.018)`, and the header reads MILTON, FL.
- The LOCAL RADAR loop is centered on the phone's position.

## 1.0.0 — 2026-11-09
**Initial phone version**
- **Location:**
  - Uses the phone's GPS or network location only while the app is open, never in the background.
  - Checks every 10 minutes, or after moving 1 km.
  - The town name comes from Android's geocoder.
  - Forecast, alerts, air quality and marine data all follow your location.
  - The radar map re-centers on you, and the airport page uses the nearest airport's METAR.
  - If you move more than about 5 miles, everything refreshes.
- **Beach page:** shown only within 80 miles of Pensacola Beach, since its surf forecast comes from the Mobile NWS office.
- **Fallbacks:**
  - If location is denied or unavailable, it shows a notice and falls back to Milton, FL.
  - If no location arrives within 10 seconds, it starts with Milton and switches once one does.
- **Touch controls:**
  - Swipe left or right to change pages.
  - Double-tap to refresh.
  - The ♪ button cycles the music; hold it to test an alert.
- **Music:** starts **Off** on the phone, so it doesn't play in public. Tap ♪ to turn it on.
- **Display:** landscape (rotates either way), keeps the screen on while open.
- **Requirements:** Android 6.0 or later. Signed with the same local key as the Shield app.
