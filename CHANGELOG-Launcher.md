# Launcher — Change Log

A minimal home launcher for the 43" onn. Roku TV, with **Retro Weather built in** as its first tile.
It is installed as a developer ("sideloaded") app. Package: `Launcher.zip`.

Roku allows only one developer app at a time. The Launcher starts at version 2.0 because it
replaced Retro Weather 1.2.1 on the TV. Version numbers are shown as the TV reports them:
major.minor.build.

| Version | Date | Status on TV |
|---|---|---|
| 2.16.1 | 2026-12-11 | **Installed now**; pinning verified on the TV. Retro Weather rain heads-up, pin a page (Up), reminders in the ticker (those two wait for the weather to call for them) |
| 2.15.6 | 2026-11-24 | Installed, verified on the TV: Retro Radio plays with presets and office hours, Down ×5 opens its settings, and Retro Weather's ticker names the station and song |
| 2.15.1 | 2026-11-24 | Installed; opening Retro Radio froze the TV (fixed in 2.15.2) |
| 2.14.1 | 2026-11-24 | Installed, verified on the TV: the IT Ops Board's five live pages, ticker and settings |
| 2.13.2 | 2026-11-24 | Installed, verified on the TV: the three office tiles, Photo Frame shows the USB photo, the radio keeps playing in Retro Weather, settings stick |
| 2.13.1 | 2026-11-24 | Installed; Photo Frame froze the TV (fixed in 2.13.2) |
| 2.12.4 | 2026-11-24 | Installed: Office Test with the USB top-level fix; all checks passed |
| 2.12.3 | 2026-11-24 | Installed: Office Test (M0); everything passed except finding the USB photo |
| 2.12.2 | 2026-11-24 | Built, **not yet installed**: the tropical outlook map fits inside the panel, plus the clouds from 2.12.1 |
| 2.12.1 | 2026-11-23 | Built, **not yet installed**: clouds as a weather effect (and for snow) |
| 2.11.4 | 2026-11-16 | **Installed now**, verified: smooth tide curve, DIM NOW dims right away |
| 2.11.3 | 2026-11-16 | Built, never installed (its blocky tide curve was replaced in 2.11.4) |
| 2.11.1 | 2026-11-16 | Installed, ran without errors; tide curve showed as a dotted line (fixed in 2.11.3) |
| 2.10.1 | 2026-11-13 | Installed and verified: music plays with the new tiny video, radar and satellite load on demand and loop normally |
| 2.9.2 | 2026-11-13 | Installed and verified: Down ×5 opens the engineer's menu |
| 2.9.1 | 2026-11-12 | Installed: Konami Code turns on Arcade Mode, ✱×5 opens the engineer's menu (but ✱×4 also turns on the Audio Guide; fixed in 2.9.2) |
| 2.8.1 | 2026-11-12 | Installed and verified: new pages, TFR row and hurricane countdown show correctly |
| 2.7.1 | 2026-11-09 | Installed and verified: Songs 3 and 4 both play |
| 2.6.1 | 2026-11-09 | Installed and verified: Song 1 and Song 2 both play |
| 2.5.1 | 2026-11-06 | Installed: lake photo background |
| 2.4.1 | 2026-11-06 | Installed and verified: songs 4 and 5 play |
| 2.3.2 | 2026-11-06 | Installed and verified: alert test speaks, app keeps running |
| 2.3.1 | 2026-11-06 | Installed; froze after the spoken alert (fixed in 2.3.2) |
| 2.2.1 | 2026-11-06 | Installed and verified: screen stays on, music plays |
| 2.1.2 | 2026-11-06 | Installed; screensaver verified |
| 2.1.1 | 2026-11-05 | Installed and verified |
| 2.0.3 | 2026-11-05 | Installed and verified |
| 2.0.2 | 2026-11-05 | Installed and verified |
| 2.0.1 | 2026-11-05 | Installed; app list failed (fixed in 2.0.2) |

