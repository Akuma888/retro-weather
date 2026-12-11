sub init()
    m.WHITE = "0xFFFFFFFF"
    m.YELLOW = "0xFFE14AFF"
    m.CYAN = "0x7FE3FFFF"
    m.RED = "0xFF5A4AFF"
    m.DEG = Chr(176)
    m.NL = Chr(10)
    m.PI = 3.14159265

    ' Part 107 advisory thresholds (mph, feet, statute miles, Kp, percent, F)
    m.LIMITS = {gustCaution: 20, gustNoGo: 30, cloudCaution: 900, cloudNoGo: 600, visMin: 3, kpCaution: 5, precipCaution: 40, cold: 40}

    ' Radar map: Iowa State Mesonet NEXRAD composite centered on Santa Rosa County
    m.RADAR_URL = "https://mesonet.agron.iastate.edu/GIS/radmap.php?width=720&height=620&bbox=-87.78,30.13,-86.28,31.23&layers%5B%5D=nexrad&layers%5B%5D=uscounties&layers%5B%5D=places&ts="
    m.RADAR_FRAMES = 10
    m.HOME = {lat: 30.6604, lon: -87.0473}

    ' GOES-East satellite loop (Iowa Environmental Mesonet): a wider Gulf Coast view, 9 frames 15 minutes apart
    m.SAT_URL = "https://mesonet.agron.iastate.edu/GIS/radmap.php?width=720&height=620&bbox=-90.65,28.01,-83.45,33.31&layers%5B%5D=goes&layers%5B%5D=places"
    m.SAT_FRAMES = 9
    m.SAT_STEP = 15

    ' Storm mode: these NWS warnings switch the rotation to alerts and radar, checked every 2 minutes
    m.STORM_EVENTS = ["Tornado Warning", "Severe Thunderstorm Warning", "Flash Flood Warning", "Hurricane Warning", "Tropical Storm Warning", "Extreme Wind Warning", "Storm Surge Warning", "Tornado Emergency", "Flash Flood Emergency"]
    m.STORM_SHORT = {"Severe Thunderstorm Warning": "SVR T-STORM WARNING", "Tropical Storm Warning": "TROP STORM WARNING", "Flash Flood Emergency": "FLASH FLOOD EMERG."}
    m.stormMode = false
    m.TFR_RANGE = 40

    ' Hourly voice: "It's 7 o'clock in Milton. 51 degrees and clear." (not during night dimming)
    m.HOURLY_VOICE = true
    m.lastVoiceHour = -1
    m.lastMinute = -1
    m.lightning = false

    ' Secret Arcade Mode (Konami Code) and the engineer's menu settings, saved on the TV
    m.settings = CreateObject("roRegistrySection", "RetroWeather")
    m.KONAMI = ["up", "up", "down", "down", "left", "right", "left", "right", "rewind", "fastforward"]
    m.codePos = 0
    m.codeAt = 0
    m.PAGE_TIMES = [0.5, 0.75, 1.0, 1.5, 2.0]
    m.arcade = (m.settings.Read("arcade") = "on")
    m.voiceOn = (m.settings.Read("voice") <> "off")
    ' Rain heads-up: a chime and voice when rain is due within 45 minutes (engineer's menu can turn it off)
    m.rainAlert = (m.settings.Read("rainAlert") <> "off")
    m.rainSoonMins = invalid
    m.rainWarnedAt = 0
    m.lastWetAt = 0
    m.pinned = false
    m.pageTime = 1.0
    pt = m.settings.Read("pageTime")
    for each v in m.PAGE_TIMES
        if pt <> "" and Abs(Val(pt) - v) < 0.01 then m.pageTime = v
    end for
    m.hidden = {}
    for each k in m.settings.Read("hiddenPages").Split("|")
        if k <> "" then m.hidden[k] = true
    end for
    ' Engineer's menu previews: not saved
    m.preview = {storm: false, theme: "", fx: "AUTO"}
    ' Holidays: header art (tools/make_effects.ps1), title color, name, and what the banner and ticker say
    ' on the day itself. Each one's look starts 14 days before and runs through the day.
    m.HOLIDAYS = {
        newyear: {title: "0xFFD700FF", name: "NEW YEAR'S DAY", day: ["HAPPY", "NEW YEAR!"], greeting: "HAPPY NEW YEAR!"},
        mardigras: {title: "0xFFD700FF", name: "MARDI GRAS", day: ["HAPPY", "MARDI GRAS!"], greeting: "HAPPY MARDI GRAS! LAISSEZ LES BONS TEMPS ROULER!"},
        valentine: {title: "0xFFE0ECFF", name: "VALENTINE'S DAY", day: ["HAPPY", "VALENTINE'S DAY!"], greeting: "HAPPY VALENTINE'S DAY!"},
        stpat: {title: "0xD8FFD0FF", name: "ST. PATRICK'S DAY", day: ["HAPPY", "ST. PATRICK'S DAY!"], greeting: "HAPPY ST. PATRICK'S DAY!"},
        easter: {title: "0xFFF6C8FF", name: "EASTER", day: ["HAPPY", "EASTER!"], greeting: "HAPPY EASTER!"},
        memorial: {title: "0xFFFFFFFF", name: "MEMORIAL DAY", day: ["MEMORIAL DAY", "WE REMEMBER"], greeting: "MEMORIAL DAY - HONORING THOSE WHO GAVE THEIR LIVES IN SERVICE"},
        july4: {title: "0xFFFFFFFF", name: "INDEPENDENCE DAY", day: ["HAPPY", "4TH OF JULY!"], greeting: "HAPPY 4TH OF JULY!"},
        labor: {title: "0xFFE2A8FF", name: "LABOR DAY", day: ["HAPPY", "LABOR DAY!"], greeting: "HAPPY LABOR DAY!"},
        halloween: {title: "0xFFB000FF", name: "HALLOWEEN", day: ["HAPPY", "HALLOWEEN!"], greeting: "HAPPY HALLOWEEN!"},
        veterans: {title: "0xFFE9A0FF", name: "VETERANS DAY", day: ["VETERANS DAY", "THANK YOU, VETERANS"], greeting: "VETERANS DAY - THANK YOU TO ALL WHO SERVED"},
        thanks: {title: "0xFFE2A8FF", name: "THANKSGIVING", day: ["HAPPY", "THANKSGIVING!"], greeting: "HAPPY THANKSGIVING!"},
        xmas: {title: "0xFFFFFFFF", name: "CHRISTMAS", day: ["MERRY", "CHRISTMAS!"], greeting: "MERRY CHRISTMAS!"}
    }
    m.THEME_KEYS = ["", "newyear", "mardigras", "valentine", "stpat", "easter", "memorial", "july4", "labor", "halloween", "veterans", "thanks", "xmas"]
    ' Night dimming: how dark, and when it starts and ends (an hour, or sunset / sunrise)
    m.DIM_LEVELS = [0, 0.25, 0.4, 0.55, 0.7, 0.85]
    m.DIM_STARTS = ["20", "21", "22", "23", "0", "sunset"]
    m.DIM_ENDS = ["5", "6", "7", "8", "sunrise"]
    m.dimLevel = 0.55
    lv = m.settings.Read("dimLevel")
    for each v in m.DIM_LEVELS
        if lv <> "" and Abs(Val(lv) - v) < 0.01 then m.dimLevel = v
    end for
    m.dimStart = "23"
    for each v in m.DIM_STARTS
        if m.settings.Read("dimStart") = v then m.dimStart = v
    end for
    ' Dim now: dim the screen right away, whatever the time (stays on until it's switched off)
    m.dimNow = (m.settings.Read("dimNow") = "on")
    m.dimEnd = "6"
    for each v in m.DIM_ENDS
        if m.settings.Read("dimEnd") = v then m.dimEnd = v
    end for
    m.FX_CHOICES = ["AUTO", "PARTLY CLOUDY", "CLOUDY", "RAIN", "HEAVY RAIN", "FOG", "SNOW", "LIGHTNING", "NONE"]
    m.srcStatus = {}
    m.lastFetch = {}
    m.forceFetch = false
    m.lastNight = isNight()
    m.radarKeys = []
    m.satKeys = []
    m.startSecs = CreateObject("roDateTime").AsSeconds()
    m.nextRefreshSecs = 0
    m.engOpen = false
    m.engCol = 0
    m.engRow = 0
    m.downPresses = []
    m.pressClock = CreateObject("roTimespan")

    m.pages = m.top.findNode("pages")
    m.pageTitle = m.top.findNode("pageTitle")
    m.pinLabel = m.top.findNode("pinLabel")
    m.status = m.top.findNode("status")
    m.locLabel = m.top.findNode("location")
    m.clock = m.top.findNode("clock")
    m.dateLabel = m.top.findNode("date")
    m.alertBadge = m.top.findNode("alertBadge")
    m.ticker = m.top.findNode("ticker")
    m.tickerBg = m.top.findNode("tickerBg")
    m.tickerAnim = m.top.findNode("tickerAnim")
    m.tickerInterp = m.top.findNode("tickerInterp")
    m.tickerLoop = m.top.findNode("tickerLoop")
    m.tickerLoop.observeField("fire", "onTickerLoop")
    m.clockTimer = m.top.findNode("clockTimer")
    m.pageTimer = m.top.findNode("pageTimer")
    m.refreshTimer = m.top.findNode("refreshTimer")
    m.radarTimer = m.top.findNode("radarTimer")
    m.satTimer = m.top.findNode("satTimer")
    m.header = m.top.findNode("header")
    m.title = m.top.findNode("title")
    m.badgeText = m.top.findNode("badgeText")
    m.season = m.top.findNode("season")
    m.season1 = m.top.findNode("season1")
    m.season2 = m.top.findNode("season2")
    m.fxRain = m.top.findNode("fxRain")
    m.fxFog = m.top.findNode("fxFog")
    m.fxCloud = m.top.findNode("fxCloud")
    m.cloudAnim = m.top.findNode("cloudAnim")
    m.rainAnim = m.top.findNode("rainAnim")
    m.fogAnim = m.top.findNode("fogAnim")
    m.flashAnim = m.top.findNode("flashAnim")
    m.flashTimer = m.top.findNode("flashTimer")
    m.flashTimer.observeField("fire", "onFlash")
    m.logo = m.top.findNode("logo")
    m.crt = m.top.findNode("crt")
    m.powerup = m.top.findNode("powerup")
    m.continueBox = m.top.findNode("continue")
    m.continueNum = m.top.findNode("continueNum")
    m.eng = m.top.findNode("eng")
    m.engBody = m.top.findNode("engBody")
    m.boot = m.top.findNode("boot")
    m.bootText = m.top.findNode("bootText")
    m.bootStart = m.top.findNode("bootStart")
    m.bootTimer = m.top.findNode("bootTimer")
    m.blinkTimer = m.top.findNode("blinkTimer")
    m.bootTimer.observeField("fire", "onBootStep")
    m.blinkTimer.observeField("fire", "onBlink")

    ' Night dimming: darken the screen from 11 PM to 6 AM
    m.DIM = {startHour: 23, endHour: 6, level: 0.55}
    m.dimmer = m.top.findNode("dimmer")

    ' Alert chime, then the headline read aloud (SpeechTask); music is muted meanwhile
    m.chime = m.top.findNode("chime")
    m.speakTimer = m.top.findNode("speakTimer")
    m.unmuteTimer = m.top.findNode("unmuteTimer")
    m.speakTimer.observeField("fire", "onSpeakTimer")
    m.unmuteTimer.observeField("fire", "unmuteMusic")

    m.pageDefs = {
        alert: {title: "WEATHER ALERT", secs: 15},
        current: {title: "CURRENT CONDITIONS", secs: 10},
        regional: {title: "REGIONAL OBSERVATIONS", secs: 12},
        hourly: {title: "HOURLY FORECAST", secs: 10},
        radar: {title: "SANTA ROSA COUNTY RADAR", secs: 16},
        satellite: {title: "GOES-EAST SATELLITE", secs: 14},
        tropical: {title: "TROPICAL UPDATE", secs: 14},
        beach: {title: "BEACH & MARINE", secs: 12},
        tides: {title: "PENSACOLA BAY TIDES", secs: 12},
        scores: {title: "HIGH SCORES", secs: 14},
        zone: {title: "LOCAL FORECAST", secs: 10},
        extended: {title: "EXTENDED FORECAST", secs: 10},
        drone: {title: "PART 107 FLIGHT CONDITIONS", secs: 15},
        almanac: {title: "ALMANAC", secs: 10}
    }
    m.groups = {
        alert: buildAlert(),
        current: buildCurrent(),
        regional: buildRegional(),
        hourly: buildHourly(),
        radar: buildRadar(),
        satellite: buildSatellite(),
        tropical: buildTropical(),
        beach: buildBeach(),
        tides: buildTides(),
        scores: buildScores(),
        zone: buildZone(),
        extended: buildExtended(),
        drone: buildDrone(),
        almanac: buildAlmanac()
    }
    m.ALL_PAGES = ["current", "regional", "hourly", "radar", "satellite", "tropical", "beach", "tides", "zone", "extended", "drone", "almanac"]
    ' Storm mode shows mostly the warning and the radar
    m.stormOrder = ["alert", "radar", "current", "alert", "radar", "satellite", "alert", "radar", "hourly"]
    m.order = baseOrder()
    m.pageIdx = 0
    m.data = invalid
    m.task = invalid
    m.alertActive = false
    m.radarStep = 0

    m.clockTimer.observeField("fire", "tickClock")
    m.pageTimer.observeField("fire", "nextPage")
    m.refreshTimer.observeField("fire", "startFetch")
    m.radarTimer.observeField("fire", "onRadarTick")
    m.satTimer.observeField("fire", "onSatTick")
    m.satStep = 0
    m.clockTimer.control = "start"
    tickClock()
    applyTheme()

    initMusic()
    if m.arcade then runBoot()

    setTicker("CONTACTING WEATHER SERVICE ... PLEASE STAND BY")
    startFetch()
end sub

' Called by the launcher before it removes this screen: stop sound and timers
function shutdown() as dynamic
    m.music.control = "stop"
    for each t in [m.clockTimer, m.pageTimer, m.refreshTimer, m.radarTimer, m.satTimer, m.flashTimer, m.bootTimer, m.blinkTimer, m.toastTimer, m.tickerLoop, m.musicStartTimer, m.speakTimer, m.unmuteTimer]
        t.control = "stop"
    end for
    for each a in [m.tickerAnim, m.rainAnim, m.fogAnim, m.cloudAnim, m.flashAnim]
        a.control = "stop"
    end for
    if m.task <> invalid then m.task.control = "STOP"
    return true
end function

' ---------- music ----------

sub initMusic()
    m.music = m.top.findNode("music")
    m.toast = m.top.findNode("toast")
    m.toastText = m.top.findNode("toastText")
    m.toastTimer = m.top.findNode("toastTimer")
    m.toastTimer.observeField("fire", "hideToast")
    m.settings = CreateObject("roRegistrySection", "RetroWeather")

    ' The owner's own full-length tracks, played once each, wrapped as videos by tools/make_videos.ps1
    m.SONGS = [
        {url: "pkg:/video/music1.mp4", name: "OVERNIGHT FORECAST (1996)"},
        {url: "pkg:/video/music2.mp4", name: "SLIGHT SHOWERS (1994)"},
        {url: "pkg:/video/music3.mp4", name: "RADAR ROOM"},
        {url: "pkg:/video/music4.mp4", name: "THE ROOM BEHIND THE RADAR ROOM"},
        {url: "pkg:/video/music5.mp4", name: "PIXEL PRESSURE SYSTEM", arcade: true}   ' Arcade Mode's chiptune
    ]
    ' With the music off, a silent video keeps the screen awake
    m.SILENCE = {url: "pkg:/video/silence.mp4", name: ""}
    if m.music.hasField("disableScreenSaver") then m.music.disableScreenSaver = true
    m.music.observeField("state", "onMusicState")
    m.music.observeField("contentIndex", "onSongChange")

    ' Remember the viewer's choice between launches (a removed song falls back to all songs)
    mode = m.settings.Read("musicMode")
    if mode = "" and m.settings.Read("music") = "off" then mode = "off"
    if mode = "" then mode = "all"
    m.musicMode = "all"
    for each k in musicModes()
        if k = mode then m.musicMode = mode
    end for
    ' Start shortly after init, so a screensaver can set quiet first
    m.musicStartTimer = m.top.findNode("musicStartTimer")
    m.musicStartTimer.observeField("fire", "startMusic")
    m.musicStartTimer.control = "start"
    print "[RetroWeather] screen ready"
