# Plan: Office apps for the Roku Launcher

Three new tiles for the Launcher on the onn. Roku TV, now in an IT office:

1. **IT Ops Board:** a retro "network operations center" screen.
2. **Retro Radio:** background music for the office.
3. **Photo Frame:** team photos mixed with announcement and security-tip slides.

Status: **M0 to M3 done** (Launcher 2.15.6). Next: M4, the Photo Frame slideshow. Everything here was checked against the Launcher's current code (`RetroWeather/components/Launcher.brs`) and the data feeds were tested from this PC on 2026-11-24.

---

## 1. How they fit into the Launcher

Today the Launcher shows a clock and weather header over a grid of tiles. Retro Weather is a built-in tile that opens as a full-screen view inside the Launcher (`openWeather()`), and Back returns home. The other tiles launch installed Roku channels.

The three new apps work exactly like Retro Weather: built-in tiles that open full-screen views.

| Tile | New files | Opens |
|---|---|---|
| IT Ops Board | `components/OpsBoard.xml/.brs`, `OpsTask.xml/.brs` | Full-screen board that rotates pages |
| Retro Radio | `components/Radio.xml/.brs`, `RadioTask.xml/.brs` | Station list and Now Playing screen |
| Photo Frame | `components/Frame.xml/.brs` | Full-screen slideshow |

**Shared pieces**
- **One look:** the same 90s style as Retro Weather: header bar, blue panels, yellow titles, scrolling ticker, and the same fonts and colors. Each app gets its own header color so you can tell them apart at a glance.
- **Settings menu:** each app has an on-screen settings menu built like Retro Weather's engineer's menu, opened with the same Down-five-times shortcut. It covers things like which pages rotate, radio presets and slide timing. Settings are saved on the TV.
- **Office config file:** things that shouldn't be typed with a remote, like the internal web addresses to check, the slide text and the world clocks, go in one file, `office.local.json`, that's packaged into the Launcher when it's built.
  - It's listed in `.gitignore`, so your internal hostnames never reach GitHub.
  - A sample, `office.example.json`, is committed instead.
- **Radio keeps playing:** the radio's player lives in the Launcher itself, not inside the Radio screen, so music keeps going when you go back home or open the IT Ops Board or Photo Frame.
  - Retro Weather's own music stays off while the radio is on.
  - A **sleep / office hours** setting stops the radio at a set time (for example 5:00 PM) so it isn't left playing overnight.
- **Screen saver choice:** today the Launcher's screen saver shows Retro Weather. A setting will let you pick Retro Weather, the IT Ops Board or the Photo Frame instead.
- **Office location:** Retro Weather is fixed to Milton, FL on the Roku. If the office is elsewhere, its location becomes a setting.

---

## 2. IT Ops Board

A rotating board like Retro Weather's pages (about 15 seconds each). The ticker runs a one-line summary: "ALL SYSTEMS NORMAL ... GITHUB: DEGRADED PERFORMANCE ... 12 DAYS UNTIL PATCH TUESDAY".

### Pages

**Cloud Status:** a grid of the services the office relies on. Each gets a colored lamp: green operational, yellow degraded, orange partial outage, red major outage, blue maintenance. Each lamp shows the service's own one-line status.

| Service | Feed (all tested, free, no sign-in) |
|---|---|
| GitHub, Cloudflare, Zoom, Atlassian (Jira, Confluence) and any other Statuspage-hosted service | `<status site>/api/v2/summary.json` |
| Google Workspace | `google.com/appsstatus/dashboard/incidents.json` |
| AWS | `status.aws.amazon.com/rss/all.rss` |
| Azure | `azure.status.microsoft/en-us/status/feed/` |
| Microsoft 365 | **No public feed.** Its status page is a web app. Options: show Azure's feed as a stand-in, or later connect to your tenant's Service Health through Microsoft Graph. That needs an app registration and a stored secret, so it's left for later. |

**Internal Checks:** your own web services, from `office.local.json`, such as the intranet, the help desk portal and printer web pages.
- The TV asks each one for a response every 2 minutes and shows UP or DOWN, plus how many milliseconds it took to answer.
- A small history bar shows the last hour.
- Only friendly names ("HELP DESK") are shown on screen, never hostnames.
- Limitation: the TV can only check web addresses. It can't ping a server or test non-web ports.