---

## 2.16.1 — 2026-12-11
**Added to Retro Weather:**
- **Rain heads-up:** when it's dry and rain is due within 45 minutes (Open-Meteo's 15-minute forecast), the ticker leads with "HEADS UP: RAIN STARTING IN ABOUT 20 MINUTES". Once per shower a chime and a voice say so too, but not at night while the screen is dimmed, and not again until it has been dry for an hour. The engineer's menu has a **RAIN HEADS-UP** switch for the voice (on by default).
- **Pin a page:** **Up** on the remote keeps the page that's showing, with "PINNED" in the corner, until Up is pressed again. A weather alert starting or ending unpins it so the alert page comes up.
- **Reminders in the ticker,** worked out from the forecast: "FREEZE TONIGHT: COVER PLANTS, BRING PETS IN, PROTECT PIPES" (32° or below), "FROST POSSIBLE TONIGHT" (36° or below), "UMBRELLA TODAY" (50% or more), "VERY HIGH UV TODAY" (UV 8+), "HEAT INDEX UP TO ..." (103° or more) and "GUSTS TO ... MPH" (35 mph or more). After 8 PM the umbrella and wind ones look at tomorrow.

## 2.15.6 — 2026-11-24
**Added: Retro Radio (milestone M3 of OFFICE-APPS-PLAN.md)**

- **Three lists:** Left/Right switches between SOMAFM (its stations, most listeners first), PRESETS and GENRES (stations from the free Radio Browser directory, by genre). Up/Down scrolls, OK plays, and Back leaves a genre.
- **Now Playing:** the station, its description, and for SomaFM stations the artist and song, updated every 20 seconds.
- **Keeps playing:** the player lives in the Launcher, so the radio keeps going on the home screen, in Retro Weather and in the other office apps. Retro Weather's own music stays stopped while the radio plays.
- **Retro Weather's ticker:** while the radio plays, it adds "NOW ON RETRO RADIO: [station] ... NOW PLAYING: [artist - title]". New text joins at the end of a pass, so it never jumps.
- **Presets:** up to 6, saved on the TV. Rewind/Fast-forward steps through them, and Play/Pause stops and starts the radio.
- **Settings:** Down ×5 (taps, not a held key, which just scrolls) or OK on the station that's already playing. Add or remove the preset, and **office hours**: stop the radio at a set time (2:00 PM to 7:00 PM, or off; 5:00 PM by default).

**Fixed during testing**
- 2.15.1: opening Retro Radio froze the TV. Two variables had the same name in different case, which BrightScript treats as one.
- 2.15.2: the ✱ key opens the TV's own settings, so the radio's settings moved to OK on the playing station.
- 2.15.4: added Down ×5. 2.15.5: added the 2 and 3 PM stop times.

## 2.14.1 — 2026-11-24
**Added: the IT Ops Board's live pages (milestone M2 of OFFICE-APPS-PLAN.md)**

Five pages rotate (15 seconds each by default), and Left/Right flips them by hand.

1. **Cloud Status:** a lamp, a word and the response time for each service in the office config.
   - Teams, Outlook and Microsoft sign-in are reachability checks. Microsoft 365 has no public status feed, so the TV checks each answers from the office network.
   - Statuspage, Google Workspace, AWS and Azure feeds work too, if added to the config.
2. **Internal Checks:** each internal site (your router in the sample config), with UP or DOWN, the response time, and a bar showing the last hour of checks.
3. **Security Watch:** a Patch Tuesday countdown and the 5 newest entries on CISA's Known Exploited Vulnerabilities list, with dates added and due, and a flag for ones used in ransomware.
4. **World Clocks:** up to 6 clocks from the config, with US and EU daylight saving, each marked TODAY, TOMORROW or YESTERDAY.
5. **Days Since Last Outage:** a big counter, what the last outage was, and the record. It's saved on the TV and can be reset from settings.