end sub

sub startMusic()
    if not m.top.quiet then applyMusicMode(false)
end sub

' The radio started or stopped while Retro Weather is open: switch between its music and silence
sub onRadioOn()
    if m.top.quiet then return
    if m.music <> invalid and m.musicMode <> invalid then applyMusicMode(false)
end sub

sub onQuiet()
    if m.top.quiet
        m.music.control = "stop"
        endBoot()   ' no boot screen as the screensaver
    end if
end sub

function songNode(s as object) as object
    n = CreateObject("roSGNode", "ContentNode")
    n.url = s.url
    n.title = s.name
    n.streamFormat = "mp4"
    return n
end function

' Play/Pause cycles: all songs (taking turns) > off > song 1 > ... > song 4 (5 in Arcade Mode) > ...
function musicModes() as object
    list = ["all", "off"]
    for i = 0 to m.SONGS.count() - 1
        if m.arcade or m.SONGS[i].arcade = invalid then list.push(Str(i + 1).Trim())
    end for
    return list
end function

sub applyMusicMode(announce as boolean)
    mode = m.musicMode
    ' While Retro Radio plays, Retro Weather's player stays stopped: a Roku app can play only one
    ' thing at a time, so even the silent track would knock the radio off. The chosen music mode is
    ' kept for when the radio stops.
    if m.top.radioOn
        m.music.control = "stop"
        return
    end if
    m.music.control = "stop"
    if mode = "off"
        m.music.contentIsPlaylist = false
        m.music.content = songNode(m.SILENCE)
        if announce then showToast("MUSIC OFF")
    else if mode = "all"
        ' Each song plays, then the next one takes over (the chiptune only in Arcade Mode)
        list = CreateObject("roSGNode", "ContentNode")
        m.playlist = []
        for each s in m.SONGS
            if m.arcade or s.arcade = invalid
                list.appendChild(songNode(s))
                m.playlist.push(s)
            end if
        end for
        m.music.contentIsPlaylist = true
        m.music.content = list
        if announce then showToast("MUSIC: ALL SONGS")
    else
        k = Int(Val(mode)) - 1
        m.music.contentIsPlaylist = false
        m.music.content = songNode(m.SONGS[k])
        if announce then showToast("SONG " + mode + ": " + m.SONGS[k].name)
    end if
    m.music.loop = true
    m.music.control = "play"
end sub

sub toggleMusic()
    if m.top.quiet then return
    if m.top.radioOn
        showToast("RETRO RADIO IS PLAYING")
        return
    end if
    list = musicModes()
    idx = 0
    for i = 0 to list.count() - 1
        if list[i] = m.musicMode then idx = i
    end for
    m.musicMode = list[(idx + 1) mod list.count()]
    applyMusicMode(true)
    m.settings.Write("musicMode", m.musicMode)
    m.settings.Flush()
end sub

' In all-songs mode, briefly show which song is starting
sub onSongChange()
    if m.musicMode <> "all" or m.playlist = invalid then return
    i = m.music.contentIndex
    if i < 0 or i >= m.playlist.count() then return
    showToast("NOW PLAYING: " + m.playlist[i].name)
end sub

sub onMusicState()
    print "[RetroWeather] music state: "; m.music.state
    if m.music.state = "error" then print "[RetroWeather] music error: "; m.music.errorMsg
end sub

sub showToast(text as string)
    m.toastText.text = text
    m.toast.visible = true
    m.toastTimer.control = "stop"
    m.toastTimer.control = "start"
end sub

sub hideToast()
    m.toast.visible = false
end sub

' ---------- page layouts ----------

function addLabel(parent as object, x as float, y as float, size as integer, color as string, width = 0 as float, align = "left" as string) as object
    lbl = parent.createChild("ShadowLabel")
    lbl.translation = [x, y]
    lbl.fontSize = size
    lbl.color = color
    lbl.width = width
    lbl.horizAlign = align
    return lbl
end function

function addIcon(parent as object, x as float, y as float, size as float) as object
    p = parent.createChild("Poster")
    p.translation = [x, y]
    p.width = size
    p.height = size
    return p
end function

function addBox(parent as object, x as float, y as float, w as float, h as float, color as string) as object
    r = parent.createChild("Rectangle")
    r.translation = [x, y]
    r.width = w
    r.height = h
    r.color = color
    return r
end function

function buildAlert() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.alEvent = addLabel(g, 40, 0, 80, m.RED, 1600, "center")
    m.alHead = addLabel(g, 60, 110, 40, m.YELLOW, 1560)
    m.alHead.wrap = true
    m.alHead.height = 110
    m.alHead.maxLines = 2
    m.alDesc = addLabel(g, 60, 235, 34, m.WHITE, 1560)
    m.alDesc.wrap = true
    m.alDesc.height = 290
    m.alDesc.maxLines = 7
    m.alExp = addLabel(g, 60, 545, 36, m.CYAN, 1560)
    return g
end function

function buildCurrent() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.curIcon = addIcon(g, 90, 10, 320)
    m.curTemp = addLabel(g, 440, -20, 200, m.WHITE)
    m.curCond = addLabel(g, 450, 230, 52, m.YELLOW, 600)
    m.curFeels = addLabel(g, 450, 300, 40, m.CYAN, 600)
    m.curUpdated = addLabel(g, 90, 420, 34, m.CYAN, 900)

    names = ["HUMIDITY", "DEWPOINT", "PRESSURE", "WIND", "VISIBILITY", "AIR QUALITY"]
    m.curVals = []
    for i = 0 to names.count() - 1
        y = 10 + i * 80
        lbl = addLabel(g, 1060, y, 44, m.CYAN, 300)
        lbl.text = names[i]
        m.curVals.push(addLabel(g, 1330, y, 44, m.WHITE, 330))
    end for
    return g
end function

' Classic "regional observations" list: town, sky, temperature, conditions, wind
function buildRegional() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.reg = []
    for i = 0 to 8
        y = i * 68
        m.reg.push({
            name: addLabel(g, 60, y, 40, m.YELLOW, 560),
            icon: addIcon(g, 650, y - 6, 62),
            temp: addLabel(g, 740, y, 44, m.WHITE, 180, "right"),
            cond: addLabel(g, 980, y, 40, m.WHITE, 420),
            wind: addLabel(g, 1400, y, 40, m.CYAN, 260)
        })
    end for
    return g
end function

function buildHourly() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.hr = []
    for i = 0 to 11
        col = g.createChild("Group")
        col.translation = [25 + (i mod 6) * 275, (i \ 6) * 315]
        m.hr.push({
            time: addLabel(col, 0, 0, 40, m.YELLOW, 260, "center"),
            icon: addIcon(col, 75, 52, 110),
            temp: addLabel(col, 0, 168, 54, m.WHITE, 260, "center"),
            rain: addLabel(col, 0, 238, 34, m.CYAN, 260, "center")
        })
    end for
    return g
end function

function buildRadar() as object
    g = m.pages.createChild("Group")
    g.visible = false
    addBox(g, 22, -8, 736, 636, "0x000000FF")
    m.radarStatus = addLabel(g, 30, 290, 40, m.WHITE, 720, "center")
    m.radarStatus.text = "LOADING RADAR..."
    m.radarFrames = []
    for i = 0 to m.RADAR_FRAMES - 1
        p = g.createChild("Poster")
        p.translation = [30, 0]
        p.width = 720
        p.height = 620
        p.visible = false
        ' Any poster can end up holding the newest frame, so watch them all
        p.observeField("loadStatus", "onRadarLoad")
        m.radarFrames.push(p)
        m.radarKeys.push("")
    end for

    ' Milton marker (map is centered on Santa Rosa County)
    addBox(g, 30 + 352 - 14, 321 - 3, 28, 6, "0xFFE14AFF")
    addBox(g, 30 + 352 - 3, 321 - 14, 6, 28, "0xFFE14AFF")
    mk = addLabel(g, 30 + 352 + 18, 321 - 20, 30, m.YELLOW)
    mk.text = "MILTON"

    hdr = addLabel(g, 800, 10, 46, m.YELLOW, 840)
    hdr.text = "NEXRAD DOPPLER RADAR"
    m.radarFrameLbl = addLabel(g, 800, 75, 38, m.WHITE, 840)
    info = addLabel(g, 800, 150, 34, m.CYAN, 840)
    info.wrap = true
    info.height = 300
    info.text = "LAST 45 MINUTES, LOOPING." + m.NL + m.NL + "GREEN = LIGHT RAIN" + m.NL + "YELLOW = MODERATE RAIN" + m.NL + "RED = HEAVY RAIN / STORMS" + m.NL + "PINK / PURPLE = HAIL"
    m.radarRain = addLabel(g, 800, 470, 40, m.WHITE, 840)
    credit = addLabel(g, 800, 570, 26, m.CYAN, 840)
    credit.text = "MAP: IOWA ENVIRONMENTAL MESONET"
    return g
end function

' Looping satellite pictures, laid out like the radar page
function buildSatellite() as object
    g = m.pages.createChild("Group")
    g.visible = false
    addBox(g, 22, -8, 736, 636, "0x000000FF")
    m.satStatus = addLabel(g, 30, 290, 40, m.WHITE, 720, "center")
    m.satFrames = []
    for i = 0 to m.SAT_FRAMES - 1
        p = g.createChild("Poster")
        p.translation = [30, 0]
        p.width = 720
        p.height = 620
        p.visible = false
        p.observeField("loadStatus", "onSatLoad")
        m.satFrames.push(p)
        m.satKeys.push("")
    end for
    ' Milton is at the center of the picture
    addBox(g, 30 + 360 - 12, 310 - 3, 24, 6, "0xFFE14AFF")
    addBox(g, 30 + 360 - 3, 310 - 12, 6, 24, "0xFFE14AFF")
    hdr = addLabel(g, 800, 10, 46, m.YELLOW, 840)
    hdr.text = "GULF COAST FROM SPACE"
    m.satKind = addLabel(g, 800, 75, 38, m.WHITE, 840)
    m.satFrameLbl = addLabel(g, 800, 130, 38, m.WHITE, 840)
    m.satText = addLabel(g, 800, 210, 34, m.CYAN, 840)
    m.satText.wrap = true
    m.satText.height = 300
    credit = addLabel(g, 800, 570, 26, m.CYAN, 840)
    credit.text = "IMAGES: NOAA GOES-19 VIA IOWA ENVIRONMENTAL MESONET"
    return g
end function

' Next high and low tides, and today's water level as a filled curve
function buildTides() as object
    g = m.pages.createChild("Group")
    g.visible = false
    hdr = addLabel(g, 60, 0, 46, m.YELLOW, 700)
    hdr.text = "NEXT TIDES"
    m.tideRows = []
    for i = 0 to 3
        y = 80 + i * 78
        m.tideRows.push({kind: addLabel(g, 60, y, 42, m.WHITE, 180), time: addLabel(g, 240, y, 42, m.WHITE, 330), ht: addLabel(g, 570, y, 42, m.CYAN, 200, "right")})
    end for
    m.tideNow = addLabel(g, 60, 420, 40, m.WHITE, 720)
    credit = addLabel(g, 60, 575, 26, m.CYAN, 760)
    credit.text = "NOAA STATION 8729840 PENSACOLA - FEET ABOVE MLLW"
    addBox(g, 840, 0, 780, 520, "0x00001E8C")
    today = addLabel(g, 840, 8, 32, m.YELLOW, 780, "center")
    today.text = "TODAY"
    ' The water: 370 strips, 2 px wide, so the top edge looks smooth. The line on top: 96 short
    ' segments, each tilted to follow the curve. Heights and angles are set in renderTides.
    m.tideChart = g.createChild("Group")
    m.tideChart.translation = [860, 60]
    m.tideBars = []
    for i = 0 to 369
        m.tideBars.push(addBox(m.tideChart, i * 2, 400, 2, 0, "0x3C8CFF73"))
    end for
    m.tideSegs = []
    for i = 0 to 95
        seg = addBox(m.tideChart, 0, 400, 8, 5, "0x7FE3FFFF")
        seg.scaleRotateCenter = [0, 2.5]
        m.tideSegs.push(seg)
    end for
    m.tideNowLine = addBox(m.tideChart, 0, 0, 4, 400, "0xFFE14AFF")
    hours = ["12A", "6A", "12P", "6P", "12A"]
    for i = 0 to 4
        lbl = addLabel(g, 860 + i * 185 - 50, 470, 28, m.CYAN, 100, "center")
        lbl.text = hours[i]
    end for
    return g
end function

function buildTropical() as object
    g = m.pages.createChild("Group")
    g.visible = false
    ' NHC's 7-day outlook map is 900x679: shown at 795x600 (same shape) so it sits inside the panel's border
    addBox(g, 16, 0, 803, 608, "0x000000FF")
    m.tropMap = g.createChild("Poster")
    m.tropMap.translation = [20, 4]
    m.tropMap.width = 795
    m.tropMap.height = 600
    hdr = addLabel(g, 900, 0, 46, m.YELLOW, 760)
    hdr.text = "ATLANTIC BASIN"
    m.tropStorms = addLabel(g, 900, 70, 36, m.WHITE, 760)
    m.tropStorms.wrap = true
    m.tropStorms.height = 290
    m.tropStorms.maxLines = 7
    m.tropOutlook = addLabel(g, 900, 380, 32, m.CYAN, 760)
    m.tropOutlook.wrap = true
    m.tropOutlook.height = 190
    m.tropOutlook.maxLines = 5
    m.tropSeason = addLabel(g, 900, 590, 28, m.YELLOW, 760)
    return g
end function

function buildBeach() as object
    g = m.pages.createChild("Group")
    g.visible = false
    h1 = addLabel(g, 600, 0, 44, m.YELLOW, 500, "center")
    h1.text = "PENSACOLA BEACH"
    h2 = addLabel(g, 1120, 0, 44, m.YELLOW, 500, "center")
    h2.text = "NAVARRE BEACH"
    names = ["WAVES", "WATER TEMP", "RIP CURRENT RISK", "SURF (NWS)", "UV INDEX", "NEXT TIDE"]
    m.beachVals = []
    for i = 0 to names.count() - 1
        y = 90 + i * 78
        n = addLabel(g, 60, y, 40, m.CYAN, 540)
        n.text = names[i]
        m.beachVals.push([addLabel(g, 600, y, 40, m.WHITE, 500, "center"), addLabel(g, 1120, y, 40, m.WHITE, 500, "center")])
    end for
    ' Rip current, surf and UV come from one NWS forecast covering both beaches
    m.beachShared = []
    for i = 2 to 4
        m.beachShared.push(addLabel(g, 600, 90 + i * 78, 40, m.WHITE, 1020, "center"))
    end for
    m.beachNote = addLabel(g, 60, 575, 28, m.CYAN, 1560)
    return g
end function

function buildZone() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.zoneText = []
    for i = 0 to 2
        lbl = addLabel(g, 100, 10 + i * 195, 46, m.WHITE, 1480)
        lbl.wrap = true
        lbl.height = 180
        m.zoneText.push(lbl)
    end for
    return g
end function

function buildExtended() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.ext = []
    for i = 0 to 4
        col = g.createChild("Group")
        col.translation = [30 + i * 326, 0]
        desc = addLabel(col, 0, 255, 34, m.WHITE, 310, "center")
        desc.wrap = true
        desc.height = 90
        m.ext.push({
            day: addLabel(col, 0, 0, 52, m.YELLOW, 310, "center"),
            icon: addIcon(col, 75, 75, 160),
            desc: desc,
            hi: addLabel(col, 0, 360, 64, m.WHITE, 310, "center"),
            lo: addLabel(col, 0, 450, 44, m.CYAN, 310, "center")
        })
    end for
    return g
end function

