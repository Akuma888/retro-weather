# Retro Weather — Change Log

A 90s-style weather channel for the 43" onn. Roku TV (model P310X, Roku OS 15.3.4),
installed as a developer ("sideloaded") app. Package: `RetroWeather.zip`.

Version numbers are shown as the TV reports them: major.minor.build.

| Version | Date | Status on TV |
|---|---|---|
| 1.13.2 | 2026-11-24 | Built, **not yet installed or tested** (the Launcher is installed instead) |
| 1.13.1 | 2026-11-23 | Built, **not yet installed or tested** (the Launcher is installed instead) |
| 1.12.1 | 2026-11-16 | Built, **not yet installed or tested** (the Launcher is installed instead) |
| 1.11.1 | 2026-11-13 | Built, never installed |
| 1.10.1 | 2026-11-12 | Built, never installed |
| 1.9.1 | 2026-11-12 | Built, never installed |
| 1.8.1 | 2026-11-09 | Built, never installed |
| 1.7.1 | 2026-11-09 | Built, never installed |
| 1.6.1 | 2026-11-06 | Built, never installed |
| 1.5.2 | 2026-11-06 | Built, never installed |
| 1.4.1 | 2026-11-06 | Built, never installed |
| 1.3.2 | 2026-11-06 | Built, never installed |
| 1.3.1 | 2026-11-05 | Built, never installed |
| 1.2.1 | 2026-11-05 | Installed and verified; replaced by Launcher 2.0.1 |
| 1.1.2 | 2026-11-05 | Installed and verified |
| 1.1.1 | 2026-11-05 | Installed and verified |
| 1.0.1 | 2026-11-05 | Installed and verified |

---

## 1.13.2 — 2026-11-24
**Fixed:** on the Tropical Update page, the National Hurricane Center's 7-day outlook map ran past the bottom of the panel, over its border. It's now 795x600, the map's own shape, and sits inside the border with an even margin.

## 1.13.1 — 2026-11-23
**Added** (same as Launcher 2.12.1): clouds as a weather effect, also shown for snow.

See CHANGELOG-Launcher.md, 2.12.1, for details.

## 1.12.1 — 2026-11-16
**Added and changed** (same as Launcher 2.11.1)
- Dimmer settings
- Easter, Memorial Day, Labor Day and Veterans Day
- 14-day holiday countdowns
- High Scores with month and day

See CHANGELOG-Launcher.md, 2.11.1, for details.

## 1.11.1 — 2026-11-13
**Changed** (same as Launcher 2.10.1)
- Downloads radar and satellite pictures only when they're needed.
- Refreshes each source only as often as it changes.
- Asks the FAA only for nearby flight restrictions.
- Night mode for data.
- Loads overlay images only while they're on.
- Smaller song files.

See CHANGELOG-Launcher.md, 2.10.1, for details.

## 1.10.1 — 2026-11-12
**Added** (same as Launcher 2.9.1)
- Konami Code and Arcade Mode
- High Scores page
- Boot screen
- Engineer's menu (✱ five times)
- The 3 AM "continue?" countdown
- The Nov 30 "GAME OVER" banner

See CHANGELOG-Launcher.md, 2.9.1, for details.

## 1.9.1 — 2026-11-12
**Added** (same as Launcher 2.8.1)
- Storm mode
- New pages: Regional Observations, Pensacola Bay Tides, GOES-East Satellite
- Drone flight restrictions (TFRs)
- Hourly voice announcement
- Weather-reactive background
- Seasonal and holiday headers
- Hurricane-season countdown

See CHANGELOG-Launcher.md, 2.8.1, for details.

## 1.8.1 — 2026-11-09
**Added**
- **Song 3: Radar Room** and **Song 4: The Room Behind the Radar Room**, the owner's own tracks.
- Play/Pause cycles: All songs → Off → Song 1 → 2 → 3 → 4.
- The song-name banner is wider, so the longer title fits.

## 1.7.1 — 2026-11-09
**Removed**
- The three generated jazz loops: *Gulf Breeze Forecast*, *Pensacola Pier* and *Midnight Radar*.
  Their files are kept in `RetroWeather\sounds\retired` (not packaged).

**Changed**
- *Overnight Forecast (1996)* is now **Song 1**, and *Slight Showers (1994)* is now **Song 2**.
- Play/Pause cycles: All songs → Off → Song 1 → Song 2.
- If song 3, 4 or 5 was the saved choice, the music goes back to All songs.
- The package is about 5 MB smaller.

## 1.6.1 — 2026-11-06
**Added**
- Song 4, *Overnight Forecast (1996)*, and Song 5, *Slight Showers (1994)*: the owner's own tracks.
- Play/Pause now cycles: All songs → Off → Song 1 → 2 → 3 → 4 → 5.