**How it behaves**
- **Refresh rates:** services and internal checks every 2 minutes; CISA's list on opening and every 6 hours.
- **Red needs two misses:** a check turns red only after **two misses in a row**. One miss shows yellow "RETRYING", so one slow answer doesn't set off an alarm or reset the counter.
- **When something goes red:**
  - The board jumps to its page and holds it for a minute.
  - Its lamp blinks, and the outage counter resets.
  - The scrolling ticker along the bottom turns red and lists the problem. Otherwise it reads ALL SYSTEMS NORMAL, with Patch Tuesday, the newest CISA entry and the day count.
  - An optional chime sounds once; it's off by default.
- **Settings (Down ×5):** seconds per page, the chime, **Reset days since last outage**, and **Run the Office Test again**.
- **Sample config:** office.example.json now lists Teams, Outlook and Microsoft sign-in.
## 2.13.2 — 2026-11-24
**Added: the office apps' groundwork (milestone M1 of OFFICE-APPS-PLAN.md)**
- **Three new tiles** after Retro Weather: **IT Ops Board**, **Retro Radio** and **Photo Frame**. Each opens full screen in the Retro Weather style with its own header color, and Back returns home.
- **Settings menu:** press Down 5 times in any of the three apps. Changes are saved on the TV.
  - **IT Ops Board:** seconds per page, a chime when something goes red, and **Run the Office Test again**.
  - **Retro Radio:** office hours, the time the radio stops each day (default 5:00 PM, or OFF).
  - **Photo Frame:** seconds per slide, shuffle.
- **Office config file:** RetroWeather\office.local.json (yours, kept out of git) or the sample office.example.json, with cloud services, internal checks, world clocks, slides and radio and photo settings. The IT Ops Board shows which one it read.
- **Radio:** the player lives in the Launcher itself, so music keeps playing on every screen.
  - Retro Radio plays SomaFM's Groove Salad for now.
  - The home screen shows **RADIO: GROOVE SALAD** while it's on.
  - At the office-hours time the radio stops for the day.
- **Retro Weather:** while the radio plays, its own music player stays stopped. A Roku app can play only one thing at a time, so even its silent track knocked the radio off. Play/Pause shows "RETRO RADIO IS PLAYING", and its music comes back when the radio stops.
- **Photo Frame:** finds the photos on a USB stick and shows the first one. The slideshow comes in M4, and the IT Ops Board's pages in M2.
- **Office Test:** the M0 test moved from its own tile into the IT Ops Board's settings.

**Fixed (2.13.1, found on the TV):** opening Photo Frame froze the TV. Roku only allows reading a USB stick from a background task, so Photo Frame now does it in one (PhotoTask).

## 2.12.4 — 2026-11-24
**Office Test (temporary, milestone M0):** a test tile that checked, on the TV itself, the status feeds, CISA's vulnerability list, web checks, SomaFM and Radio Browser, both radio streams, and a USB stick. Everything passed once the test read the stick's top level as ext1:/ (2.12.3 used ext1: and found no photos). Results are in OFFICE-APPS-PLAN.md.
## 2.12.2 — 2026-11-24
**Fixed:** on the Tropical Update page, the National Hurricane Center's 7-day outlook map ran past the bottom of the panel, over its border. It's now 795x600, the map's own shape, and sits inside the border with an even margin.

## 2.12.1 — 2026-11-23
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

## 2.11.4 — 2026-11-16
**Changed**
- **Pensacola Bay Tides:** the curve now looks smooth, like the Shield and phone versions. It used to look blocky and pixelated.
  - The line is 96 short segments, each tilted to follow the curve.
  - The water underneath is 2-pixel strips instead of 8-pixel blocks.

## 2.11.3 — 2026-11-16
**Added**
- **DIM NOW** switch in the engineer's menu: dims the screen right away, at the Night Dimming level, whatever the time. It stays on until you switch it off.
  - Switching it on while Night Dimming is Off sets the level to 55%.
  - The menu rows are a little closer together so all 14 fit.