function buildDrone() as object
    g = m.pages.createChild("Group")
    g.visible = false
    addBox(g, 32, 2, 536, 186, "0x000000FF")
    m.dBox = addBox(g, 40, 10, 520, 170, "0x1E9E3AFF")
    lbl = addLabel(g, 40, 20, 34, m.WHITE, 520, "center")
    lbl.text = "FLIGHT STATUS"
    m.dVerdict = addLabel(g, 40, 62, 90, m.WHITE, 520, "center")
    m.dReasons = addLabel(g, 40, 210, 32, m.WHITE, 560)
    m.dReasons.wrap = true
    m.dReasons.height = 300
    m.dReasons.maxLines = 8

    names = ["FLIGHT CATEGORY", "CEILING", "LOWEST CLOUDS", "VISIBILITY", "SURFACE WIND", "WIND AT 400 FT", "KP INDEX (GPS)", "CIVIL TWILIGHT", "TFRS (40 MI)"]
    m.dVals = []
    for i = 0 to names.count() - 1
        y = 6 + i * 56
        n = addLabel(g, 640, y, 36, m.CYAN, 400)
        n.text = names[i]
        m.dVals.push(addLabel(g, 1040, y, 36, m.WHITE, 620))
    end for
    m.dMetar = addLabel(g, 40, 520, 30, m.CYAN, 1600)
    note = addLabel(g, 40, 572, 28, m.YELLOW, 1600)
    note.text = "ADVISORY ONLY. CHECK B4UFLY / LAANC BEFORE EVERY FLIGHT."
    return g
end function

function buildAlmanac() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.almHead = [addLabel(g, 540, 10, 50, m.YELLOW, 500, "center"), addLabel(g, 1060, 10, 50, m.YELLOW, 500, "center")]
    names = ["SUNRISE", "SUNSET", "DAYLIGHT", "HIGH / LOW", "PRECIP CHANCE", "MOON"]
    m.almVals = []
    for i = 0 to names.count() - 1
        y = 100 + i * 84
        lbl = addLabel(g, 120, y, 46, m.CYAN, 440)
        lbl.text = names[i]
        size = 46
        if names[i] = "MOON" then size = 38
        m.almVals.push([addLabel(g, 540, y, size, m.WHITE, 500, "center"), addLabel(g, 1060, y, size, m.WHITE, 500, "center")])
    end for
    return g
end function

' ---------- data ----------

sub startFetch()
    if m.task <> invalid
        if m.task.state = "run" then return
    end if
    m.task = CreateObject("roSGNode", "WeatherTask")
    m.task.observeField("result", "onResult")
    m.task.observeField("error", "onError")
    ' Each extra source only as often as it really changes (see sourceDue); OK and the menu fetch all
    want = {}
    for each k in ["metar", "kp", "aqi", "marine", "surf", "tropical", "regional", "tides", "tfrs", "history"]
        want[k] = (m.forceFetch or sourceDue(k))
    end for
    ' High Scores only in Arcade Mode
    if not m.arcade then want.history = false
    m.forceFetch = false
    m.task.want = want
    m.task.control = "RUN"
end sub

' How often each extra source is fetched, in minutes (0 = once a day). Current conditions, forecast and
' alerts are fetched every time (10 minutes, 30 at night, 2 in storm mode).
function sourceDue(key as string) as boolean
    every = {metar: 10, regional: 20, kp: 30, aqi: 30, marine: 30, tropical: 30, surf: 60, tfrs: 60, tides: 0, history: 0}
    f = m.lastFetch[key]
    if f = invalid then return true
    if m.stormMode and (key = "metar" or key = "tfrs") then return (CreateObject("roDateTime").AsSeconds() - f.at >= 600)
    if every[key] = 0 then return (f.day <> todayStr())
    ' a little slack so a 10-minute source isn't skipped by seconds
    return (CreateObject("roDateTime").AsSeconds() - f.at >= every[key] * 60 - 30)
end function

' Starts a refresh that fetches every source (OK button, engineer's menu)
sub fetchEverything()
    m.forceFetch = true
    startFetch()
end sub

function todayStr() as string
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return Str(dt.GetYear()).Trim() + pad2(dt.GetMonth()) + pad2(dt.GetDayOfMonth())
end function

sub scheduleRefresh(seconds as integer)
    m.refreshTimer.control = "stop"
    m.refreshTimer.duration = seconds
    m.refreshTimer.control = "start"
    m.nextRefreshSecs = CreateObject("roDateTime").AsSeconds() + seconds
end sub

sub onError()
    msg = m.task.error
    if m.data = invalid
        m.status.text = msg + " - RETRYING..."
        scheduleRefresh(30)
    else
        scheduleRefresh(120)
    end if
    setTicker("WEATHER UPDATE FAILED: " + msg + " ... WILL TRY AGAIN SHORTLY")
end sub

sub onResult()
    r = m.task.result
    if r = invalid then return
    firstLoad = (m.data = invalid)
    hadAlert = m.alertActive
    hadStorm = m.stormMode
    ' For the engineer's menu: which sources answered, and when. Only the sources fetched this time
    ' are checked; a source that answered isn't asked again until it's due (sourceDue).
    now = CreateObject("roDateTime").AsSeconds()
    m.srcStatus["weather"] = {ok: true, at: now}
    noteSource("alerts", r.alerts <> invalid, now)
    if r.marine <> invalid
        if r.marine.count() = 0 then r.marine = invalid
    end if
    if r.fetched <> invalid
        for each key in r.fetched
            ok = (r[key] <> invalid)
            noteSource(key, ok, now)
            if ok then m.lastFetch[key] = {at: now, day: todayStr()}
        end for
    end if
    ' Keep the last copy of every extra that wasn't fetched (or failed) this time
    if m.data <> invalid
        for each key in ["metar", "kp", "aqi", "marine", "surf", "tropical", "regional", "tides", "tfrs", "history"]
            if r[key] = invalid and m.data[key] <> invalid then r[key] = m.data[key]
        end for
    end if
    m.data = r
    checkRainSoon(r)
    renderAll(r)
    ' A weather alert starting or ending unpins the page, so the alert page comes up
    if m.pinned and (hadAlert <> m.alertActive or hadStorm <> m.stormMode) then setPinned(false)

    m.status.visible = false
    m.pages.visible = true
    if firstLoad or hadAlert <> m.alertActive or hadStorm <> m.stormMode
        showPage(0)
    else
        ' The radar or satellite page may be next with newer frames to fetch
        prepareFrames(m.pageIdx)
    end if
    ' Check again in 10 minutes; every 2 in storm mode, every 30 at night (screen dimmed)
    if m.stormMode
        scheduleRefresh(120)
    else if isNight()
        scheduleRefresh(1800)
    else
        scheduleRefresh(600)
    end if
    if m.engOpen then renderEng()
end sub