**Changed**
- The package is 8.7 MB.

## 1.5.2 — 2026-11-06
Same Retro Weather as Launcher 2.3.2. The full details are in the Launcher change log.

**Added**
- Tropical Update page and Beach & Marine page.
- Air quality on Current Conditions, and moon phase on the Almanac page.
- Night dimming from 11 PM to 6 AM.
- Alert chime and spoken warnings. The ✱ button runs a test.

**Fixed**
- The freeze after a spoken alert, found in Launcher 2.3.1.

## 1.4.1 — 2026-11-06
**Changed**
- Same keep-awake change as Launcher 2.2.1: the music plays as a hidden video, so the TV never goes
  idle while Retro Weather is open. With the music off, a silent video loops instead.
- The package is smaller: 3.4 MB, down from 5.5 MB.

## 1.3.2 — 2026-11-06
**Changed**
- The screensaver uses the same silent screensaver scene as Launcher 2.1.2, which was verified there to fix the black screen.
- No music in screensaver mode.

## 1.3.1 — 2026-11-05
Standalone build of the same Retro Weather that runs inside Launcher 2.1.1.

**Added**
- Two new original songs:
  - *Pensacola Pier*: bossa nova, 96 BPM, E♭ major, 40.0 s loop
  - *Midnight Radar*: late-night ballad, 72 BPM, D minor, 53.3 s loop
- Play/Pause now cycles through five settings: **All songs → Off → Song 1 → Song 2 → Song 3**.
  - In "All songs", each song plays twice through, then the next takes over, with a "NOW PLAYING" notice.
- The chosen setting is remembered between launches. The old on/off setting carries over.

**Changed**
- The song 1 file was renamed from `jazz.wav` to `jazz1.wav`. The audio is unchanged.
- All three songs are matched in loudness.
- The music notice is wider so song titles fit.
- The weather code is now shared with the Launcher, so fixes apply to both.

**Known limits**
- The package is 5.5 MB because of the three uncompressed songs.

## 1.2.1 — 2026-11-05
**Added**
- Background music: *Gulf Breeze Forecast*, an original smooth-jazz loop (88 BPM, F major, 43.6 s).
  It was composed and generated with code; no samples are used.
- Play/Pause turns the music on or off, with an on-screen notice. The choice is remembered.
- The ticker mentions the music button.

## 1.1.2 — 2026-11-05
**Fixed**
- The Part 107 page showed "METAR UNAVAILABLE" after a temporary server error at aviationweather.gov.

**Changed**
- Every web request now tries up to 3 times, with a 15-second timeout.
- The last good METAR and Kp index are kept if a refresh can't get new ones.
- Failed requests are logged to the TV's debug console (port 8085).

## 1.1.1 — 2026-11-05
**Added**
- **Severe weather alerts** from the National Weather Service for Milton. While one is active:
  - a flashing header badge appears
  - an alert page goes first in the rotation
  - the ticker turns red
- **Santa Rosa County radar**: a 10-frame, 45-minute NEXRAD loop from the Iowa Environmental Mesonet, with a Milton marker.
- **Hourly forecast**: the next 12 hours.
- **Part 107 flight conditions** with a GO / CAUTION / NO-GO verdict:
  - METAR from NAS Whiting Field (KNSE), or Pensacola (KPNS) as a fallback
  - ceiling, lowest clouds and visibility (3 SM minimum)
  - surface wind and gusts, plus wind at 400 ft
  - Kp index
  - civil twilight
  - checks for rain, storms, severe alerts and cold batteries
- The drone status is shown in the ticker.

**Advisory thresholds:** gusts of 20 mph mean caution and 30 mph mean no-go. Clouds below 900 ft mean caution, and below 600 ft mean no-go.

## 1.0.1 — 2026-11-05
**Initial release**
- 90s broadcast look:
  - blue scanline background
  - header with a live clock
  - cartoon weather icons
  - scrolling yellow ticker
- Pages: Current Conditions, Local Forecast, Extended Forecast (5 days), Almanac.
- Location fixed to **Milton, FL 32570**, because the IP lookup reported Chicago on Starlink.
- Refreshes every **10 minutes** from Open-Meteo. No API keys and no tokens.
- Remote: Left/Right change pages, OK refreshes. Pages rotate every 10 seconds.
- Can be chosen as the TV's screensaver.

---

### Data sources (all free, no keys)
| Data | Source |
|---|---|
| Forecast, hourly, wind at 400 ft | Open-Meteo |
| Alerts | National Weather Service (api.weather.gov) |
| METAR | aviationweather.gov |
| Kp index | NOAA Space Weather Prediction Center |
| Radar | Iowa Environmental Mesonet |