**Security Watch**
- **Newest actively exploited vulnerabilities:** the latest 5 entries on CISA's Known Exploited Vulnerabilities list, showing vendor, product, short name, date added and CISA's due date.
- **Patch Tuesday countdown:** the second Tuesday of each month, computed on the TV.

**World Clocks:** up to 6 clocks for vendors and other offices, from the config file.
- Roku only knows the TV's own time zone and UTC, so each clock is set as a UTC offset plus a daylight-saving rule: US, EU or none.

**Days Since Last Outage:** a big retro counter.
- Reset it from the settings menu.
- It's stored on the TV, along with your record streak.

### Behavior
- **When something goes red:** the board jumps straight to Cloud Status or Internal Checks, the problem lamp blinks, and the ticker turns red, like Retro Weather's storm mode.
- **Chime:** an optional quiet chime plays once, and it's off by default for an office.
- **Refresh rates:**
  - Cloud status every 5 minutes.
  - Internal checks every 2 minutes.
  - The vulnerability list once a day. It's a 1.9 MB file, which is large for a Roku; see the open technical risks.

---

## 3. Retro Radio

A jukebox-style radio with a big Now Playing screen: station name, song and artist, a spinning record or VU-meter animation, and the clock.

### Sources
| Source | What it gives | Notes |
|---|---|---|
| **SomaFM** | About 40 curated, listener-supported, ad-free stations (lounge, ambient, jazz, 80s, focus music) with now-playing song info | Ideal for an office. Station list tested (`somafm.com/channels.json`) |
| **Radio Browser** | A free, open directory of thousands of internet radio stations, searchable by genre or country | Tested. Station quality varies, so only stations you save as presets show up day to day |
| **Plex music** (optional, later) | Your own library | Needs your home Plex server reachable from the office (Plex Remote Access) and a Plex sign-in on the TV using the same PIN approval flow as Spinbox. Bandwidth goes through the office network |

### Using it
- **Presets:** 6 preset buttons on screen. The remote's left and right switch stations, and OK plays or pauses.
- **Browsing:** browse SomaFM, or search Radio Browser by genre.
- **Settings:** office hours (radio stops automatically), start-up volume, and which station plays first.
- **Volume:** only the TV's own volume controls loudness; a Roku app can't change it.

---

## 4. Photo Frame

A full-screen slideshow with a gentle fade or slow zoom between slides, plus a small clock and temperature in the corner.

### Sources
| Source | Notes |
|---|---|
| **USB stick** plugged into the TV | Simplest and most office-friendly: works offline, nothing leaves the building, and you just copy photos onto it. The app reads a `Photos` folder on the stick. To check on your TV: that a sideloaded app can see the USB drive (Roku normally makes it available) |
| **Slides** from the config file | Text slides in the retro style. Examples: "REPORT PHISHING: forward it to …", "LOCK YOUR SCREEN: Windows + L", "GUEST WI-FI: …", "HELP DESK: ext. 1234", plus announcements with optional start and end dates |
| **Plex photos** (optional, later) | A Plex photo album, with the same sign-in and remote-access needs as Plex music |

Google Photos shared albums aren't on the list: Google has no supported way for an app to read a shared album, and workarounds break often.

### Using it
- Photos and slides mix together, for example one slide after every 4 photos.
- Settings cover how long each slide shows (8 to 60 seconds), shuffle, and a quiet-hours dim.
- Each photo is resized to fit the screen before it loads, so big phone photos don't run the TV out of memory.

---

## 5. Milestones