' Night = the dimming hours from the engineer's menu (default 11 PM to 6 AM; Sunset/Sunrise use today's
' times). With dimming off, the night data savings still use 11 PM to 6 AM.
function isNight() as boolean
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    now = dt.GetHours() * 60 + dt.GetMinutes()
    startMin = 23 * 60
    endMin = 6 * 60
    if m.dimLevel <> invalid and m.dimLevel > 0
        if m.dimStart = "sunset" then startMin = sunMinutes("sunset", 23 * 60) else startMin = Int(Val(m.dimStart)) * 60
        if m.dimEnd = "sunrise" then endMin = sunMinutes("sunrise", 6 * 60) else endMin = Int(Val(m.dimEnd)) * 60
    end if
    if startMin > endMin then return (now >= startMin or now < endMin)
    return (now >= startMin and now < endMin)
end function

' Today's sunrise or sunset in minutes after midnight, from the forecast
function sunMinutes(field as string, fallback as integer) as integer
    if m.data = invalid then return fallback
    if m.data.daily = invalid then return fallback
    return minutesOf(m.data.daily[field][0])
end function

' "8 PM", "MIDNIGHT", "SUNSET"
function hourName(v as string) as string
    if v = "sunset" or v = "sunrise" then return UCase(v)
    h = Int(Val(v))
    if h = 0 then return "MIDNIGHT"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    if h >= 12 then return Str(h12).Trim() + " PM"
    return Str(h12).Trim() + " AM"
end function

sub noteSource(key as string, ok as boolean, now as integer)
    prev = m.srcStatus[key]
    at = 0
    if ok
        at = now
    else if prev <> invalid
        at = prev.at
    end if
    m.srcStatus[key] = {ok: ok, at: at}
end sub

sub renderAll(r as object)
    m.locLabel.text = UCase(r.loc.city + ", " + r.loc.region)
    renderAlerts(r)
    renderCurrent(r)
    renderRegional(r)
    renderHourly(r)
    renderZone(r)
    renderExtended(r)
    renderAlmanac(r)
    renderTropical(r)
    renderBeach(r)
    renderTides(r)
    renderScores(r)
    droneLevel = renderDrone(r)
    m.radarRain.text = "RAIN CHANCE NEXT 3 HRS: " + nextHoursPct()
    ' Radar and satellite pictures load only when their page is coming up (prepareFrames)
    setEffects(r.current)
    applyTheme()
    renderTicker(r, droneLevel)
end sub

sub renderAlerts(r as object)
    ' Storm mode preview from the engineer's menu: a pretend warning in front of the real alerts
    if r.alerts <> invalid
        real = []
        for each a in r.alerts
            if a.id <> "preview" then real.push(a)
        end for
        if m.preview.storm
            dt = CreateObject("roDateTime")
            dt.FromSeconds(dt.AsSeconds() + 3600)
            dt.ToLocalTime()
            fake = {id: "preview", event: "Severe Thunderstorm Warning", severity: "Severe", headline: "Severe Thunderstorm Warning issued for Santa Rosa County (storm mode preview)", desc: "This is a preview of storm mode from the engineer's menu. No warning is in effect.", expires: dt.ToISOString()}
            real.Unshift(fake)
        end if
        r.alerts = real
    end if
    alerts = r.alerts
    m.alertActive = false
    if alerts <> invalid
        if alerts.count() > 0 then m.alertActive = true
    end if
    ' Storm mode: a dangerous-weather warning is in effect here; lead with it
    m.stormMode = false
    if m.alertActive
        warnings = []
        others = []
        for each a in alerts
            if isStormEvent(a.event) then warnings.push(a) else others.push(a)
        end for
        if warnings.count() > 0
            m.stormMode = true
            warnings.Append(others)
            alerts = warnings
            r.alerts = alerts
        end if
    end if
    if m.stormMode
        ev = alerts[0].event
        if m.STORM_SHORT.DoesExist(ev) then m.badgeText.text = m.STORM_SHORT[ev] else m.badgeText.text = UCase(ev)
        m.badgeText.fontSize = 40
        m.badgeText.translation = [0, 18]
    else
        m.badgeText.text = "WEATHER ALERT"
        m.badgeText.fontSize = 48
        m.badgeText.translation = [0, 14]
    end if
    if m.alertActive
        a = alerts[0]
        m.alEvent.text = UCase(a.event)
        m.alHead.text = UCase(a.headline)
        re = CreateObject("roRegex", "\s+", "")
        m.alDesc.text = UCase(re.ReplaceAll(a.desc, " "))
        untilText = "--"
        if Len(a.expires) >= 16 then untilText = clock12(a.expires)
        others = []
        for i = 1 to alerts.count() - 1
            others.push(UCase(alerts[i].event))
        end for
        extra = ""
        if others.count() > 0 then extra = " ... ALSO IN EFFECT: " + others.Join(", ")
        m.alExp.text = "UNTIL " + untilText + extra
        if m.stormMode
            m.order = m.stormOrder
        else
            order = ["alert"]
            for each k in baseOrder()
                order.push(k)
            end for
            m.order = order
        end if
        m.tickerBg.uri = "pkg:/images/ticker_red.png"
        m.alertBadge.visible = true
    else
        m.order = baseOrder()
        m.tickerBg.uri = "pkg:/images/ticker.png"
        m.alertBadge.visible = false
    end if
    announceNewAlerts(alerts)
end sub

' Chime and read aloud any alert not announced before (remembered between launches)
sub announceNewAlerts(alerts as dynamic)
    if alerts = invalid then return
    seen = {}
    for each id in m.settings.Read("seenAlerts").Split("|")
        if id <> "" then seen[id] = true
    end for
    fresh = []
    ids = []
    for each a in alerts
        ' The storm mode preview never chimes
        if a.id <> "preview"
            ids.push(a.id)
            if not seen.DoesExist(a.id) then fresh.push(a)
        end if
    end for
    ' Only alerts still active are kept, so the list never grows
    m.settings.Write("seenAlerts", ids.Join("|"))
    m.settings.Flush()
    if fresh.count() = 0 then return
    speech = "National Weather Service alert. " + fresh[0].headline + "."
    if fresh.count() > 1
        more = []
        for i = 1 to fresh.count() - 1
            more.push(fresh[i].event)
        end for
        speech = speech + " Also in effect: " + more.Join(", ") + "."
    end if
    announce(speech)
end sub

function isStormEvent(ev as string) as boolean
    for each s in m.STORM_EVENTS
        if s = ev then return true
    end for
    return false
end function

sub announce(speech as string, withChime = true as boolean)
    if m.top.quiet then return
    print "[RetroWeather] announcing: "; speech
    m.pendingSpeech = speech
    if m.music.hasField("mute") then m.music.mute = true
    ' Let the chime finish, then speak
    m.speakTimer.control = "stop"
    if withChime
        m.chime.control = "play"
        m.speakTimer.duration = 2.2
    else
        m.speakTimer.duration = 0.4
    end if
    m.speakTimer.control = "start"
    m.unmuteTimer.control = "stop"
    m.unmuteTimer.control = "start"
end sub

sub onSpeakTimer()
    m.speech = CreateObject("roSGNode", "SpeechTask")
    m.speech.text = m.pendingSpeech
    m.speech.observeField("done", "onSpeechDone")
    m.speech.control = "RUN"
end sub

sub onSpeechDone()
    print "[RetroWeather] speech finished via "; m.speech.engine
    m.unmuteTimer.control = "stop"
    unmuteMusic()
end sub

sub unmuteMusic()
    if m.music.hasField("mute") then m.music.mute = false
end sub

sub renderTropical(r as object)
    ' Refresh the outlook map along with the rest of the data
    m.tropMap.uri = "https://www.nhc.noaa.gov/xgtwo/two_atl_7d0.png?t=" + Str(CreateObject("roDateTime").AsSeconds() \ 600).Trim()
    t = r.tropical
    if t = invalid
        m.tropStorms.text = "TROPICAL DATA UNAVAILABLE"
        m.tropOutlook.text = ""
    else
        if t.storms.count() = 0
            m.tropStorms.text = "NO ACTIVE TROPICAL SYSTEMS IN THE ATLANTIC."
        else
            lines = []
            for each s in t.storms
                lines.push(stormLine(s, r.loc))
            end for
            m.tropStorms.text = lines.Join(m.NL)
        end if
        if t.outlook.count() > 0
            lines = []
            for each o in t.outlook
                lines.push(o.area + ": 2-DAY " + o.two + ", 7-DAY " + o.seven)
            end for
            m.tropOutlook.text = "OUTLOOK" + m.NL + lines.Join(m.NL)
        else if t.noneExpected
            m.tropOutlook.text = "OUTLOOK" + m.NL + "NO FORMATION EXPECTED IN THE NEXT 7 DAYS."
        else
            m.tropOutlook.text = ""
        end if
    end if
    m.tropSeason.text = seasonStr()
end sub

' "HURRICANE ALEX - 105 MPH / 320 MI SSE, MOVING NNW 12 MPH"
function stormLine(s as object, loc as object) as string
    kinds = {HU: "HURRICANE", TS: "TROPICAL STORM", TD: "TROPICAL DEPRESSION", STS: "SUBTROPICAL STORM", SD: "SUBTROPICAL DEPRESSION", PTC: "POTENTIAL TROPICAL CYCLONE", PC: "POST-TROPICAL CYCLONE"}
    cls = UCase(safeStr(s.classification))
    kind = cls
    if kinds.DoesExist(cls) then kind = kinds[cls]
    kt = s.intensity
    if type(kt) = "roString" or type(kt) = "String" then kt = Val(kt)
    line = kind + " " + UCase(safeStr(s.name))
    if kt <> invalid then line = line + " - " + fmtNum(kt * 1.15078) + " MPH"
    if s.latitudeNumeric <> invalid and s.longitudeNumeric <> invalid
        miles = distanceMi(loc.lat, loc.lon, s.latitudeNumeric, s.longitudeNumeric)
        line = line + " / " + fmtNum(miles) + " MI " + compass(bearingDeg(loc.lat, loc.lon, s.latitudeNumeric, s.longitudeNumeric))
    end if
    if s.movementDir <> invalid and s.movementSpeed <> invalid
        line = line + ", MOVING " + compass(s.movementDir) + " " + fmtNum(s.movementSpeed) + " MPH"
    end if
    return line
end function

function seasonStr() as string
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    mo = dt.GetMonth()
    if mo >= 6 and mo <= 11
        ends = CreateObject("roDateTime")
        ends.FromISO8601String(Str(dt.GetYear()).Trim() + "-11-30T23:59:59")
        daysLeft = (ends.AsSeconds() - dt.AsSeconds()) \ 86400
        return "HURRICANE SEASON ENDS NOV 30 - " + Str(daysLeft).Trim() + " DAYS LEFT"
    end if
    return "OFF SEASON - HURRICANE SEASON STARTS JUNE 1 (" + Str(daysToSeason()).Trim() + " DAYS)"
end function

function daysToSeason() as integer
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    y = dt.GetYear()
    if dt.GetMonth() >= 6 then y = y + 1
    return dayNum(y, 6, 1) - dayNum(dt.GetYear(), dt.GetMonth(), dt.GetDayOfMonth())
end function

' Two short lines for the middle of the header
function seasonBanner() as object
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    mo = dt.GetMonth()
    ' Last day of the season
    if mo = 11 and dt.GetDayOfMonth() = 30 then return ["GAME OVER", "THANKS FOR PLAYING"]
    if mo >= 6 and mo <= 11
        remaining = dayNum(dt.GetYear(), 11, 30) - dayNum(dt.GetYear(), mo, dt.GetDayOfMonth())
        if remaining = 0 then return ["HURRICANE SEASON", "LAST DAY"]
        if remaining = 1 then return ["HURRICANE SEASON", "1 DAY LEFT"]
        return ["HURRICANE SEASON", Str(remaining).Trim() + " DAYS LEFT"]
    end if
    return ["HURRICANE SEASON", "STARTS IN " + Str(daysToSeason()).Trim() + " DAYS"]
end function

sub renderBeach(r as object)
    mar = r.marine
    for j = 0 to 1
        if j = 0 then key = "pcola" else key = "navarre"
        c = invalid
        if mar <> invalid then c = mar[key]
        if c <> invalid
            waves = fmtNum(c.wave_height) + " FT"
            if c.wave_period <> invalid then waves = waves + " / " + fmtNum(c.wave_period) + " SEC"
            m.beachVals[0][j].text = waves
            m.beachVals[1][j].text = fmtNum(c.sea_surface_temperature) + m.DEG
        else
            m.beachVals[0][j].text = "--"
            m.beachVals[1][j].text = "--"
        end if
        m.beachVals[2][j].text = ""
        m.beachVals[3][j].text = ""
        m.beachVals[4][j].text = ""
    end for

    s = r.surf
    rip = "--"
    surf = "--"
    m.beachVals[5][0].text = "--"
    m.beachVals[5][1].text = "--"
    if s = invalid
        m.beachNote.text = "NWS SURF ZONE FORECAST UNAVAILABLE"
    else if s.stale
        rip = "NOT ISSUED"
        surf = "NOT ISSUED"
        m.beachNote.text = "NWS SURF ZONE FORECAST NOT ISSUED RECENTLY (OFF SEASON)"
    else
        if s.rip <> "" then rip = s.rip
        if s.surf <> "" then surf = s.surf
        if s.tidePcola <> "" then m.beachVals[5][0].text = s.tidePcola
        if s.tideNavarre <> "" then m.beachVals[5][1].text = s.tideNavarre
        m.beachNote.text = "NWS MOBILE SURF ZONE FORECAST FOR " + s.period + " ... TIDES: PENSACOLA PASS / NAVARRE BEACH"
    end if
    m.beachShared[0].text = rip
    m.beachShared[0].color = ripColor(rip)
    m.beachShared[1].text = surf
    m.beachShared[2].text = uvStr(r.current.uv_index, r.daily.uv_index_max)
end sub

function ripColor(rip as string) as string
    if Instr(1, rip, "HIGH") > 0 then return m.RED
    if Instr(1, rip, "MODERATE") > 0 then return m.YELLOW
    if Instr(1, rip, "LOW") > 0 then return "0x5BE37DFF"
    return m.WHITE
end function

function uvStr(now as dynamic, maxArr as dynamic) as string
    peak = invalid
    if maxArr <> invalid then peak = maxArr[0]
    t = fmtNum(now) + " NOW / " + fmtNum(peak) + " PEAK"
    if peak <> invalid then t = t + " (" + uvLevel(peak) + ")"
    return t
end function

function uvLevel(v as float) as string
    if v < 3 then return "LOW"
    if v < 6 then return "MODERATE"
    if v < 8 then return "HIGH"
    if v < 11 then return "VERY HIGH"
    return "EXTREME"
end function

function aqiStr(v as dynamic) as string
    if v = invalid then return "--"
    if v <= 50 then return fmtNum(v) + " GOOD"
    if v <= 100 then return fmtNum(v) + " MODERATE"
    if v <= 150 then return fmtNum(v) + " SENSITIVE"
    if v <= 200 then return fmtNum(v) + " UNHEALTHY"
    if v <= 300 then return fmtNum(v) + " V.UNHEALTHY"
    return fmtNum(v) + " HAZARDOUS"
end function

' Moon phase at local noon on the given date, e.g. "WAXING GIBBOUS 72%"
function moonStr(dateStr as string) as string
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(dateStr + "T18:00:00")
    synodic = 29.530588853
    ' Reference new moon: 2000-01-06 18:14 UTC
    days = (dt.AsSeconds() - 947182440) / 86400
    age = days - Int(days / synodic) * synodic
    lit = Cint((1 - Cos(2 * m.PI * age / synodic)) / 2 * 100)
    names = ["NEW MOON", "WAXING CRESCENT", "FIRST QUARTER", "WAXING GIBBOUS", "FULL MOON", "WANING GIBBOUS", "LAST QUARTER", "WANING CRESCENT", "NEW MOON"]
    idx = Int((age / synodic) * 8 + 0.5)
    return names[idx] + " " + Str(lit).Trim() + "%"
end function

function distanceMi(lat1 as float, lon1 as float, lat2 as float, lon2 as float) as float
    rad = m.PI / 180
    dLat = (lat2 - lat1) * rad
    dLon = (lon2 - lon1) * rad
    a = Sin(dLat / 2) * Sin(dLat / 2) + Cos(lat1 * rad) * Cos(lat2 * rad) * Sin(dLon / 2) * Sin(dLon / 2)
    return 3958.8 * 2 * Atn(Sqr(a) / Sqr(1 - a))
end function

function bearingDeg(lat1 as float, lon1 as float, lat2 as float, lon2 as float) as float
    rad = m.PI / 180
    y = Sin((lon2 - lon1) * rad) * Cos(lat2 * rad)
    x = Cos(lat1 * rad) * Sin(lat2 * rad) - Sin(lat1 * rad) * Cos(lat2 * rad) * Cos((lon2 - lon1) * rad)
    ' atan2 from Atn
    if x > 0
        b = Atn(y / x)
    else if x < 0
        b = Atn(y / x) + m.PI
    else if y >= 0
        b = m.PI / 2
    else
        b = -m.PI / 2
    end if
    deg = b / rad
    while deg < 0
        deg = deg + 360
    end while
    while deg >= 360
        deg = deg - 360
    end while
    return deg
end function

function compass(deg as dynamic) as string
    if deg = invalid then return ""
    dirs = ["N", "NNE", "NE", "ENE", "E", "ESE", "SE", "SSE", "S", "SSW", "SW", "WSW", "W", "WNW", "NW", "NNW"]
    return dirs[Int((deg + 11.25) / 22.5) mod 16]
end function

sub renderCurrent(r as object)
    c = r.current
    isDay = true
    if c.is_day <> invalid
        if c.is_day = 0 then isDay = false
    end if
    m.curIcon.uri = iconFor(c.weather_code, isDay)
    m.curTemp.text = fmtNum(c.temperature_2m) + m.DEG
    m.curCond.text = describe(c.weather_code)
    m.curFeels.text = "FEELS LIKE " + fmtNum(c.apparent_temperature) + m.DEG
    vals = [fmtNum(c.relative_humidity_2m) + "%", fmtNum(c.dew_point_2m) + m.DEG, pressureStr(c.pressure_msl), windStr(c.wind_speed_10m, c.wind_direction_10m), visStr(c.visibility), aqiStr(r.aqi)]
    for i = 0 to vals.count() - 1
        m.curVals[i].text = vals[i]
    end for
    m.curUpdated.text = "LAST UPDATED " + timeNow()
end sub

sub renderHourly(r as object)
    h = r.hourly
    for i = 0 to 11
        cell = m.hr[i]
        ok = false
        if h <> invalid
            if h.time <> invalid
                if i < h.time.count() then ok = true
            end if
        end if
        if ok
            isDay = true
            if h.is_day <> invalid
                if h.is_day[i] = 0 then isDay = false
            end if
            cell.time.text = hourLabel(h.time[i])
            cell.icon.uri = iconFor(h.weather_code[i], isDay)
            cell.temp.text = fmtNum(h.temperature_2m[i]) + m.DEG
            cell.rain.text = "RAIN " + pctStr(h.precipitation_probability, i)
        else
            cell.time.text = "--"
            cell.icon.uri = ""
            cell.temp.text = ""
            cell.rain.text = ""
        end if
    end for
end sub

sub renderZone(r as object)
    c = r.current
    d = r.daily
    ' Written like an old NWS zone forecast
    m.zoneText[0].text = "TODAY..." + describe(d.weather_code[0]) + ". HIGH " + fmtNum(d.temperature_2m_max[0]) + "." + precipPhrase(d.precipitation_probability_max, 0)
    m.zoneText[1].text = "TONIGHT...LOW AROUND " + fmtNum(d.temperature_2m_min[1]) + ". WINDS " + windStr(c.wind_speed_10m, c.wind_direction_10m) + "."
    m.zoneText[2].text = "TOMORROW..." + describe(d.weather_code[1]) + ". HIGH " + fmtNum(d.temperature_2m_max[1]) + "." + precipPhrase(d.precipitation_probability_max, 1)
end sub

sub renderExtended(r as object)
    d = r.daily
    ' Extended forecast starts tomorrow
    for i = 0 to 4
        k = i + 1
        e = m.ext[i]
        e.day.text = dayName(d.time[k])
        e.icon.uri = iconFor(d.weather_code[k], true)
        e.desc.text = describe(d.weather_code[k])
        e.hi.text = fmtNum(d.temperature_2m_max[k]) + m.DEG
        e.lo.text = "LO " + fmtNum(d.temperature_2m_min[k]) + m.DEG
    end for
end sub

sub renderAlmanac(r as object)
    d = r.daily
    m.almHead[0].text = "TODAY"
    m.almHead[1].text = dayName(d.time[1])
    for j = 0 to 1
        rise = d.sunrise[j]
        sets = d.sunset[j]
        mins = minutesOf(sets) - minutesOf(rise)
        m.almVals[0][j].text = clock12(rise)
        m.almVals[1][j].text = clock12(sets)
        m.almVals[2][j].text = Str(mins \ 60).Trim() + "H " + Str(mins mod 60).Trim() + "M"
        m.almVals[3][j].text = fmtNum(d.temperature_2m_max[j]) + m.DEG + " / " + fmtNum(d.temperature_2m_min[j]) + m.DEG
        m.almVals[4][j].text = pctStr(d.precipitation_probability_max, j)
        m.almVals[5][j].text = moonStr(d.time[j])
    end for
end sub

' Part 107 go / caution / no-go advisory. Returns 0, 1 or 2.
function renderDrone(r as object) as integer
    c = r.current
    d = r.daily
    h = r.hourly
    mt = r.metar
    m.dLevel = 0
    m.dReasons_ = []

    ' Flight category and raw METAR
    station = ""
    cat = "--"
    if mt <> invalid
        station = safeStr(mt.icaoId)
        cat = safeStr(mt.fltCat)
        if cat = "" then cat = "--"
        if cat = "IFR" or cat = "LIFR" then flag(1, cat + " CONDITIONS AT " + station)
        m.dMetar.text = safeStr(mt.rawOb)
    else
        m.dMetar.text = "METAR UNAVAILABLE"
    end if
    if station <> "" then catText = cat + " (" + station + ")" else catText = cat

    ' Clouds: Part 107 requires 500 ft below clouds
    ceilText = "--"
    lowText = "--"
    if mt <> invalid
        ceilText = "NONE"
        lowText = "CLEAR"
        ceil = invalid
        low = invalid
        if mt.clouds <> invalid
            for each cl in mt.clouds
                cov = safeStr(cl.cover)
                if cl.base <> invalid
                    if low = invalid
                        low = cl.base
                        lowText = cov + " " + Str(cl.base).Trim() + " FT"
                    end if
                    if ceil = invalid
                        if cov = "BKN" or cov = "OVC" or cov = "OVX"
                            ceil = cl.base
                            ceilText = cov + " " + Str(cl.base).Trim() + " FT"
                        end if
                    end if
                end if
            end for
        end if
        if low <> invalid
            if low < m.LIMITS.cloudNoGo
                flag(2, "CLOUDS AT " + Str(low).Trim() + " FT - CANNOT KEEP 500 FT CLEARANCE")
            else if low < m.LIMITS.cloudCaution
                flag(1, "CLOUDS AT " + Str(low).Trim() + " FT - STAY BELOW " + Str(low - 500).Trim() + " FT")
            end if
        end if
    end if

    ' Visibility: Part 107 minimum is 3 statute miles
    vis = invalid
    if mt <> invalid then vis = metarVis(mt.visib)
    if vis = invalid and c.visibility <> invalid then vis = c.visibility / 1609.34
    visText = "--"
    if vis <> invalid
        if vis >= 10 then visText = "10+ SM" else visText = fmtNum(vis) + " SM"
        if vis < m.LIMITS.visMin then flag(2, "VISIBILITY UNDER 3 SM (PART 107 MINIMUM)")
    end if

    ' Wind at the surface and at 400 ft
    worst = 0
    for each v in [c.wind_speed_10m, c.wind_gusts_10m, c.wind_speed_120m]
        if v <> invalid
            if v > worst then worst = v
        end if
    end for
    if worst >= m.LIMITS.gustNoGo
        flag(2, "WIND / GUSTS " + fmtNum(worst) + " MPH")
    else if worst >= m.LIMITS.gustCaution
        flag(1, "GUSTY - WIND UP TO " + fmtNum(worst) + " MPH")
    end if
    sfc = windStr(c.wind_speed_10m, c.wind_direction_10m)
    if c.wind_gusts_10m <> invalid and c.wind_speed_10m <> invalid
        if Cint(c.wind_gusts_10m) > Cint(c.wind_speed_10m) + 2 then sfc = sfc + " G" + fmtNum(c.wind_gusts_10m)
    end if

    ' Precipitation now and soon
    code = c.weather_code
    if code <> invalid
        if code >= 95
            flag(2, "THUNDERSTORMS IN THE AREA")
        else if code >= 51
            flag(2, "PRECIPITATION FALLING")
        end if
    end if
    pmax = invalid
    if h <> invalid
        if h.precipitation_probability <> invalid
            for i = 0 to 2
                p = h.precipitation_probability[i]
                if p <> invalid
                    if pmax = invalid then pmax = p
                    if p > pmax then pmax = p
                end if
            end for
        end if
    end if
    if pmax <> invalid
        if pmax >= m.LIMITS.precipCaution then flag(1, "RAIN CHANCE " + fmtNum(pmax) + "% NEXT 3 HRS")
    end if

    ' Severe weather alerts
    if r.alerts <> invalid
        for each a in r.alerts
            if a.severity = "Severe" or a.severity = "Extreme" then flag(2, UCase(a.event) + " IN EFFECT")
        end for
    end if

    ' Geomagnetic activity can degrade GPS
    kpText = "--"
    if r.kp <> invalid
        kp = r.kp
        kpText = oneDecimal(kp)
        if kp >= m.LIMITS.kpCaution
            kpText = kpText + " (STORM)"
            flag(1, "KP " + oneDecimal(kp) + " - GPS MAY BE DEGRADED")
        else if kp >= 4
            kpText = kpText + " (ACTIVE)"
        else
            kpText = kpText + " (QUIET)"
        end if
    end if

    ' Temporary flight restrictions: active here = no-go, active nearby = caution
    tfr = tfrSummary(r)
    if tfr.here <> invalid
        flag(2, "TFR IN EFFECT HERE: " + tfr.here.place)
    else if tfr.near <> invalid
        flag(1, "TFR ACTIVE " + fmtNum(tfr.near.dist) + " MI " + tfrDir(tfr.near, r.loc) + ": " + tfr.near.place)
    end if

    ' Cold batteries
    if c.temperature_2m <> invalid
        if c.temperature_2m < m.LIMITS.cold then flag(1, "COLD - REDUCED BATTERY LIFE")
    end if

    ' Civil twilight; night ops need anti-collision lighting
    off = twilightOffset(r.loc.lat, d.time[0])
    dawn = minutesOf(d.sunrise[0]) - off
    dusk = minutesOf(d.sunset[0]) + off
    twText = to12(dawn \ 60, dawn mod 60) + " - " + to12(dusk \ 60, dusk mod 60)
    now = nowMinutes()
    if now < dawn or now > dusk then flag(1, "NIGHT - ANTI-COLLISION LIGHTS REQUIRED")

    vals = [catText, ceilText, lowText, visText, sfc, windStr(c.wind_speed_120m, c.wind_direction_120m), kpText, twText, tfr.text]
    for i = 0 to vals.count() - 1
        m.dVals[i].text = vals[i]
    end for
    if tfr.here <> invalid
        m.dVals[8].color = m.RED
    else if tfr.near <> invalid or tfr.soon <> invalid
        m.dVals[8].color = m.YELLOW
    else
        m.dVals[8].color = m.WHITE
    end if

    verdicts = ["GO", "CAUTION", "NO-GO"]
    colors = ["0x1E9E3AFF", "0xC99400FF", "0xC81E1EFF"]
    m.dVerdict.text = verdicts[m.dLevel]
    m.dBox.color = colors[m.dLevel]
    if m.dReasons_.count() = 0
        m.dReasons.text = "ALL CHECKS WITHIN LIMITS"
    else
        m.dReasons.text = "- " + m.dReasons_.Join(m.NL + "- ")
    end if
    return m.dLevel
end function

sub flag(level as integer, reason as string)
    if level > m.dLevel then m.dLevel = level
    m.dReasons_.push(reason)
end sub

sub renderTicker(r as object, droneLevel as integer)
    c = r.current
    d = r.daily
    t = ""
    if m.arcade then t = "INSERT COIN ... "
    if m.alertActive
        names = []
        for each a in r.alerts
            names.push(UCase(a.event))
        end for
        t = t + "*** " + names.Join(" / ") + " IN EFFECT *** " + UCase(r.alerts[0].headline) + " ... "
    end if
    if m.rainSoonMins <> invalid then t = t + "HEADS UP: RAIN STARTING IN ABOUT " + Str(m.rainSoonMins).Trim() + " MINUTES ... "
    t = t + "CURRENTLY IN " + UCase(r.loc.city) + ": " + fmtNum(c.temperature_2m) + m.DEG + "F AND " + describe(c.weather_code)
    t = t + " ... TODAY'S HIGH " + fmtNum(d.temperature_2m_max[0]) + m.DEG + " ... TONIGHT'S LOW " + fmtNum(d.temperature_2m_min[1]) + m.DEG
    for each tip in reminders(r)
        t = t + " ... " + tip
    end for
    t = t + " ... HUMIDITY " + fmtNum(c.relative_humidity_2m) + "% ... WIND " + windStr(c.wind_speed_10m, c.wind_direction_10m)
    verdicts = ["GO", "CAUTION", "NO-GO"]
    t = t + " ... DRONE FLIGHT STATUS: " + verdicts[droneLevel]
    tfr = tfrSummary(r)
    if tfr.here <> invalid
        t = t + " ... NO-FLY: TFR IN EFFECT HERE (" + tfr.here.place + ")"
    else if tfr.near <> invalid
        t = t + " ... TFR ACTIVE " + fmtNum(tfr.near.dist) + " MI " + tfrDir(tfr.near, r.loc) + ": " + tfr.near.place
    end if
    if tfr.soon <> invalid
        t = t + " ... UPCOMING TFR: " + tfr.soon.place + " " + shortDate(tfr.soon.start)
        if tfr.soon.ends > 0 then t = t + " - " + shortDate(tfr.soon.ends)
    end if
    nx = nextTide(r.tides)
    if nx <> invalid
        if nx.type = "H" then kind = "HIGH" else kind = "LOW"
        t = t + " ... NEXT " + kind + " TIDE " + clock12(Left(nx.t, 10) + "T" + Mid(nx.t, 12, 5))
    end if
    hol = holiday()
    if hol <> invalid
        if hol.greeting <> "" then t = t + " ... " + hol.greeting
    end if
    t = t + " ... " + seasonStr()
    t = t + " ... AIR QUALITY " + aqiStr(r.aqi)
    if r.marine <> invalid
        if r.marine.pcola <> invalid then t = t + " ... GULF WATER " + fmtNum(r.marine.pcola.sea_surface_temperature) + m.DEG
    end if
    if r.surf <> invalid
        if not r.surf.stale and r.surf.rip <> "" then t = t + " ... RIP CURRENT RISK " + r.surf.rip
    end if
    if r.tropical <> invalid
        if r.tropical.storms.count() > 0 then t = t + " ... " + Str(r.tropical.storms.count()).Trim() + " ACTIVE ATLANTIC TROPICAL SYSTEM(S)"
    end if
    t = t + " ... UPDATED " + timeNow() + " ... PRESS LEFT/RIGHT TO CHANGE PAGES, UP TO PIN A PAGE, OK TO REFRESH, PLAY/PAUSE FOR MUSIC ..."
    m.tickerBase = t
    m.tickerNext = invalid
    setTicker(withRadio(t))
end sub

' ---------- regional observations, tides ----------

sub renderRegional(r as object)
    list = r.regional
    towns = ["MILTON", "PACE", "PENSACOLA", "GULF BREEZE", "PENSACOLA BEACH", "NAVARRE", "CRESTVIEW", "FORT WALTON BEACH", "MOBILE, AL"]
    for i = 0 to 8
        row = m.reg[i]
        row.name.text = towns[i]
        c = invalid
        if list <> invalid
            if i < list.count() then c = list[i]
        end if
        ok = false
        if c <> invalid
            if c.temperature_2m <> invalid then ok = true
        end if
        if ok
            isDay = true
            if c.is_day <> invalid
                if c.is_day = 0 then isDay = false
            end if
            row.icon.uri = iconFor(c.weather_code, isDay)
            row.temp.text = fmtNum(c.temperature_2m) + m.DEG
            row.cond.text = describe(c.weather_code)
            row.wind.text = windStr(c.wind_speed_10m, c.wind_direction_10m)
        else
            row.icon.uri = ""
            row.temp.text = "--"
            row.cond.text = ""
            row.wind.text = ""
        end if
    end for
end sub

' Local wall-clock seconds for "2026-11-12 11:23", comparable with localWallSecs()
function tideSecs(t as string) as integer
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(Left(t, 10) + "T" + Mid(t, 12, 5) + ":00")
    return dt.AsSeconds()
end function

function localWallSecs() as integer
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return dt.AsSeconds()
end function

' Water level to one decimal, without "-0.0"
function feetStr(v as float) as string
    n = Int(Abs(v) * 10 + 0.5)
    s = Str(n \ 10).Trim() + "." + Str(n mod 10).Trim()
    if v < 0 and n > 0 then s = "-" + s
    return s + " FT"
end function

function nextTide(t as dynamic) as dynamic
    if t = invalid then return invalid
    now = localWallSecs()
    for each e in t.events
        if tideSecs(e.t) > now then return e
    end for
    return invalid
end function

sub renderTides(r as object)
    t = r.tides
    if t = invalid
        for i = 0 to 3
            row = m.tideRows[i]
            if i = 0 then row.kind.text = "TIDE DATA UNAVAILABLE" else row.kind.text = ""
            row.time.text = ""
            row.ht.text = ""
        end for
        m.tideNow.text = ""
        m.tideChart.visible = false
        return
    end if
    m.tideChart.visible = true
    now = localWallSecs()
    upcoming = []
    for each e in t.events
        if tideSecs(e.t) > now and upcoming.count() < 4 then upcoming.push(e)
    end for
    for i = 0 to 3
        row = m.tideRows[i]
        if i < upcoming.count()
            e = upcoming[i]
            if e.type = "H"
                row.kind.text = "HIGH"
                row.kind.color = m.YELLOW
            else
                row.kind.text = "LOW"
                row.kind.color = m.CYAN
            end if
            row.time.text = clock12(Left(e.t, 10) + "T" + Mid(e.t, 12, 5)) + " " + dayName(Left(e.t, 10))
            row.ht.text = feetStr(e.v)
        else
            row.kind.text = ""
            row.time.text = ""
            row.ht.text = ""
        end if
    end for
    lv = t.levels
    if lv.count() < 2 then return
    ' Rising or falling right now
    hr = nowMinutes() / 60.0
    k = Int(hr)
    if k > lv.count() - 2 then k = lv.count() - 2
    level = lv[k] + (lv[k + 1] - lv[k]) * (hr - k)
    if lv[k + 1] >= lv[k] then dirText = "RISING" else dirText = "FALLING"
    m.tideNow.text = "NOW: " + feetStr(level) + " AND " + dirText
    ' Curve for today, scaled to fit 400 px
    lo = lv[0]
    hi = lv[0]
    for each v in lv
        if v < lo then lo = v
        if v > hi then hi = v
    end for
    lo = lo - 0.2
    hi = hi + 0.2
    last = lv.count() - 1
    ' Heights of the curve at 97 points (every 15 minutes, both ends included)
    tops = []
    for i = 0 to 96
        x = i / 4.0
        j = Int(x)
        if j >= last then j = last - 1
        if j < 0 then j = 0
        v = lv[j] + (lv[j + 1] - lv[j]) * (x - j)
        tops.push(400 - (v - lo) / (hi - lo) * 400)
    end for
    ' The water under the curve, one 2 px strip at a time
    for k = 0 to 369
        p = (k * 2 + 1) / 740.0 * 96   ' position along the 96 steps
        j = Int(p)
        if j > 95 then j = 95
        top = tops[j] + (tops[j + 1] - tops[j]) * (p - j)
        bar = m.tideBars[k]
        bar.translation = [k * 2, top]
        bar.height = 400 - top
    end for
    ' The line: each segment runs from one point to the next, tilted to match
    for i = 0 to 95
        x0 = i * 740 / 96.0
        x1 = (i + 1) * 740 / 96.0
        dx = x1 - x0
        dy = tops[i + 1] - tops[i]
        seg = m.tideSegs[i]
        seg.translation = [x0, tops[i] - 2.5]
        seg.width = Sqr(dx * dx + dy * dy) + 1.5   ' a hair long so the joints overlap
        ' Roku turns counterclockwise for positive angles; the screen's y runs downward
        seg.rotation = -Atn(dy / dx)
    end for
    m.tideNowLine.translation = [hr / 24 * 740, 0]
end sub

' ---------- satellite ----------

' Visible pictures by day, infrared at night
function satProduct() as string
    if m.data = invalid then return "IR"
    d = m.data.daily
    now = nowMinutes()
    if now > minutesOf(d.sunrise[0]) + 30 and now < minutesOf(d.sunset[0]) - 30 then return "VIS"
    return "IR"
end function

' Satellite frames every 15 minutes, ending about 20 minutes ago (processing delay). Called just before
' the satellite page comes up; only frames it doesn't already have are downloaded.
sub ensureSatellite()
    product = satProduct()
    if product = "VIS"
        m.satKind.text = "VISIBLE (DAYTIME)"
        info = "SUNLIGHT ON THE CLOUDS, AS SEEN FROM 22,000 MILES UP."
    else
        m.satKind.text = "INFRARED (NIGHT)"
        info = "CLOUD-TOP TEMPERATURES. BRIGHTER = COLDER, HIGHER CLOUDS AND STRONGER STORMS."
    end if
    m.satText.text = info + m.NL + m.NL + "LAST 2 HOURS, LOOPING."
    wanted = []
    for each ts in frameTimes(m.SAT_FRAMES, m.SAT_STEP, 20)
        wanted.push(product + "|" + ts)
    end for
    m.satOrder = syncFrames(m.satFrames, m.satKeys, wanted, "satellite")
    onSatLoad()
end sub

' LOADING / UNAVAILABLE until the newest satellite frame is in
sub onSatLoad()
    if m.satOrder = invalid then return
    st = m.satFrames[m.satOrder[m.SAT_FRAMES - 1]].loadStatus
    if st = "ready"
        m.satStatus.visible = false
    else if st = "failed"
        m.satStatus.text = "SATELLITE UNAVAILABLE"
        m.satStatus.visible = true
    else
        m.satStatus.text = "LOADING SATELLITE..."
        m.satStatus.visible = true
    end if
end sub

sub onSatTick()
    m.satStep = (m.satStep + 1) mod (m.SAT_FRAMES + 3)
    idx = m.satStep
    if idx > m.SAT_FRAMES - 1 then idx = m.SAT_FRAMES - 1
    showSatFrame(idx)
end sub

sub showSatFrame(idx as integer)
    ' idx counts in time order; m.satOrder says which poster holds that frame
    shown = -1
    if m.satOrder <> invalid then shown = m.satOrder[idx]
    for i = 0 to m.SAT_FRAMES - 1
        m.satFrames[i].visible = (i = shown)
    end for
    ago = (m.SAT_FRAMES - 1 - idx) * m.SAT_STEP
    if ago = 0
        m.satFrameLbl.text = "LATEST IMAGE"
    else
        t = ""
        if ago >= 60 then t = Str(ago \ 60).Trim() + " HR "
        if ago mod 60 > 0 then t = t + Str(ago mod 60).Trim() + " MIN "
        m.satFrameLbl.text = t + "EARLIER"
    end if
end sub

' ---------- flight restrictions ----------

' Nearby TFRs: the one in effect here, the nearest active one, the next one within 7 days
function tfrSummary(r as object) as object
    out = {here: invalid, near: invalid, soon: invalid, text: "--"}
    if r.tfrs = invalid then return out
    now = CreateObject("roDateTime").AsSeconds()
    for each t in r.tfrs
        active = (t.start = 0 or t.start <= now) and (t.ends = 0 or t.ends > now)
        if active and t.dist = 0 and out.here = invalid
            out.here = t
        else if active
            if out.near = invalid
                out.near = t
            else if t.dist < out.near.dist
                out.near = t
            end if
        else if t.start > 0 and t.start - now < 7 * 86400 and out.soon = invalid
            out.soon = t
        end if
    end for
    if out.here <> invalid
        out.text = "IN EFFECT HERE"
        if out.here.ends > 0 then out.text = out.text + " TO " + dayRange(out.here.ends, 0)
    else if out.near <> invalid
        out.text = "ACTIVE " + fmtNum(out.near.dist) + " MI " + tfrDir(out.near, r.loc)
        if out.near.ends > 0 then out.text = out.text + " TO " + dayRange(out.near.ends, 0)
    else if out.soon <> invalid
        out.text = out.soon.place.Split(",")[0] + " " + dayRange(out.soon.start, out.soon.ends)
    else
        out.text = "NONE"
    end if
    return out
end function

function tfrDir(t as object, loc as object) as string
    return compass(bearingDeg(loc.lat, loc.lon, t.clat, t.clon))
end function

function localDate(secs as integer) as object
    dt = CreateObject("roDateTime")
    dt.FromSeconds(secs)
    dt.ToLocalTime()
    return dt
end function

' "NOV 16", "NOV 16-20" or "NOV 30-DEC 2" (UTC seconds in, local dates out)
function dayRange(a as integer, b as integer) as string
    months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    s = localDate(a)
    t = months[s.GetMonth() - 1] + " " + Str(s.GetDayOfMonth()).Trim()
    if b > 0
        e = localDate(b)
        if e.GetMonth() <> s.GetMonth()
            t = t + "-" + months[e.GetMonth() - 1] + " " + Str(e.GetDayOfMonth()).Trim()
        else if e.GetDayOfMonth() <> s.GetDayOfMonth()
            t = t + "-" + Str(e.GetDayOfMonth()).Trim()
        end if
    end if
    return t
end function

' "NOV 16 8:00 AM"
function shortDate(secs as integer) as string
    d = localDate(secs)
    return dayRange(secs, 0) + " " + to12(d.GetHours(), d.GetMinutes())
end function

' ---------- weather-reactive background ----------

' Clouds, rain, fog or lightning behind the panels, matching the current conditions
sub setEffects(c as object)
    code = c.weather_code
    ' The engineer's menu preview overrides the real conditions
    fxCodes = {"PARTLY CLOUDY": 2, "CLOUDY": 3, "RAIN": 63, "HEAVY RAIN": 65, "FOG": 45, "SNOW": 73, "LIGHTNING": 95, "NONE": 0}
    if m.preview.fx <> "AUTO" then code = fxCodes[m.preview.fx]
    rain = false
    heavy = false
    fog = false
    storm = false
    snow = false
    if code <> invalid
        rain = (code >= 51 and code <= 67) or (code >= 80 and code <= 82) or code >= 95
        heavy = (code = 65 or code = 82 or code >= 95)
        fog = (code = 45 or code = 48)
        storm = (code >= 95)
        snow = (code >= 71 and code <= 77) or code = 85 or code = 86
    end if
    ' Clouds: light for partly cloudy, gray for overcast and snow, dark under rain, darkest in a storm
    cloudOn = true
    sky = -1
    if code <> invalid then sky = code   ' a missing code can't be compared to a number
    if storm
        cloudOpacity = 0.95 : cloudTint = "0x6B6B6BFF"
    else if rain
        cloudOpacity = 0.9 : cloudTint = "0x999999FF"
    else if snow
        cloudOpacity = 0.85 : cloudTint = "0xD9D9D9FF"
    else if sky = 3
        cloudOpacity = 0.85 : cloudTint = "0xC7C7C7FF"
    else if sky = 2
        cloudOpacity = 0.5 : cloudTint = "0xFFFFFFFF"
    else
        cloudOn = false
    end if
    setGroupImage(m.fxCloud, "pkg:/images/fx_clouds.png", cloudOn)
    m.fxCloud.visible = cloudOn
    if cloudOn
        m.fxCloud.opacity = cloudOpacity
        for each p in m.fxCloud.getChildren(-1, 0)
            p.blendColor = cloudTint
        end for
        if m.cloudAnim.state <> "running" then m.cloudAnim.control = "start"
    else
        m.cloudAnim.control = "stop"
    end if
    m.fxRain.visible = rain
    setGroupImage(m.fxRain, "pkg:/images/fx_rain_full.png", rain)
    setGroupImage(m.fxFog, "pkg:/images/fx_fog.png", fog)
    if rain
        if heavy
            m.rainAnim.duration = 0.55
            m.fxRain.opacity = 0.9
        else
            m.rainAnim.duration = 0.9
            m.fxRain.opacity = 0.6
        end if
        m.rainAnim.control = "start"
    else
        m.rainAnim.control = "stop"
    end if
    m.fxFog.visible = fog
    if fog then m.fogAnim.control = "start" else m.fogAnim.control = "stop"
    m.lightning = storm
    m.flashTimer.control = "stop"
    if storm then scheduleFlash()
end sub

' Loads a full-screen overlay's image only while it's on, and lets go of it (and its graphics
' memory) when it's off
sub setGroupImage(group as object, uri as string, isOn as boolean)
    if not isOn then uri = ""
    for each p in group.getChildren(-1, 0)
        if p.uri <> uri then p.uri = uri
    end for
end sub

' A double flicker every 6-20 seconds
sub scheduleFlash()
    m.flashTimer.duration = 6 + Rnd(14)
    m.flashTimer.control = "start"
end sub

sub onFlash()
    if not m.lightning then return
    m.flashAnim.control = "start"
    scheduleFlash()
end sub

' ---------- seasonal themes ----------

' Days since 1970 for a calendar date (noon UTC, so daylight saving can't shift it)
function dayNum(y as integer, mo as integer, d as integer) as integer
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(Str(y).Trim() + "-" + pad2(mo) + "-" + pad2(d) + "T12:00:00")
    return dt.AsSeconds() \ 86400