**Fixed**
- **Pensacola Bay Tides:** the curve looked like a dotted line and the water under it was too faint to see.
  - The curve is now drawn as one connected line, even where it's steep.
  - The fill underneath is brighter, with no gaps between columns.

## 2.11.1 — 2026-11-16
**Added (in Retro Weather)**
- **Dimmer settings** in the engineer's menu, saved on each device:
  - **Night dimming:** Off / 25% / 40% / 55% (the default) / 70% / 85%.
  - **Dim starts:** 8 PM to midnight, or Sunset.
  - **Dim ends:** 5 AM to 8 AM, or Sunrise.
  - The quiet hours for the hourly voice and the night data savings follow the same hours. With dimming off, those still use 11 PM to 6 AM.
- **Four more holidays**, each with its own header: **Easter**, **Memorial Day** ("WE REMEMBER"), **Labor Day** and **Veterans Day** ("THANK YOU, VETERANS").

**Changed**
- **Holiday windows:** every holiday's header now starts **14 days before** and runs through the day itself. When two overlap, the nearer one wins.
- **Holiday countdown:** the middle of the header shows it ("THANKSGIVING / IN 10 DAYS", "TOMORROW", then "HAPPY THANKSGIVING!" on the day).
  - It takes turns every 10 seconds with the hurricane-season countdown.
  - The ticker says "10 DAYS UNTIL THANKSGIVING".
- **High Scores** rows show the month and day ("1ST  AUG 18  98°") instead of just the month.

**Art:** the new holiday headers come from `tools/make_effects.ps1`.

## 2.10.1 — 2026-11-13
**Faster, lighter (in Retro Weather; nothing looks different)**
- **Radar and satellite load only when needed.**
  - They used to reload all 19 pictures every 10 minutes, around the clock, about 280 MB a day.
  - Now the pictures load just before their page comes up, and only frames that are new since last time are downloaded.
- **Each source refreshes only as often as it changes:**
  - Current conditions, forecast and alerts: every refresh (10 minutes, or 2 in storm mode).
  - METAR: 10 minutes. Regional observations: 20.
  - Kp, air quality, marine and tropical: 30. Surf zone and flight restrictions: 60.
  - Tides and High Scores: once a day.
  - OK and "Refresh data now" still fetch everything.
- **Flight restrictions:** the FAA service is asked only for restrictions near Milton, not the whole country (about 700 bytes instead of 71 KB, and much less work for the TV).
- **Night mode for data:** from 11 PM to 6 AM, while the screen is dimmed:
  - The weather refreshes every 30 minutes.
  - Radar and satellite leave the rotation, unless storm mode is on.
- **Less graphics memory:** the rain, fog, CRT scanline, vignette and arcade-logo images load only while they're switched on, and are released when they're off.
- **Song videos:** the hidden picture is now a 64×48 black frame shown once a second. The song files are 33% smaller (18.9 MB → 12.7 MB), but the package only shrinks 0.2 MB (12.7 → 12.5 MB), because the zip was already compressing the old black frames.
  - The music stays at 96 kbps; Windows' audio encoder can't go lower.

## 2.9.2 — 2026-11-13
**Fixed**
- Opening the engineer's menu with ✱ ×5 also turned on Roku's Audio Guide screen reader, because four quick ✱ presses are a Roku system shortcut.
  - The menu now opens with **Down pressed 5 times within 3 seconds**, the same as on the Shields.
  - ✱ no longer counts toward opening it. One press of ✱ (or Back) still closes the menu.
  - The cheat code has only two Downs, so it doesn't open the menu.

## 2.9.1 — 2026-11-12
**Added (in Retro Weather): secrets for gamers**
- **Konami Code:** ↑ ↑ ↓ ↓ ← → ← → Rewind Fast-Forward. Rewind and Fast-Forward stand in for B and A.
  - It plays an original 8-bit power-up jingle and shows "CHEAT ACTIVATED - 30 LIVES ADDED".
  - Left/Right presses inside the code don't flip pages.