| # | Milestone | Done when |
|---|---|---|
| M0 | **Check the TV** ✅ done (all passed) | A small test build on your TV confirms: the cloud status feeds and the vulnerability list load and parse, a SomaFM station plays, and a USB stick's photos are visible. This decides the open technical risks before the real work |
| M1 | **Launcher groundwork** ✅ done (Launcher 2.13.2, verified on the TV) | The three new tiles appear, the office config file and the shared settings menu work, and the radio player lives at the Launcher level |
| M2 | **IT Ops Board** ✅ done (Launcher 2.14.1, verified on the TV) | All five pages rotate with live data, red alerts take over the board, and the outage counter resets from the menu |
| M3 | **Retro Radio** ✅ done (Launcher 2.15.6, verified on the TV; it also names the station and song in Retro Weather's ticker) | SomaFM and Radio Browser stations play, with presets, now-playing info and office hours; the radio keeps playing across tiles |
| M4 | **Photo Frame** | USB photos and config slides run as a slideshow, with timing and shuffle settings |
| M5 | **Screen saver choice** | Pick Retro Weather, the IT Ops Board or the Photo Frame as the TV's screen saver |
| M6 | Optional | Plex music in the radio, Plex photos in the frame, and Microsoft 365 status through Microsoft Graph |

Each milestone ends with a `Launcher.zip` for you to upload and a change log entry. Rough size: M0 is small; M1 to M4 are each about the size of the Seaside Lane work; M5 is small.

---

## 6. M0 results (2026-11-24, on the onn. Roku TV, Roku OS 15.3.4)
Launcher 2.12.3's temporary OFFICE TEST tile ran every check on the TV.

- **The TV:** model P000X, Roku OS 15.3.4, 488 MB of memory free for apps.
- **Passed (everything, with USB on a retest):**
  - **Cloud status feeds:** GitHub, Cloudflare (224 KB, with 485 components), Zoom (341 components), Google Workspace (30 incidents on file), AWS (38 notices) and Azure. Each loaded in 0.3 to 0.6 seconds. Azure's feed was empty, which is how it looks when there are no current incidents.
  - **CISA's full vulnerability list:** 1,792 entries, newest added 2026-11-23. It downloaded in 0.7 seconds and was read whole in 0.08 seconds, so the fallback isn't needed.
  - **Web checks:** your router answered in 4 ms and Google in 34 ms, so internal checks will be fast.
  - **Radio:** SomaFM listed 51 stations, both playlists gave stream addresses, and both streams played on the TV (MP3 and AAC). In Radio Browser's jazz directory, most stations are MP3 or AAC, which the TV plays; a few are OGG or unknown formats and will be filtered out.
- **USB: passed (Launcher 2.12.4).** The TV found the stick (`ext1:`) and the photo at its top level. The first test read the top level as `ext1:` instead of `ext1:/` and saw nothing; the Photo Frame will use `ext1:/`. **M0 is complete.**
## 7. Open technical risks (settled in M0)
- **Vulnerability list size:** CISA's file is 1.9 MB of JSON, and parsing it all at once may be slow or use too much memory on the TV. Fallback: read only the newest entries out of the text without parsing the whole file.
- **Secure web connections:** Roku needs its certificate bundle set on each web request. Retro Weather already does this, so it should carry over.
- **USB access** from a sideloaded app on this TV model.
- **Station formats:** Roku plays MP3, AAC and HLS streams; a few Radio Browser stations use other formats and will be filtered out.
- **Network:** the TV is on your own private router, so nothing should be blocked by an office filter. M0 still confirms each feed and stream loads.

---

## 8. Questions for you
1. ~~**Permission:**~~ **Answered:** the TV is on your own private network and router, so there's no one else to clear it with.
2. ~~**Cloud services:**~~ **Answered:** Teams and Outlook (Microsoft 365). Microsoft 365 has no public status feed, and you chose **reachability checks only** (no Microsoft Graph app registration). The Cloud Status page checks that Teams, Outlook and Microsoft sign-in answer from the office network. It can't see partial outages on Microsoft's side.
3. **Internal checks:** roughly which internal sites should it watch? Friendly names are enough for now; the addresses go in the config file on this PC.
4. **Location:** where is the office, for Retro Weather? And which time zones should the world clocks show?
5. **Photos:** is a USB stick in the TV okay for photos? Should the Plex options (music and photos) stay on the list for later?
6. **Radio:** what are the office hours for auto-stop, and should it start on a SomaFM station?
7. **Existing tiles:** should Plex, YouTube, Movies Anywhere, Jellyfin and Backdrops stay on the Launcher at work?