end function

' Western Easter (Anonymous Gregorian algorithm) as a day number
function easterDay(y as integer) as integer
    a = y mod 19
    b = y \ 100
    c = y mod 100
    d = b \ 4
    e = b mod 4
    f = (b + 8) \ 25
    g = (b - f + 1) \ 3
    h = (19 * a + b - d - g + 15) mod 30
    i = c \ 4
    k = c mod 4
    l = (32 + 2 * e + 2 * i - h - k) mod 7
    mm = (a + 11 * h + 22 * l) \ 451
    month = (h + l - 7 * mm + 114) \ 31
    day = ((h + l - 7 * mm + 114) mod 31) + 1
    return dayNum(y, month, day)
end function

' Day of the week for a date (0 = Sunday)
function weekdayOf(y as integer, mo as integer, d as integer) as integer
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(Str(y).Trim() + "-" + pad2(mo) + "-" + pad2(d) + "T12:00:00")
    return dt.GetDayOfWeek()
end function

' Day of the month of the nth given weekday (0 = Sunday), e.g. the fourth Thursday
function nthWeekday(y as integer, mo as integer, weekday as integer, n as integer) as integer
    return 1 + (weekday - weekdayOf(y, mo, 1) + 7) mod 7 + (n - 1) * 7
end function

' Every holiday in year y, as day numbers
function holidayDates(y as integer) as object
    e = easterDay(y)
    ' Memorial Day: the last Monday of May
    may31 = weekdayOf(y, 5, 31)
    memorial = 31 - (may31 + 6) mod 7
    return {
        newyear: dayNum(y, 1, 1), mardigras: e - 47, valentine: dayNum(y, 2, 14), stpat: dayNum(y, 3, 17), easter: e,
        memorial: dayNum(y, 5, memorial), july4: dayNum(y, 7, 4), labor: dayNum(y, 9, nthWeekday(y, 9, 1, 1)),
        halloween: dayNum(y, 10, 31), veterans: dayNum(y, 11, 11), thanks: dayNum(y, 11, nthWeekday(y, 11, 4, 4)), xmas: dayNum(y, 12, 25)
    }