- **Arcade Mode** (unlocked by the code, remembered between launches):
  - CRT scanlines and darkened screen edges.
  - Pixel-art weather icons, a pixel "RETRO WEATHER" logo, and a cabinet-style header.
  - "INSERT COIN ..." at the start of the ticker.
  - An original chiptune, *Pixel Pressure System*, added as song 5.
  - A **High Scores** page: the year's 5 hottest, coldest, wettest and windiest days, with the month as the "initials". Data comes from Open-Meteo's archive, once a day.
  - A fake system boot screen at launch ("RETRO WEATHER SYSTEMS © 1986 ... PRESS START"). Any button skips it.
  - Entering the code again shows "CHEATER! LIVES ALREADY MAXED - ARCADE OFF" and turns Arcade Mode off.
- **Engineer's menu:** press ✱ (Options) 5 times within 3 seconds.
  - **Diagnostics:** each data source's status and last-update time, version, uptime and next refresh.
  - **Settings:** hourly voice on/off, page time (0.5x–2x), Arcade Mode, and show or hide any page.
  - **Previews:** storm mode, any holiday header, rain / heavy rain / fog / lightning.
  - **Tests:** the hourly voice, the alert chime and voice, and an immediate data refresh.
  - Back or ✱ closes it.
- **Smaller nods:**
  - At 3:00 AM, a "CONTINUE? 10... 9..." countdown appears in the corner for 10 seconds.
  - On Nov 30, the hurricane banner reads "GAME OVER / THANKS FOR PLAYING".

**Changed**
- The alert test moved from a single ✱ press into the engineer's menu.

**Art and sound:** `tools/make_arcade.ps1` makes the pixel icons, logo, header, CRT overlays, chiptune and jingle.

## 2.8.1 — 2026-11-12
**Added (in Retro Weather)**
- **Storm mode:** when NWS issues one of these warnings for Milton, storm mode turns on: Tornado, Severe Thunderstorm, Flash Flood, Hurricane, Tropical Storm, Extreme Wind or Storm Surge (or a Tornado / Flash Flood Emergency).
  - The header turns red, and the badge names the warning.
  - The rotation becomes mostly the alert page and the radar.
  - It checks for updates every 2 minutes. It ends when the warning expires.
- **Regional Observations page:** Milton, Pace, Pensacola, Gulf Breeze, Pensacola Beach, Navarre, Crestview, Fort Walton Beach and Mobile.
  - Each town shows temperature, sky, conditions and wind, from Open-Meteo.
- **Pensacola Bay Tides page:** from NOAA station 8729840.
  - The next 4 highs and lows, today's tide curve with a "now" line, and whether the water is rising or falling.
  - The next tide also appears in the ticker.
- **GOES-East Satellite page:** a 2-hour loop (9 frames) of the Gulf Coast, from Iowa Environmental Mesonet.
  - Visible light by day, infrared at night.
- **Drone TFRs:** a "TFRS (40 MI)" row on the Part 107 page, using the FAA TFR map service and each NOTAM's dates.
  - In effect here makes the status NO-GO; active nearby makes it CAUTION.
  - Restrictions within the next 7 days are listed and appear in the ticker.
- **Hourly voice:** "It's 2 o'clock in Milton. 76 degrees and clear." on the hour.
  - There's no chime, and the music mutes briefly.
  - It stays quiet during night dimming (11 PM–6 AM).
- **Weather-reactive background:** rain, fog or lightning flicker behind the panels, matching current conditions.
- **Seasonal themes:** header colors for New Year, Mardi Gras (two weeks before Fat Tuesday), Valentine's Day, St. Patrick's Day, July 4th, Halloween, Thanksgiving week and Christmas.
  - Greetings appear in the ticker on the day itself.
