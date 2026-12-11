# Phone widget and closed-app alerts — Plan

Status: **P1, P2 and P3 done** (phone 1.9.0, 2026-12-11): background check, widget and alert notifications. The test notification is verified on the tablet. Next: P4, a day-long battery check on the phone.

## Goal

1. **A home-screen widget:** the temperature, condition icon, high and low, and town, in Retro Weather's look, without opening the app. Tapping it opens Retro Weather.
2. **Weather warnings when the app is closed:** a phone notification for National Weather Service warnings at your location. Tapping it opens Retro Weather on its alert page.

## How the phone app works today (checked in the code)

- **The app is a web page in a WebView.** `MainActivity.java` hosts it, and `WeatherDream.java` is the screen saver. Everything the page shows is fetched and drawn by `app.js`, and only while the app is open.
- **Nothing runs when the app is closed.** A widget and closed-app alerts both need Android code of their own that runs in the background, separate from the web page.
- **The build uses only Android's own built-in tools** (`tools/build_shield.ps1`). It has no Android Studio and no add-on libraries such as AndroidX or WorkManager. So the background work uses Android's built-in job scheduler, which has done this since Android 5.
- **Location:** the app asks for location only while it's open (phone build only). The Shield build stays fixed on Milton and gets none of this; Android TV has no widgets.

## Recommended design

### One background check, two uses

**A new `BackgroundCheck` job** runs about every 15 minutes, the shortest Android allows, and only when there's a network. Each run does two things:
- **Weather for the widget:** Open-Meteo current conditions and today's high and low, fetched at most every 30 minutes.
- **Alerts for notifications:** the National Weather Service's active alerts for your location, fetched every run.

This keeps the battery cost to one small check every 15 minutes instead of two.

**Limits to know about:**
- **Timing:** Android decides the exact timing. While the phone sits idle (Doze), checks can be pushed back, sometimes 30 to 60 minutes overnight. So these notifications are a convenience, not a life-safety system.
- **The phone's built-in emergency alerts** (Wireless Emergency Alerts) already announce Tornado and Flash Flood warnings at once. Keep those turned on.

### Location while the app is closed

Android only gives an app the phone's location in the background if you choose **"Allow all the time"**. Two ways to handle it:
- **(Recommended) The last place the app saw:** each time you open Retro Weather, it saves where you are. The widget and alerts use that place. There's no extra permission prompt, but if you travel and don't open the app, they keep showing the old town.
- **Follow the phone everywhere:** ask for "Allow all the time". It's always current, but Android shows a stronger permission screen and a reminder now and then that the app uses location in the background.

### Widget (milestone P2)

- **Look:** Retro Weather's dark blue panel with a yellow border, the big temperature, the pixel condition icon (the app's own `px_*.png` art), the town, "H 72° L 55°", and the time it was last updated.
- **During a weather alert:** a red stripe with the alert name, such as "TORNADO WARNING".
- **Size:** one widget, 4×1 by default, that can be shrunk to 2×1 (temperature and icon only) or stretched to 4×2. A 4×2 adds a 3-day row.
- **Tapping it** opens Retro Weather.
- **Refresh:** from the background check, at most every 30 minutes, and right away whenever the app is opened.

### Alert notifications (milestone P3)

- **What triggers one:** a new NWS alert ID at your location, sent once per alert and never repeated. An alert that's updated, such as an extended warning, notifies again.
- **Notification text:** the alert name and area, for example "Severe Thunderstorm Warning until 4:45 PM — Santa Rosa County". It uses the warning style for warnings and a quieter style for watches and advisories.
- **Android 13 and later** (the S25) needs **notification permission**. The app asks once, the first time alerts are turned on. The tablet is on Android 11 and doesn't need it.
- **Settings in the engineer's menu:**
  - **PHONE ALERTS:** OFF, WARNINGS, or WARNINGS + WATCHES.
  - **QUIET HOURS:** off by default. When on, watches and advisories make no sound overnight; warnings always do.
- **Tapping the notification** opens Retro Weather on its alert page.

## Milestones

| # | What | Done when |
|---|---|---|
| P1 | ✅ **Background check and saved location:** the job, the saved place, and a shared Java weather fetcher. The engineer's menu shows "LAST BACKGROUND CHECK 2:15 PM" | The check runs every ~15 minutes with the app closed (seen in the menu and the log) |
| P2 | ✅ **Widget:** the 4×1 layout plus the 2×1 and 4×2 sizes, the alert stripe, and tap to open | The widget shows on the phone's and tablet's home screens and updates by itself |
| P3 | ✅ **Alert notifications:** the menu settings, notification permission, no repeats, and tap to open the alert page | A test alert from the engineer's menu (TEST PHONE ALERT) notifies with the app closed, and real alerts arrive within about 15 minutes |
| P4 | **Polish:** battery check over a day, change log, version (phone 1.9.0) | A day of use shows normal battery use and no repeats |

All of this is new Java, about 400–600 lines: a job service, a widget provider with its layout, and a notification helper. It also needs new resources (widget layout and drawables) and additions to the phone manifest only. The web page gets a few menu rows and saves the location for the background check.

## Questions for you

1. **Location while closed:** answered: **the last place the app saw.** No background location permission.
2. **Which alerts notify by default:** answered: **warnings only** (warnings plus watches is a menu choice).
3. **Quiet hours:** answered: **off by default**, a menu choice (warnings always sound).
4. **Widget size:** answered: **one resizable widget**, 4×1 by default.