end function

' The holiday whose 14-day window today falls in (the nearest when two overlap), or invalid.
' Gives its look, the days left, the two banner lines and a ticker line.
function holiday() as dynamic
    key = m.preview.theme
    days = 0
    if key = ""
        dt = CreateObject("roDateTime")
        dt.ToLocalTime()
        today = dayNum(dt.GetYear(), dt.GetMonth(), dt.GetDayOfMonth())
        best = -1
        for each y in [dt.GetYear(), dt.GetYear() + 1]
            dates = holidayDates(y)
            for each k in dates
                daysLeft = dates[k] - today
                if daysLeft >= 0 and daysLeft <= 14 and (best < 0 or daysLeft < best)
                    best = daysLeft
                    key = k
                end if
            end for
        end for
        if key = "" then return invalid
        days = best
    end if
    h = m.HOLIDAYS[key]
    if days = 0
        banner = h.day
        greet = h.greeting
    else if days = 1
        banner = [h.name, "TOMORROW"]
        greet = h.name + " IS TOMORROW"
    else
        banner = [h.name, "IN " + Str(days).Trim() + " DAYS"]
        greet = Str(days).Trim() + " DAYS UNTIL " + h.name
    end if
    return {theme: key, title: h.title, days: days, banner: banner, greeting: greet}
end function

' Header art: storm mode first, then the holiday, then Arcade Mode's cabinet, then the normal header;
' plus the season countdown
sub applyTheme()
    hol = holiday()
    if m.stormMode
        uri = "pkg:/images/header_storm.png"
        m.title.color = "0xFFFFFFFF"
    else if hol <> invalid
        uri = "pkg:/images/header_" + hol.theme + ".png"
        m.title.color = hol.title
    else if m.arcade
        uri = "pkg:/images/header_arcade.png"
        m.title.color = "0xFFF4B0FF"
    else
        uri = "pkg:/images/header.png"
        m.title.color = "0xFFF4B0FF"
    end if
    if m.header.uri <> uri then m.header.uri = uri
    ' Arcade Mode: pixel logo instead of the title text, CRT scanlines over everything
    m.title.visible = not m.arcade
    m.logo.visible = m.arcade
    m.crt.visible = m.arcade
    ' The arcade images are only loaded while Arcade Mode is on
    if m.arcade then logoUri = "pkg:/images/logo_arcade.png" else logoUri = ""
    if m.logo.uri <> logoUri then m.logo.uri = logoUri
    lines = m.top.findNode("crtLines")
    vignette = m.top.findNode("crtVignette")
    if m.arcade
        if lines.uri = "" then lines.uri = "pkg:/images/fx_scanlines.png"
        if vignette.uri = "" then vignette.uri = "pkg:/images/fx_vignette.png"
    else
        lines.uri = ""
        vignette.uri = ""
    end if
    updateBanner()
end sub

' The middle of the header: the hurricane-season countdown, taking turns every 10 seconds with the
' holiday countdown while one is coming up. The alert badge takes the same spot during alerts.
sub updateBanner()
    hol = holiday()
    banner = seasonBanner()
    if hol <> invalid
        if (CreateObject("roDateTime").AsSeconds() \ 10) mod 2 = 0 then banner = hol.banner
    end if
    m.season1.text = banner[0]
    m.season2.text = banner[1]
    m.season.visible = not m.alertActive
end sub

' ---------- hourly voice ----------

sub hourlyVoice(h as integer, mins as integer)
    if not m.voiceOn or m.data = invalid or mins <> 0 or h = m.lastVoiceHour then return
    m.lastVoiceHour = h
    if isNight() then return   ' quiet during the dimming hours
    speakTime(h)
end sub

' "It's 7 o'clock in Milton. 51 degrees and clear."
sub speakTime(h as integer)
    c = m.data.current
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    cond = LCase(describe(c.weather_code))
    cond = cond.Replace("t'storms", "thunderstorms").Replace("w/", "with")
    s = "It's " + Str(h12).Trim() + " o'clock in " + m.data.loc.city + ". " + fmtNum(c.temperature_2m) + " degrees and " + cond + "."
    if m.stormMode then s = s + " A " + m.data.alerts[0].event + " is in effect."
    announce(s, false)
end sub

' ---------- radar ----------

' Timestamps (UTC, YYYYMMDDHHMM) for a loop: `count` frames `stepMin` apart, ending `delayMin` ago
function frameTimes(count as integer, stepMin as integer, delayMin as integer) as object
    stepSecs = stepMin * 60
    last = CreateObject("roDateTime").AsSeconds() - delayMin * 60
    last = last - (last mod stepSecs)
    out = []
    for i = count - 1 to 0 step -1
        f = CreateObject("roDateTime")
        f.FromSeconds(last - i * stepSecs)
        out.push(Str(f.GetYear()).Trim() + pad2(f.GetMonth()) + pad2(f.GetDayOfMonth()) + pad2(f.GetHours()) + pad2(f.GetMinutes()))
    end for
    return out
end function

' Points a loop's posters at the wanted frames, downloading only frames it doesn't already have:
' a poster still showing a wanted frame keeps it, and only the new ones get a new address.
' keys[i] is the frame poster i holds. Returns poster indexes in time order.
function syncFrames(posters as object, keys as object, wanted as object, kind as string) as object
    order = []
    used = {}
    for each w in wanted
        found = -1
        for i = 0 to keys.count() - 1
            if keys[i] = w then found = i
        end for
        order.push(found)
        if found >= 0 then used[Str(found).Trim()] = true
    end for
    spare = []
    for i = 0 to posters.count() - 1
        if not used.DoesExist(Str(i).Trim()) then spare.push(i)
    end for
    for j = 0 to order.count() - 1
        if order[j] < 0
            i = spare.Shift()
            keys[i] = wanted[j]
            if kind = "radar"
                posters[i].uri = m.RADAR_URL + wanted[j]
            else
                parts = wanted[j].Split("|")
                posters[i].uri = m.SAT_URL + "&goes_product=" + parts[0] + "&ts=" + parts[1]
            end if
            order[j] = i
        end if
    end for
    return order
end function

' Radar frames every 5 minutes, ending about 10 minutes ago (data delay). Called just before the
' radar page comes up, never in the background.
sub ensureRadar()
    m.radarOrder = syncFrames(m.radarFrames, m.radarKeys, frameTimes(m.RADAR_FRAMES, 5, 10), "radar")
    onRadarLoad()
end sub

' Loads radar / satellite pictures for page i and the page after it, so they're ready in time
sub prepareFrames(i as integer)
    n = m.order.count()
    if n = 0 then return
    k = m.order[i mod n]
    nxt = m.order[(i + 1) mod n]
    if k = "radar" or nxt = "radar" then ensureRadar()
    if k = "satellite" or nxt = "satellite" then ensureSatellite()
end sub

function nextHoursPct() as string
    if m.data = invalid then return "--"
    h = m.data.hourly
    if h = invalid then return "--"
    if h.precipitation_probability = invalid then return "--"
    best = invalid
    for i = 0 to 2
        p = h.precipitation_probability[i]
        if p <> invalid
            if best = invalid then best = p
            if p > best then best = p
        end if
    end for
    if best = invalid then return "--"
    return fmtNum(best) + "%"
end function

' LOADING / UNAVAILABLE until the newest radar frame is in
sub onRadarLoad()
    if m.radarOrder = invalid then return
    st = m.radarFrames[m.radarOrder[m.RADAR_FRAMES - 1]].loadStatus
    if st = "ready"
        m.radarStatus.visible = false
    else if st = "failed"
        m.radarStatus.text = "RADAR UNAVAILABLE"
        m.radarStatus.visible = true
    else
        m.radarStatus.text = "LOADING RADAR..."
        m.radarStatus.visible = true
    end if
end sub

sub onRadarTick()
    ' Play the loop, then hold on the latest frame for a moment
    m.radarStep = (m.radarStep + 1) mod (m.RADAR_FRAMES + 4)
    idx = m.radarStep
    if idx > m.RADAR_FRAMES - 1 then idx = m.RADAR_FRAMES - 1
    showRadarFrame(idx)
end sub

sub showRadarFrame(idx as integer)
    ' idx counts in time order; m.radarOrder says which poster holds that frame
    shown = -1
    if m.radarOrder <> invalid then shown = m.radarOrder[idx]
    for i = 0 to m.RADAR_FRAMES - 1
        m.radarFrames[i].visible = (i = shown)
    end for
    if idx = m.RADAR_FRAMES - 1
        m.radarFrameLbl.text = "LATEST IMAGE"
    else
        m.radarFrameLbl.text = Str((m.RADAR_FRAMES - 1 - idx) * 5).Trim() + " MINUTES EARLIER"
    end if
end sub

' ---------- formatting helpers ----------

function safeStr(s as dynamic) as string
    if s = invalid then return ""
    return s
end function

function fmtNum(n as dynamic) as string
    if n = invalid then return "--"
    return Str(Cint(n)).Trim()
end function

function oneDecimal(n as dynamic) as string
    v = Int(n * 10 + 0.5)
    return Str(v \ 10).Trim() + "." + Str(v mod 10).Trim()
end function

function pad2(n as integer) as string
    return Right("0" + Str(n).Trim(), 2)
end function

function pctStr(arr as dynamic, i as integer) as string
    if arr = invalid then return "--"
    if arr[i] = invalid then return "--"
    return fmtNum(arr[i]) + "%"