- **Hurricane-season countdown:** shown in the middle of the header (the alert badge replaces it during alerts) and in the ticker.

**Art:** `tools/make_effects.ps1` draws the holiday and storm headers and the rain and fog images.

## 2.7.1 — 2026-11-09
**Added (in Retro Weather)**
- Two more of the owner's songs:
  - **Song 3: Radar Room**, 4:00
  - **Song 4: The Room Behind the Radar Room**, 3:24
- Play/Pause cycles: **All songs → Off → Song 1 → 2 → 3 → 4**. "All songs" includes all four.

**Changed**
- The song-name banner is wider, so the longer title fits.

## 2.6.1 — 2026-11-09
**Changed (in Retro Weather)**
- Removed the three generated jazz loops: *Gulf Breeze Forecast*, *Pensacola Pier* and *Midnight Radar*.
  Their files are kept in `RetroWeather\sounds\retired`.
- *Overnight Forecast (1996)* is now **Song 1**, and *Slight Showers (1994)* is now **Song 2**.
- Play/Pause cycles: **All songs → Off → Song 1 → Song 2**.
- If a removed song was the saved choice, the music goes back to All songs.

## 2.5.1 — 2026-11-06
**Changed**
- The home screen background is now the owner's lake photo (`images/launcher_bg_lake.jpg`),
  dimmed slightly so the app tiles stay readable. It's also the splash screen.

## 2.4.1 — 2026-11-06
**Added (in Retro Weather)**
- Two of the owner's own songs:
  - **Song 4: Overnight Forecast (1996)**, 3:47
  - **Song 5: Slight Showers (1994)**, 3:33
  They are full-length tracks, so each plays once per turn instead of looping twice.
- Play/Pause now cycles through seven settings: **All songs → Off → Song 1 → 2 → 3 → 4 → 5**. "All songs" includes all five.

**Changed**
- The package grew to 8.9 MB. The original files are kept in the project (`sounds/`) but aren't packaged.

**Verified:** the package installed, and both new songs play.

## 2.3.2 — 2026-11-06
**Fixed**
- The app froze after a spoken alert. The speech code called `IsSpeaking()`, which Roku's
  text-to-speech doesn't have, so the app stopped in the debugger. It now waits about as long
  as the message takes to say, and a 40-second backup timer brings the music back regardless.

**Verified:** the ✱ test plays the chime and the voice, the app keeps running, and the music returns.

## 2.3.1 — 2026-11-06
**Added (in Retro Weather)**
- **Tropical Update page:**
  - the National Hurricane Center 7-day Atlantic outlook map
  - active storms with wind speed, distance and direction from Milton, and movement
  - each disturbance's 2-day and 7-day formation chances
  - a hurricane-season countdown
- **Beach & Marine page** for Pensacola Beach and Navarre Beach:
  - wave height and period, and water temperature (Open-Meteo Marine)
  - rip current risk, color-coded, plus surf height and next tide, from the NWS Mobile surf zone forecast
  - UV index now and its peak today
- **Air quality** (US AQI) row on Current Conditions. Pollen isn't available: there is no free, keyless US source.
- **Moon phase** on the Almanac page for today and tomorrow.
- **Night dimming:** the screen darkens to about half brightness from 11 PM to 6 AM.
- **Alert chime and spoken warnings:** for a new NWS alert, the music mutes, an original three-note chime plays,
  and the TV reads the headline aloud with Roku's text-to-speech. Each alert is announced once,
  remembered between launches. The screensaver stays silent.
- **✱ button** runs an alert-system test.
- The ticker adds air quality, Gulf water temperature, rip current risk and active tropical systems.

**Known issue:** the app froze after the spoken alert. Fixed in 2.3.2.

**Tools:** `tools/make_chime.ps1` makes the chime.

## 2.2.1 — 2026-11-06
**Fixed**
- Retro Weather went black after several minutes, because the TV treated it as idle and started the screensaver.