end function

function precipPhrase(arr as dynamic, i as integer) as string
    if arr = invalid then return ""
    p = arr[i]
    if p = invalid then return ""
    if p < 20 then return ""
    return " CHANCE OF PRECIPITATION " + fmtNum(p) + " PERCENT."
end function

function pressureStr(hpa as dynamic) as string
    if hpa = invalid then return "--"
    v = Int(hpa * 2.953 + 0.5)
    return Str(Int(v / 100)).Trim() + "." + pad2(v mod 100) + " IN"
end function

function visStr(meters as dynamic) as string
    if meters = invalid then return "--"
    miles = meters / 1609.34
    if miles >= 10 then return "10+ MI"
    if miles < 1 then return "< 1 MI"
    return Str(Cint(miles)).Trim() + " MI"
end function

' METAR visibility arrives as a number or a string like "10+"
function metarVis(v as dynamic) as dynamic
    if v = invalid then return invalid
    t = type(v)
    if t = "roString" or t = "String"
        if Instr(1, v, "+") > 0 then return 10.0
        if v = "" then return invalid
        return Val(v)
    end if
    return v
end function

function windStr(speed as dynamic, deg as dynamic) as string
    if speed = invalid then return "--"
    s = Cint(speed)
    if s < 1 then return "CALM"
    if deg = invalid then return Str(s).Trim() + " MPH"
    dirs = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
    idx = Int((deg + 22.5) / 45) mod 8
    return dirs[idx] + " " + Str(s).Trim() + " MPH"
end function

function describe(code as dynamic) as string
    if code = invalid then return "UNKNOWN"
    names = {
        "0": "CLEAR", "1": "MOSTLY CLEAR", "2": "PARTLY CLOUDY", "3": "CLOUDY",
        "45": "FOG", "48": "FREEZING FOG",
        "51": "LIGHT DRIZZLE", "53": "DRIZZLE", "55": "HEAVY DRIZZLE",
        "56": "FREEZING DRIZZLE", "57": "FREEZING DRIZZLE",
        "61": "LIGHT RAIN", "63": "RAIN", "65": "HEAVY RAIN",
        "66": "FREEZING RAIN", "67": "FREEZING RAIN",
        "71": "LIGHT SNOW", "73": "SNOW", "75": "HEAVY SNOW", "77": "SNOW GRAINS",
        "80": "RAIN SHOWERS", "81": "RAIN SHOWERS", "82": "HEAVY SHOWERS",
        "85": "SNOW SHOWERS", "86": "SNOW SHOWERS",
        "95": "T'STORMS", "96": "T'STORMS W/ HAIL", "99": "T'STORMS W/ HAIL"
    }
    key = Str(code).Trim()
    if names.DoesExist(key) then return names[key]
    return "UNKNOWN"
end function

function iconFor(code as dynamic, isDay as boolean) as string
    name = "cloudy"
    if code <> invalid
        if code <= 1
            if isDay then name = "sun" else name = "moon"
        else if code = 2
            if isDay then name = "partly" else name = "partly_night"
        else if code = 3
            name = "cloudy"
        else if code = 45 or code = 48
            name = "fog"
        else if code >= 51 and code <= 67
            name = "rain"
        else if code >= 71 and code <= 77
            name = "snow"
        else if code >= 80 and code <= 82
            name = "rain"
        else if code = 85 or code = 86
            name = "snow"
        else if code >= 95
            name = "thunder"
        end if
    end if
    ' Pixel-art icons in Arcade Mode
    if m.arcade then return "pkg:/images/px_" + name + ".png"
    return "pkg:/images/wx_" + name + ".png"
end function

function dayName(dateStr as string) as string
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(dateStr + "T12:00:00")
    return UCase(Left(dt.GetWeekday(), 3))
end function

function minutesOf(iso as string) as integer
    return Int(Val(Mid(iso, 12, 2))) * 60 + Int(Val(Mid(iso, 15, 2)))
end function

function to12(h as integer, mins as integer) as string
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    return Str(h12).Trim() + ":" + pad2(mins) + " " + ap
end function

function clock12(iso as string) as string
    return to12(Int(Val(Mid(iso, 12, 2))), Int(Val(Mid(iso, 15, 2))))
end function

function hourLabel(iso as string) as string
    h = Int(Val(Mid(iso, 12, 2)))
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    return Str(h12).Trim() + " " + ap
end function

function timeNow() as string
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return to12(dt.GetHours(), dt.GetMinutes())
end function

function nowMinutes() as integer
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    return dt.GetHours() * 60 + dt.GetMinutes()
end function

' Minutes between sunrise/sunset and civil twilight (sun 6 degrees below horizon)
function twilightOffset(latDeg as float, dateStr as string) as integer
    starts = [0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334]
    doy = starts[Int(Val(Mid(dateStr, 6, 2))) - 1] + Int(Val(Mid(dateStr, 9, 2)))
    rad = m.PI / 180
    dec = -23.44 * Cos(2 * m.PI / 365 * (doy + 10)) * rad
    lat = latDeg * rad
    h1 = hourAngle(lat, dec, -0.833 * rad)
    h2 = hourAngle(lat, dec, -6 * rad)
    return Cint((h2 - h1) / rad * 4)
end function

function hourAngle(lat as float, dec as float, alt as float) as float
    x = (Sin(alt) - Sin(lat) * Sin(dec)) / (Cos(lat) * Cos(dec))
    if x >= 1 then return 0
    if x <= -1 then return m.PI
    if x = 0 then return m.PI / 2
    a = Atn(Sqr(1 - x * x) / x)
    if x < 0 then a = a + m.PI
    return a
end function

' ---------- clock, pages, ticker ----------

sub tickClock()
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    h = dt.GetHours()
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    m.clock.text = Str(h12).Trim() + ":" + pad2(dt.GetMinutes()) + ":" + pad2(dt.GetSeconds()) + " " + ap
    months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    m.dateLabel.text = UCase(Left(dt.GetWeekday(), 3)) + " " + months[dt.GetMonth() - 1] + " " + Str(dt.GetDayOfMonth()).Trim()
    ' Flash the header badge while an alert is active
    if m.alertActive then m.alertBadge.visible = not m.alertBadge.visible
    ' Night dimming
    night = isNight()
    if (night or m.dimNow) and m.dimLevel > 0 then m.dimmer.opacity = m.dimLevel else m.dimmer.opacity = 0
    ' The header banner takes turns between the hurricane and holiday countdowns
    if dt.GetSeconds() mod 10 = 0 then updateBanner()
    ' 3:00 AM: "CONTINUE? 10... 9..." in the corner, then it goes away
    secs = dt.GetSeconds()
    cont = (h = 3 and dt.GetMinutes() = 0 and secs <= 10)
    m.continueBox.visible = cont
    if cont then m.continueNum.text = Str(10 - secs).Trim()
    ' Once a minute: holiday look and countdown (they change at midnight), and the hourly voice
    mins = dt.GetMinutes()
    if mins <> m.lastMinute
        m.lastMinute = mins
        applyTheme()
        hourlyVoice(h, mins)
        ' Night starts or ends: radar and satellite leave or rejoin the rotation
        if night <> m.lastNight
            m.lastNight = night
            if m.data <> invalid then reorder()
        end if
    end if
end sub

sub showPage(i as integer)
    key = m.order[i]
    for each k in m.groups
        m.groups[k].visible = (k = key)
    end for
    def = m.pageDefs[key]
    m.pageTitle.text = def.title
    m.pageIdx = i
    m.pageTimer.control = "stop"
    m.pageTimer.duration = def.secs * m.pageTime
    if not m.pinned then m.pageTimer.control = "start"
    m.radarTimer.control = "stop"
    m.satTimer.control = "stop"
    prepareFrames(i)
    if key = "radar"
        m.radarStep = 0
        showRadarFrame(0)
        m.radarTimer.control = "start"
    else if key = "satellite"
        m.satStep = 0
        showSatFrame(0)
        m.satTimer.control = "start"
    end if
end sub

' ---------- pinned page ----------
' Up keeps the page that's showing until Up is pressed again (an alert starting or ending unpins it)

sub setPinned(isOn as boolean)
    m.pinned = isOn
    m.pinLabel.visible = isOn
    m.pageTimer.control = "stop"
    if not isOn and m.data <> invalid then showPage(m.pageIdx)
end sub

sub togglePin()
    if m.data = invalid then return
    setPinned(not m.pinned)
    if m.pinned
        showToast("PAGE PINNED: " + m.pageDefs[m.order[m.pageIdx]].title + " (UP TO RESUME)")
    else
        showToast("PAGES ROTATING AGAIN")
    end if
end sub

' ---------- rain heads-up ----------
' Open-Meteo's 15-minute forecast: when it's dry now and rain is due within 45 minutes, the ticker
' leads with it, and once per shower a chime and a voice say so (not again until it's been dry an hour).

sub checkRainSoon(r as object)
    m.rainSoonMins = invalid
    mq = r.minutely
    if mq = invalid or r.current.time = invalid then return
    if mq.time = invalid or mq.precipitation = invalid then return
    base = isoSecs(r.current.time)
    wet = false
    p = r.current.precipitation
    if p <> invalid
        if p >= 0.01 then wet = true
    end if
    soonest = -1
    for i = 0 to mq.time.count() - 1
        secs = isoSecs(mq.time[i]) - base
        v = mq.precipitation[i]
        if v = invalid then v = 0
        if v >= 0.01
            if secs <= 0 then wet = true
            if soonest < 0 and secs > 0 and secs <= 2700 then soonest = secs
        end if
    end for
    nowSecs = CreateObject("roDateTime").AsSeconds()
    if wet
        m.lastWetAt = nowSecs
        return
    end if
    if soonest < 0 then return
    mins = Int(soonest / 300 + 0.5) * 5
    if mins < 5 then mins = 5
    m.rainSoonMins = mins
    if nowSecs - m.rainWarnedAt < 7200 or nowSecs - m.lastWetAt < 3600 then return
    m.rainWarnedAt = nowSecs
    showToast("HEADS UP: RAIN STARTING IN ABOUT " + Str(mins).Trim() + " MINUTES")
    ' A voice too, unless it's switched off or the screen is dimmed for the night
    if m.rainAlert and not isNight() then announce("Heads up. Rain is expected to start in about " + Str(mins).Trim() + " minutes.")
end sub

' "2026-12-11T07:45" -> seconds (read as UTC; only differences between two of these are used)
function isoSecs(s as dynamic) as integer
    if s = invalid then return 0
    if Len(s) = 16 then s = s + ":00"
    d = CreateObject("roDateTime")
    d.FromISO8601String(s)
    return d.AsSeconds()
end function

' ---------- reminders in the ticker ----------
' Plain advice worked out from the forecast: freeze and frost, umbrella, UV, heat, wind.
' After 8 PM the umbrella and wind ones look at tomorrow instead.

function reminders(r as object) as object
    d = r.daily
    out = []
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    hr = dt.GetHours()
    late = (hr >= 20)
    di = 0
    whenText = "TODAY"
    if late
        di = 1
        whenText = "TOMORROW"
    end if
    low = arrAt(d.temperature_2m_min, 1)
    if low <> invalid
        if low <= 32
            out.push("FREEZE TONIGHT (" + fmtNum(low) + m.DEG + "): COVER PLANTS, BRING PETS IN, PROTECT PIPES")
        else if low <= 36
            out.push("FROST POSSIBLE TONIGHT: COVER TENDER PLANTS")
        end if
    end if
    rainPct = arrAt(d.precipitation_probability_max, di)
    if rainPct <> invalid
        if rainPct >= 50 then out.push("UMBRELLA " + whenText + ": " + fmtNum(rainPct) + "% CHANCE OF RAIN")
    end if
    if not late
        uv = arrAt(d.uv_index_max, 0)
        if uv <> invalid and hr < 17
            if uv >= 8 then out.push("VERY HIGH UV TODAY: SUNSCREEN AND SHADE")
        end if
        feels = arrAt(d.apparent_temperature_max, 0)
        if feels <> invalid
            if feels >= 103 then out.push("HEAT INDEX UP TO " + fmtNum(feels) + m.DEG + ": STAY HYDRATED, CHECK ON PETS")
        end if
    end if
    gust = arrAt(d.wind_gusts_10m_max, di)
    if gust <> invalid
        if gust >= 35 then out.push("GUSTS TO " + fmtNum(gust) + " MPH " + whenText + ": SECURE OUTDOOR ITEMS")
    end if
    return out
end function

function arrAt(a as dynamic, i as integer) as dynamic
    if type(a) <> "roArray" then return invalid
    if i >= a.count() then return invalid
    return a[i]
end function

sub nextPage()
    showPage((m.pageIdx + 1) mod m.order.count())
end sub

sub setTicker(text as string)
    m.tickerShown = text
    m.ticker.text = text + "          "
    w = m.ticker.boundingRect().width
    m.tickerAnim.control = "stop"
    m.tickerInterp.keyValue = [[1920, 996], [-w, 996]]
    m.tickerAnim.duration = (1920 + w) / 200
    m.tickerAnim.control = "start"
    ' A timer the same length as one pass, so text that changes mid-pass swaps in when the
    ' ticker has scrolled off the left edge, instead of jumping
    m.tickerLoop.control = "stop"
    m.tickerLoop.duration = m.tickerAnim.duration
    m.tickerLoop.control = "start"
end sub

' The weather ticker plus what Retro Radio is playing, when it's on
function withRadio(t as string) as string
    if m.top.radioLine = "" then return t
    return t + " ... " + m.top.radioLine + " ..."
end function

' The Launcher says the station or song changed: the new text joins at the end of this pass.
' Not while a status message ("PLEASE STAND BY", "UPDATE FAILED") is scrolling.
sub onRadioLine()
    if m.tickerBase = invalid or m.tickerShown = invalid then return
    if Left(m.tickerShown, Len(m.tickerBase)) <> m.tickerBase then return
    m.tickerNext = withRadio(m.tickerBase)
end sub

sub onTickerLoop()
    if m.tickerNext = invalid then return
    t = m.tickerNext
    m.tickerNext = invalid
    if t <> m.tickerShown then setTicker(t)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    ' The engineer's menu and the boot screen take every button while they're up
    if m.engOpen then return engKey(key)
    if m.boot.visible
        endBoot()
        return true
    end if
    ' Down pressed 5 times within 3 seconds opens the engineer's menu. (Not the star button:
    ' four quick star presses are Roku's own shortcut for the Audio Guide screen reader.)
    ' The cheat code only has two Downs, so it never trips this.
    if key = "down"
        if downPress() then return true
    end if
    ' Up pins the page (it still counts toward the Konami Code)
    if key = "up"
        konamiStep(key)
        togglePin()
        return true
    end if
    if konamiStep(key) then return true
    if key = "play"
        toggleMusic()
        return true
    end if
    if m.data <> invalid
        if key = "right" or key = "left"
            n = m.order.count()
            if key = "right" then showPage((m.pageIdx + 1) mod n) else showPage((m.pageIdx + n - 1) mod n)
            return true
        end if
    end if
    if key = "OK"
        setTicker("REFRESHING FORECAST ... PLEASE STAND BY")
        fetchEverything()
        return true
    end if
    return false
end function

' ---------- page rotation ----------

' Pages for the rotation, without ones hidden in the engineer's menu; Arcade Mode adds High Scores
function baseOrder() as object
    list = []
    night = isNight()
    for each k in m.ALL_PAGES
        ' At night (screen dimmed) radar and satellite sit out, saving their downloads;
        ' storm mode uses its own rotation, which brings them back
        skip = m.hidden.DoesExist(k) or (night and (k = "radar" or k = "satellite"))
        if not skip then list.push(k)
    end for
    if m.arcade and not m.hidden.DoesExist("scores") then list.push("scores")
    if list.count() = 0 then list.push("current")
    return list
end function

' Rebuild the rotation after pages are hidden or shown
sub reorder()
    if m.stormMode
        m.order = m.stormOrder
    else if m.alertActive
        order = ["alert"]
        order.Append(baseOrder())
        m.order = order
    else
        m.order = baseOrder()
    end if
    if m.pageIdx >= m.order.count() then m.pageIdx = 0
end sub

' ---------- Konami Code and Arcade Mode ----------

' Feeds one button to the code; true if it belongs to the code (so Left/Right inside it don't flip pages).
' Up and Down have no other job here.
function konamiStep(key as string) as boolean
    now = CreateObject("roDateTime").AsSeconds()
    if now - m.codeAt > 4 then m.codePos = 0
    m.codeAt = now
    if key = m.KONAMI[m.codePos]
        m.codePos = m.codePos + 1
        if m.codePos = m.KONAMI.count()
            m.codePos = 0
            onCheat()
            return true
        end if
        return (key = "up" or key = "down" or m.codePos > 4)
    end if
    ' A wrong button starts over (an extra Up still counts as the start)
    if key = "up"
        if m.codePos <> 2 then m.codePos = 1
    else
        m.codePos = 0
    end if
    return (key = "up" or key = "down")
end function

sub onCheat()
    if not m.arcade
        setArcade(true)
        showToast("CHEAT ACTIVATED - 30 LIVES ADDED")
    else
        setArcade(false)
        showToast("CHEATER! LIVES ALREADY MAXED - ARCADE OFF")
    end if
end sub

sub setArcade(isOn as boolean)
    m.arcade = isOn
    if isOn then m.settings.Write("arcade", "on") else m.settings.Write("arcade", "off")
    m.settings.Flush()
    m.powerup.control = "play"
    ' The chiptune is only in the music cycle in Arcade Mode
    found = false
    for each k in musicModes()
        if k = m.musicMode then found = true
    end for
    if not found
        m.musicMode = "all"
        m.settings.Write("musicMode", "all")
        m.settings.Flush()
        if not m.top.quiet then applyMusicMode(false)
    else if m.musicMode = "all" and not m.top.quiet
        applyMusicMode(false)   ' add or drop the chiptune from the playlist
    end if
    applyTheme()
    ' Refetch so the High Scores page has data, and redraw with the new icons and ticker
    m.lastFetch.Delete("history")
    if m.data <> invalid then startFetch()
end sub

' Fake system boot when Retro Weather opens in Arcade Mode; any button skips it
sub runBoot()
    m.bootLines = ["RETRO WEATHER SYSTEMS " + Chr(169) + " 1986", "BIOS 1.1 - ARCADE MODE ENABLED", "", "MEMORY TEST... 640K OK", "CHECKING DOPPLER RADAR... OK", "LINKING TO GOES-EAST... OK", "LOADING HIGH SCORES... OK"]
    m.bootStep = 0
    m.bootText.text = ""
    m.bootStart.visible = false
    m.boot.visible = true
    m.bootTimer.control = "start"
end sub

sub onBootStep()
    if m.bootStep < m.bootLines.count()
        m.bootText.text = m.bootText.text + m.bootLines[m.bootStep] + m.NL
    else if m.bootStep = m.bootLines.count() + 1
        m.blinkTimer.control = "start"
    else if m.bootStep >= m.bootLines.count() + 6
        endBoot()
        return
    end if
    m.bootStep = m.bootStep + 1
end sub

sub onBlink()
    m.bootStart.visible = not m.bootStart.visible
end sub

sub endBoot()
    m.bootTimer.control = "stop"
    m.blinkTimer.control = "stop"
    m.boot.visible = false
end sub

' ---------- engineer's menu ----------

' Counts quick Down presses; true when the fifth one opened the menu
function downPress() as boolean
    now = m.pressClock.TotalMilliseconds()
    recent = []
    for each t in m.downPresses
        if now - t < 3000 then recent.push(t)
    end for
    recent.push(now)
    m.downPresses = recent
    if recent.count() < 5 then return false
    m.downPresses = []
    m.codePos = 0
    openEng()
    return true
end function

sub openEng()
    m.engOpen = true
    m.engCol = 0
    m.engRow = 0
    m.eng.visible = true
    renderEng()
end sub

sub closeEng()
    m.engOpen = false
    m.eng.visible = false
    if m.data <> invalid
        if m.pageIdx >= m.order.count() then m.pageIdx = 0
        showPage(m.pageIdx)
    end if
end sub

function engLeftItems() as object
    if m.voiceOn then v = "ON" else v = "OFF"
    if m.arcade then a = "ON" else a = "OFF"
    if m.preview.storm then s = "ON" else s = "OFF"
    th = UCase(m.preview.theme)
    if th = "" then th = "OFF"
    pt = Str(m.pageTime).Trim()
    if m.dimLevel > 0 then dimText = Str(Int(m.dimLevel * 100 + 0.5)).Trim() + "%" else dimText = "OFF"
    if m.dimNow then dimNowText = "ON" else dimNowText = "OFF"
    if m.rainAlert then rainText = "ON" else rainText = "OFF"
    return [
        {label: "HOURLY VOICE", value: v, act: "voice"},
        {label: "RAIN HEADS-UP", value: rainText, act: "rainalert"},
        {label: "PAGE TIME", value: pt + "X", act: "pagetime"},
        {label: "DIM NOW", value: dimNowText, act: "dimnow"},
        {label: "NIGHT DIMMING", value: dimText, act: "dimlevel"},
        {label: "DIM STARTS", value: hourName(m.dimStart), act: "dimstart"},
        {label: "DIM ENDS", value: hourName(m.dimEnd), act: "dimend"},
        {label: "ARCADE MODE", value: a, act: "arcade"},
        {label: "PREVIEW STORM MODE", value: s, act: "storm"},
        {label: "PREVIEW HOLIDAY", value: th, act: "theme"},
        {label: "PREVIEW WEATHER FX", value: m.preview.fx, act: "fx"},
        {label: "TEST HOURLY VOICE", value: "", act: "voicetest"},
        {label: "TEST ALERT CHIME", value: "", act: "alerttest"},
        {label: "REFRESH DATA NOW", value: "", act: "refresh"},
        {label: "CLOSE MENU", value: "", act: "close"}
    ]
end function

function engRightItems() as object
    list = []
    pages = []
    pages.Append(m.ALL_PAGES)
    pages.push("scores")
    for each k in pages
        if m.hidden.DoesExist(k) then v = "HIDDEN" else v = "SHOWN"
        list.push({label: m.pageDefs[k].title, value: v, act: "page:" + k})
    end for
    return list
end function

' New dimming settings take effect right away (the dimmer, and night's radar/satellite break)
sub dimChanged()
    m.settings.Flush()
    m.lastNight = isNight()
    tickClock()
    if m.data <> invalid then reorder()
end sub

function cycleIndex(list as object, value as dynamic) as integer
    for i = 0 to list.count() - 1
        if list[i] = value then return (i + 1) mod list.count()
    end for
    return 0
end function

sub engAct(act as string)
    if act = "rainalert"
        m.rainAlert = not m.rainAlert
        if m.rainAlert then m.settings.Write("rainAlert", "on") else m.settings.Write("rainAlert", "off")
        m.settings.Flush()
    else if act = "voice"
        m.voiceOn = not m.voiceOn
        if m.voiceOn then m.settings.Write("voice", "on") else m.settings.Write("voice", "off")
        m.settings.Flush()
    else if act = "pagetime"
        m.pageTime = m.PAGE_TIMES[cycleIndex(m.PAGE_TIMES, m.pageTime)]
        m.settings.Write("pageTime", Str(m.pageTime).Trim())
        m.settings.Flush()
    else if act = "dimnow"
        m.dimNow = not m.dimNow
        ' Switching it on with the level at OFF would do nothing, so start at 55%
        if m.dimNow and m.dimLevel = 0
            m.dimLevel = 0.55
            m.settings.Write("dimLevel", "0.55")
        end if
        if m.dimNow then m.settings.Write("dimNow", "on") else m.settings.Write("dimNow", "off")
        dimChanged()
    else if act = "dimlevel"
        m.dimLevel = m.DIM_LEVELS[cycleIndex(m.DIM_LEVELS, m.dimLevel)]
        m.settings.Write("dimLevel", Str(m.dimLevel).Trim())
        dimChanged()
    else if act = "dimstart"
        m.dimStart = m.DIM_STARTS[cycleIndex(m.DIM_STARTS, m.dimStart)]
        m.settings.Write("dimStart", m.dimStart)
        dimChanged()
    else if act = "dimend"
        m.dimEnd = m.DIM_ENDS[cycleIndex(m.DIM_ENDS, m.dimEnd)]
        m.settings.Write("dimEnd", m.dimEnd)
        dimChanged()
    else if act = "arcade"
        setArcade(not m.arcade)
    else if act = "storm"
        m.preview.storm = not m.preview.storm
        if m.data <> invalid then renderAll(m.data)
    else if act = "theme"
        m.preview.theme = m.THEME_KEYS[cycleIndex(m.THEME_KEYS, m.preview.theme)]
        applyTheme()
    else if act = "fx"
        m.preview.fx = m.FX_CHOICES[cycleIndex(m.FX_CHOICES, m.preview.fx)]
        if m.data <> invalid then setEffects(m.data.current)
    else if act = "voicetest"
        dt = CreateObject("roDateTime")
        dt.ToLocalTime()
        if m.data <> invalid then speakTime(dt.GetHours())
    else if act = "alerttest"
        announce("This is a test of the Retro Weather alert system. This is only a test.")
    else if act = "refresh"
        fetchEverything()
    else if act = "close"
        closeEng()
    else if Left(act, 5) = "page:"
        k = Mid(act, 6)
        if m.hidden.DoesExist(k) then m.hidden.Delete(k) else m.hidden[k] = true
        m.settings.Write("hiddenPages", m.hidden.Keys().Join("|"))
        m.settings.Flush()
        reorder()
    end if
end sub

function engKey(key as string) as boolean
    if key = "back" or key = "options"
        closeEng()
        return true
    end if
    cols = [engLeftItems(), engRightItems()]
    n = cols[m.engCol].count()
    if key = "up"
        m.engRow = (m.engRow + n - 1) mod n
    else if key = "down"
        m.engRow = (m.engRow + 1) mod n
    else if key = "left" or key = "right"
        m.engCol = 1 - m.engCol
        if m.engRow > cols[m.engCol].count() - 1 then m.engRow = cols[m.engCol].count() - 1
    else if key = "OK"
        engAct(cols[m.engCol][m.engRow].act)
    end if
    if m.engOpen then renderEng()
    return true
end function

sub renderEng()
    body = m.engBody
    body.removeChildrenIndex(body.getChildCount(), 0)
    t = addLabel(body, 0, 14, 44, m.YELLOW, 1680, "center")
    t.text = "ENGINEERING MENU - AUTHORIZED PERSONNEL ONLY"
    ' Data sources: OK or failed, and when each last answered
    names = [["weather", "WEATHER"], ["alerts", "NWS ALERTS"], ["metar", "METAR"], ["kp", "KP INDEX"], ["aqi", "AIR QUALITY"], ["marine", "MARINE"], ["surf", "SURF ZONE"], ["tropical", "TROPICAL"], ["regional", "REGIONAL"], ["tides", "TIDES"], ["tfrs", "FAA TFRS"], ["history", "HIGH SCORES"]]
    for i = 0 to names.count() - 1
        x = 40 + (i mod 4) * 405
        y = 76 + (i \ 4) * 34
        n = addLabel(body, x, y, 24, m.CYAN, 200)
        n.text = names[i][1]
        s = m.srcStatus[names[i][0]]
        v = addLabel(body, x + 200, y, 24, m.WHITE, 200)
        if s = invalid
            v.text = "OFF"
        else
            if s.ok then v.text = "OK " else v.text = "FAIL "
            if s.ok then v.color = "0x5BE37DFF" else v.color = m.RED
            if s.at > 0
                d = localDate(s.at)
                v.text = v.text + to12(d.GetHours(), d.GetMinutes())
            end if
        end if
    end for
    up = (CreateObject("roDateTime").AsSeconds() - m.startSecs) \ 60
    nextText = "--"
    if m.nextRefreshSecs > 0
        d = localDate(m.nextRefreshSecs)
        nextText = to12(d.GetHours(), d.GetMinutes())
    end if
    ver = CreateObject("roAppInfo").GetVersion()
    info = addLabel(body, 40, 186, 26, m.WHITE, 1600)
    info.text = "VERSION " + ver + "    UPTIME " + Str(up \ 60).Trim() + "H " + Str(up mod 60).Trim() + "M    NEXT REFRESH " + nextText + "    BACK = CLOSE"
    cols = [engLeftItems(), engRightItems()]
    ' Rows shrink a little when a column is long, so all of them fit inside the panel
    rowH = 33
    longest = cols[0].count()
    if cols[1].count() > longest then longest = cols[1].count()
    if longest > 14 then rowH = Int(464 / longest)
    heads = ["SETTINGS AND TESTS", "PAGES IN THE ROTATION"]
    for c = 0 to 1
        h = addLabel(body, 40 + c * 820, 228, 28, m.YELLOW, 780)
        h.text = heads[c]
        items = cols[c]
        for r = 0 to items.count() - 1
            x = 40 + c * 820
            y = 266 + r * rowH
            sel = (c = m.engCol and r = m.engRow)
            if sel
                addBox(body, x - 10, y - 1, 790, rowH, m.YELLOW)
                textColor = "0x101030FF"
                valColor = "0x101030FF"
            else
                textColor = m.WHITE
                valColor = m.CYAN
            end if
            nm = addLabel(body, x, y, 26, textColor, 560)
            nm.text = items[r].label
            vl = addLabel(body, x + 560, y, 26, valColor, 210, "right")
            vl.text = items[r].value
        end for
    end for
end sub

' ---------- high scores ----------

' Arcade-style high-score tables for the year's weather records
function buildScores() as object
    g = m.pages.createChild("Group")
    g.visible = false
    m.scoreHead = addLabel(g, 0, -4, 44, m.YELLOW, 1680, "center")
    boxes = [["hot", "HOTTEST", m.RED], ["cold", "COLDEST", m.CYAN], ["wet", "WETTEST", "0x5BE37DFF"], ["wind", "WINDIEST", m.WHITE]]
    m.scoreRows = {}
    for b = 0 to 3
        x = 60 + (b mod 2) * 820
        y = 70 + (b \ 2) * 285
        addBox(g, x, y, 740, 265, "0x00000073")
        hdr = addLabel(g, x, y + 8, 38, boxes[b][2], 740, "center")
        hdr.text = boxes[b][1]
        rows = []
        for i = 0 to 4
            if i = 0 then c1 = m.YELLOW else c1 = m.WHITE
            if i = 0 then c2 = m.YELLOW else c2 = m.CYAN
            rows.push({
                rank: addLabel(g, x + 60, y + 56 + i * 41, 34, c1, 120),
                who: addLabel(g, x + 210, y + 56 + i * 41, 34, c1, 200),
                score: addLabel(g, x + 420, y + 56 + i * 41, 34, c2, 260, "right")
            })
        end for
        m.scoreRows[boxes[b][0]] = rows
    end for
    return g
end function

sub renderScores(r as object)
    s = r.history
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    yr = dt.GetYear()
    if s <> invalid then yr = s.year
    m.scoreHead.text = "WEATHER CHAMPIONS OF " + Str(yr).Trim()
    months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    ranks = ["1ST", "2ND", "3RD", "4TH", "5TH"]
    for each key in ["hot", "cold", "wet", "wind"]
        list = []
        if s <> invalid then list = s[key]
        rows = m.scoreRows[key]
        for i = 0 to 4
            row = rows[i]
            row.rank.text = ranks[i]
            if i < list.count()
                e = list[i]
                ' The month is the "player's initials"
                ' Month and day, e.g. "AUG 18"
                row.who.text = months[Int(Val(Mid(e.t, 6, 2))) - 1] + " " + Str(Int(Val(Mid(e.t, 9, 2)))).Trim()
                if key = "wet"
                    n = Int(e.v * 100 + 0.5)
                    row.score.text = Str(n \ 100).Trim() + "." + pad2(n mod 100) + " IN"
                else if key = "wind"
                    row.score.text = fmtNum(e.v) + " MPH"
                else
                    row.score.text = fmtNum(e.v) + m.DEG
                end if
            else
                row.who.text = "---"
                if s = invalid then row.score.text = "NO DATA" else row.score.text = "---"
            end if
        end for
    end for
end sub