**Changed**
- The music now plays as a hidden video: a black picture with the jazz as the soundtrack,
  in a tiny player behind the weather screen. Roku never starts the screensaver while video plays.
- With the music set to Off, a 20-second silent black video loops instead, so the screen still stays on.
- Each song video plays its loop twice. In "All songs", each video plays once, then the next takes over.
- The songs are compressed (AAC in MP4), so the package dropped from 5.7 MB to 3.6 MB. The WAV masters stay out of the package.

**Verified:** Retro Weather stays on past the screensaver wait time, with music playing.

**Tools:** `tools/make_videos.ps1` makes the videos with the encoder built into Windows.

## 2.1.2 — 2026-11-06
**Fixed**
- The screensaver showed only a black screen. It loaded the whole launcher and then tried to
  open Retro Weather inside it, and nothing was ever drawn.

**Changed**
- The screensaver now has its own lightweight scene that shows Retro Weather directly.
- The screensaver is silent. Music plays only when Retro Weather is opened from the launcher.
- Each screensaver startup step is logged to the screensaver debug console (port 8087).

**Verified:** the screensaver preview shows the weather.

**Setup:** Settings → Theme → Screensavers → **Launcher**, so the TV shows the weather instead of going black when idle.

## 2.1.1 — 2026-11-05
**Added (in Retro Weather)**
- Two new original songs, *Pensacola Pier* and *Midnight Radar*.
- Play/Pause now cycles through five settings: **All songs → Off → Song 1 → Song 2 → Song 3**. The choice is remembered.

**Verified:** the package (5.7 MB) installed, and all three songs load and play on the TV.

## 2.0.3 — 2026-11-05
**Changed**
- Apps open directly through Roku's built-in app launcher. The TV's remote-control service
  refuses requests from apps on the TV itself (403 Forbidden), so those calls were removed.
- The launcher no longer asks the TV for its app list. It uses a fixed list with built-in icons.
- It no longer needs **Control by mobile apps**, so that setting can be returned to Default.

**Removed**
- **Aquatic Life** tile, because the app will be discontinued on December 1, 2026.

**Fixed**
- Compiler warning about an unused variable.

**Tiles:** Retro Weather, Plex, Movies Anywhere, YouTube, Jellyfin, Backdrops.

## 2.0.2 — 2026-11-05
**Fixed**
- Only the Retro Weather tile appeared, because the TV refused to share its app list.

**Added**
- App icons built into the package, so all tiles show immediately.
- A fallback that opens apps through Roku's built-in app launcher. This is the route that works on this TV.
- Logging of every app-opening attempt to the debug console.

**Verified:** YouTube opened from the launcher.

## 2.0.1 — 2026-11-05
**Initial release**
- A minimal dark design:
  - large clock and date at top left
  - Milton temperature and conditions at top right
  - a red line only when an NWS alert is active
- A 4-across grid of app tiles. The selected tile lifts with a thin white ring, and the others are dimmed.
- Only the selected app's name is shown at the bottom.
- Retro Weather opens inside the launcher. Back returns to the grid.
- Efficient:
  - the clock redraws only once a minute
  - the header weather is a small request every 10 minutes
  - the launcher's timers pause while Retro Weather is open
- Includes all Retro Weather 1.2.1 features. The weather screen became a component inside the launcher.

**Known issue:** the app list came from the TV's remote-control service, which refused the request. Fixed in 2.0.2.

---

### Adding or removing apps
Edit the app list near the top of `components/Launcher.brs`. Each app needs its Roku channel ID,
its name, and its icon at `images/app_<id>.png` (290×218). Then rebuild with `tools/build.ps1`.

### Limits set by Roku
- The Roku home screen can't be replaced, and no app can start automatically at power-on.
- Leaving an app returns you to the Roku home screen, not to the launcher.
- Developer mode must stay on, or the launcher is removed.
