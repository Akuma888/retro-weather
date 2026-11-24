' Retro Radio. Remote: Up/Down picks a station, OK plays it, Left/Right switches lists
' (SomaFM, Presets, Genres), Play/Pause stops or restarts, Rewind/Fast-Forward steps through presets,
' OK on the station already playing opens its options (add or remove a preset, office hours), Back goes
' home (or back to the genres). The * button can't be used: this TV keeps it for its own settings menu.

sub init()
    f = officeFrame(m.top, "RETRO RADIO", "0x7A1E6BFF")
    m.clock = f.clock
    f.footer.text = "OK PLAYS  -  OK AGAIN: ADD TO PRESETS  -  LEFT/RIGHT: LISTS  -  REW/FF: PRESETS  -  BACK: HOME"
    m.scene = m.top.getScene()
    m.VISIBLE = 9
    m.GENRES = ["JAZZ", "LOUNGE", "CLASSICAL", "AMBIENT", "CHILLOUT", "BLUES", "ROCK", "80S", "OLDIES", "COUNTRY", "SOUL", "NEWS"]

    m.tabs = ["SOMAFM", "PRESETS", "GENRES"]
    m.tab = 0
    m.soma = invalid      ' SomaFM's stations once loaded
    m.genre = ""          ' the genre whose stations are listed ("" = the list of genres)
    m.genreStations = []
    m.sel = 0
    m.first = 0

    ' Left: the list
    oBox(m.top, 140, 220, 790, 700, "0x16207AFF")
    m.tabLbls = []
    for i = 0 to 2
        l = oLabel(m.top, 160 + i * 250, 232, 34, "0x8FB6FFFF", 240, "center")
        l.text = m.tabs[i]
        m.tabLbls.push(l)
    end for
    m.tabBar = oBox(m.top, 160, 276, 240, 6, "0xFFC83CFF")
    m.listTitle = oLabel(m.top, 160, 290, 24, "0x7FE3FFFF", 750)
    m.selBar = oBox(m.top, 150, 0, 770, 64, "0x3A2A9AFF")
    m.rows = []
    for i = 0 to m.VISIBLE - 1
        y = 324 + i * 66
        nm = oLabel(m.top, 170, y + 2, 30, "0xFFFFFFFF", 730)
        nt = oLabel(m.top, 170, y + 36, 20, "0x7FE3FFFF", 730)
        m.rows.push({y: y, name: nm, note: nt})
    end for

    ' Right: Now Playing
    oBox(m.top, 950, 220, 820, 700, "0x16207AFF")
    np = oLabel(m.top, 950, 232, 34, "0xFFE14AFF", 820, "center")
    np.text = "NOW PLAYING"
    oBox(m.top, 1236, 282, 248, 248, "0x000000FF")
    m.logo = m.top.createChild("Poster")
    m.logo.translation = [1240, 286]
    m.logo.width = 240
    m.logo.height = 240
    m.logo.loadDisplayMode = "scaleToFit"
    m.logo.uri = "pkg:/images/icon_radio.png"
    m.nowName = oLabel(m.top, 970, 548, 40, "0xFFFFFFFF", 780, "center")
    m.nowSong = oLabel(m.top, 970, 604, 30, "0xFFE14AFF", 780, "center")
    m.nowSong.wrap = true
    m.nowSong.height = 80
    m.nowSong.maxLines = 2
    m.nowState = oLabel(m.top, 970, 690, 30, "0x7FE3FFFF", 780, "center")
    m.vu = []
    for i = 0 to 15
        m.vu.push(oBox(m.top, 1046 + i * 40, 780, 28, 8, "0x5BE37DFF"))
    end for
    m.hoursLbl = oLabel(m.top, 970, 870, 24, "0xFFC83CFF", 780, "center")
    showHours()

    for each id in ["clockTimer", "songTimer", "vuTimer"]
        t = m.top.findNode(id)
        m[id] = t
        t.control = "start"
    end for
    m.clockTimer.observeField("fire", "onClock")
    m.songTimer.observeField("fire", "fetchSong")
    m.vuTimer.observeField("fire", "onVu")

    m.scene.observeFieldScoped("radioNow", "showNow")
    m.presets = loadPresets()
    showList()
    showNow()
    load("somafm", "")
    m.top.setFocus(true)
end sub

sub onClock()
    officeTick(m.clock)
end sub

' ---------- data ----------

sub load(mode as string, arg as string)
    m.task = CreateObject("roSGNode", "RadioTask")
    m.task.mode = mode
    m.task.arg = arg
    m.task.observeField("result", "onLoaded")
    m.task.control = "RUN"
    if mode = "search" then m.listTitle.text = "LOOKING FOR " + arg + " STATIONS..."
end sub

sub onLoaded()
    r = m.task.result
    if r = invalid then return
    if m.task.mode = "somafm"
        if r.stations <> invalid
            m.soma = r.stations
            ' Start on the station playing now, or the last one played, or the config's first station
            want = lastStation().id
            for i = 0 to m.soma.count() - 1
                if m.soma[i].id = want then m.sel = i
            end for
        else
            m.listTitle.text = r.error
        end if
    else if m.task.mode = "search"
        if r.stations <> invalid then m.genreStations = r.stations else m.genreStations = []
        m.sel = 0
        if r.error <> invalid then m.listTitle.text = r.error
    end if
    showList()
end sub

' What's playing now on the SomaFM station that's on (free-directory stations don't say)
sub fetchSong()
    st = currentStation()
    if st = invalid or not m.scene.radioOn or Left(st.id, 3) = "rb:" then return
    m.songTask = CreateObject("roSGNode", "RadioTask")
    m.songTask.mode = "song"
    m.songTask.arg = st.id
    m.songTask.observeField("result", "onSong")
    m.songTask.control = "RUN"
end sub

sub onSong()
    r = m.songTask.result
    if r = invalid or r.artist = invalid then return
    st = currentStation()
    if st = invalid or st.id <> r.id then return
    if r.artist <> "" then m.nowSong.text = r.artist + " - " + r.title else m.nowSong.text = ""
end sub

' ---------- the list ----------

' The stations (or genres) in the list shown now
function current() as object
    if m.tab = 0
        if m.soma = invalid then return []
        return m.soma
    else if m.tab = 1
        return m.presets
    else if m.genre = ""
        out = []
        for each g in m.GENRES
            out.push({id: "genre", name: g, note: "STATIONS FROM THE FREE RADIO BROWSER DIRECTORY"})
        end for
        return out
    end if
    return m.genreStations
end function

sub showList()
    for i = 0 to 2
        if i = m.tab then m.tabLbls[i].color = "0xFFE14AFF" else m.tabLbls[i].color = "0x8FB6FFFF"
    end for
    m.tabBar.translation = [160 + m.tab * 250, 276]
    items = current()
    if m.tab = 0
        if m.soma = invalid then m.listTitle.text = "LOADING SOMAFM'S STATIONS..." else m.listTitle.text = Str(items.count()).Trim() + " STATIONS, MOST LISTENERS FIRST"
    else if m.tab = 1
        m.listTitle.text = Str(items.count()).Trim() + " OF 6 PRESETS  -  OK ON A PLAYING STATION TO ADD OR REMOVE"
    else if m.genre = ""
        m.listTitle.text = "PICK A GENRE"
    else if items.count() > 0
        m.listTitle.text = m.genre + ": " + Str(items.count()).Trim() + " STATIONS  -  BACK FOR GENRES"
    end if
    if m.sel > items.count() - 1 then m.sel = items.count() - 1
    if m.sel < 0 then m.sel = 0
    if m.sel < m.first then m.first = m.sel
    if m.sel >= m.first + m.VISIBLE then m.first = m.sel - m.VISIBLE + 1
    playing = currentStation()
    for i = 0 to m.VISIBLE - 1
        r = m.rows[i]
        k = m.first + i
        if k < items.count()
            it = items[k]
            star = ""
            if isPreset(it.id) and m.tab <> 1 then star = "* "
            onNow = ""
            if playing <> invalid and m.scene.radioOn and playing.id = it.id then onNow = "  (ON NOW)"
            r.name.text = star + it.name + onNow
            note = it.note
            if note = invalid then note = ""
            if it.listeners <> invalid and it.listeners > 0 then note = it.genre + "  -  " + Str(it.listeners).Trim() + " LISTENING"
            r.note.text = note
        else
            r.name.text = ""
            r.note.text = ""
        end if
    end for
    m.selBar.visible = items.count() > 0
    m.selBar.translation = [150, m.rows[m.sel - m.first].y]
    if m.tab = 1 and items.count() = 0
        m.rows[0].name.text = "NO PRESETS YET"
        m.rows[0].note.text = "PLAY A STATION, THEN PRESS OK ON IT AGAIN TO ADD IT"
    end if
end sub

sub choose()
    items = current()
    if items.count() = 0 then return
    it = items[m.sel]
    if it.id = "genre"
        m.genre = it.name
        m.genreStations = []
        m.sel = 0
        m.first = 0
        showList()
        load("search", LCase(it.name))
        return
    end if
    ' OK on the station already playing opens its options instead
    st = currentStation()
    if st <> invalid and m.scene.radioOn and st.id = it.id
        openSettings(settingsRows())
        return
    end if
    tune(it)
end sub

' ---------- playing ----------

sub tune(st as object)
    m.nowName.text = st.name
    m.nowSong.text = ""
    m.nowState.text = "TUNING IN..."
    setLogo(st)
    m.pending = st
    if st.pls <> invalid and st.pls <> ""
        m.plsTask = CreateObject("roSGNode", "RadioTask")
        m.plsTask.mode = "pls"
        m.plsTask.arg = st.pls
        m.plsTask.observeField("result", "onPls")
        m.plsTask.control = "RUN"
    else
        play(st, st.url)
    end if
end sub

sub onPls()
    url = m.plsTask.result.url
    if url = invalid or url = ""
        m.nowState.text = "COULDN'T REACH THE STATION"
        return
    end if
    play(m.pending, url)
end sub

sub play(st as object, url as string)
    m.scene.callFunc("radioPlay", {name: st.name, url: url, format: st.format, station: st})
    settingSet("radio_last", FormatJson(st))
    fetchSong()
    showList()
end sub

sub togglePlay()
    if m.scene.radioOn
        m.scene.callFunc("radioStop", {})
    else
        st = currentStation()
        if st = invalid then st = lastStation()
        ' A first run only knows the station's id: find it in SomaFM's list
        if st.name = invalid and m.soma <> invalid
            for each s in m.soma
                if s.id = st.id then st = s
            end for
        end if
        if st.name <> invalid then tune(st)
    end if
end sub

' The station the Launcher's player has (playing or stopped), if any
function currentStation() as dynamic
    n = m.scene.radioNow
    if n = invalid or n.station = invalid then return invalid
    return n.station
end function

' The last station played, or the config's first station (Groove Salad unless changed)
function lastStation() as object
    s = settingGet("radio_last", "")
    if s <> ""
        j = ParseJson(s)
        if j <> invalid then return j
    end if
    want = "groovesalad"
    cfg = officeConfig()
    if cfg.radio <> invalid and cfg.radio.firstStation <> invalid then want = cfg.radio.firstStation
    return {id: want}
end function

sub setLogo(st as object)
    if st.image <> invalid and st.image <> "" then m.logo.uri = st.image else m.logo.uri = "pkg:/images/icon_radio.png"
end sub

sub showNow()
    n = m.scene.radioNow
    if n = invalid then return
    st = n.station
    if st <> invalid
        m.nowName.text = st.name
        setLogo(st)
    else
        m.nowName.text = "NOTHING PLAYING"
    end if
    if m.scene.radioOn and n.state = "playing"
        m.nowState.text = "ON THE AIR"
    else if m.scene.radioOn
        m.nowState.text = "TUNING IN..."
    else if n.note <> invalid and n.note <> ""
        m.nowState.text = n.note
    else
        m.nowState.text = "STOPPED  -  PRESS OK OR PLAY"
    end if
    if not m.scene.radioOn then m.nowSong.text = ""
    showList()
end sub

' The VU meter dances while the radio plays
sub onVu()
    live = m.scene.radioOn and m.scene.radioNow.state = "playing"
    for i = 0 to m.vu.count() - 1
        h = 8
        if live then h = 8 + Rnd(70)
        b = m.vu[i]
        b.height = h
        b.translation = [b.translation[0], 860 - h]
        b.color = "0x5BE37DFF"
        if h > 40 then b.color = "0xFFE14AFF"
        if h > 60 then b.color = "0xFF5A4AFF"
    end for
end sub

sub showHours()
    stopAt = settingGet("radio_stop", "5:00 PM")
    if stopAt = "OFF" then m.hoursLbl.text = "OFFICE HOURS: OFF" else m.hoursLbl.text = "THE RADIO STOPS AT " + stopAt + " (OFFICE HOURS)"
end sub

' ---------- presets (up to 6, saved on the TV) ----------

function loadPresets() as object
    j = ParseJson(settingGet("radio_presets", "[]"))
    if j = invalid then j = []
    return j
end function

function isPreset(id as string) as boolean
    for each p in m.presets
        if p.id = id then return true
    end for
    return false
end function

function highlighted() as dynamic
    items = current()
    if items.count() = 0 then return invalid
    it = items[m.sel]
    if it.id = "genre" then return invalid
    return it
end function

sub togglePreset()
    it = highlighted()
    if it = invalid then return
    keep = []
    removed = false
    for each p in m.presets
        if p.id = it.id then removed = true else keep.push(p)
    end for
    if not removed
        if keep.count() >= 6
            m.listTitle.text = "PRESETS ARE FULL (6). REMOVE ONE FIRST."
            return
        end if
        keep.push(it)
    end if
    m.presets = keep
    settingSet("radio_presets", FormatJson(keep))
    showList()
end sub

' Rewind / Fast-Forward: the previous / next preset
sub stepPreset(dir as integer)
    if m.presets.count() = 0 then return
    st = currentStation()
    idx = -1
    for i = 0 to m.presets.count() - 1
        if st <> invalid and m.presets[i].id = st.id then idx = i
    end for
    idx = (idx + dir + m.presets.count()) mod m.presets.count()
    tune(m.presets[idx])
end sub

' ---------- options (OK on the playing station) ----------

function settingsRows() as object
    rows = []
    it = highlighted()
    if it <> invalid
        if isPreset(it.id) then rows.push({label: "REMOVE " + it.name + " FROM PRESETS", key: "preset", action: true}) else rows.push({label: "ADD " + it.name + " TO PRESETS", key: "preset", action: true})
    end if
    rows.push({label: "OFFICE HOURS: STOP THE RADIO AT", key: "radio_stop", choices: ["OFF", "2:00 PM", "2:30 PM", "3:00 PM", "3:30 PM", "4:00 PM", "4:30 PM", "5:00 PM", "5:30 PM", "6:00 PM", "7:00 PM"], value: settingGet("radio_stop", "5:00 PM")})
    return rows
end function

sub onSettingSaved(key as string, value as string)
    if key = "radio_stop" then showHours()
end sub

sub onSettingAction(key as string)
    if key = "preset"
        togglePreset()
        onSettingsClosed()
    end if
end sub

' ---------- remote ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    n = current().count()
    if key = "up"
        if m.sel > 0 then m.sel = m.sel - 1
        showList()
    else if key = "down"
        if radioDownFive()
            openSettings(settingsRows())
            return true
        end if
        if m.sel < n - 1 then m.sel = m.sel + 1
        showList()
    else if key = "left" or key = "right"
        if key = "right" then m.tab = (m.tab + 1) mod 3 else m.tab = (m.tab + 2) mod 3
        m.sel = 0
        m.first = 0
        showList()
    else if key = "OK"
        choose()
    else if key = "play"
        togglePlay()
    else if key = "rewind"
        stepPreset(-1)
    else if key = "fastforward"
        stepPreset(1)
    else if key = "options"
        openSettings(settingsRows())
    else if key = "back" and m.tab = 2 and m.genre <> ""
        m.genre = ""
        m.sel = 0
        m.first = 0
        showList()
    else
        return false
    end if
    return true
end function

' Down tapped 5 times within 3 seconds opens the settings, like the other office apps. Down also
' scrolls, so the cursor goes back to where the taps started. Holding Down to scroll sends repeats
' faster than anyone taps (under 0.2 s apart), and those start the count over, so a long scroll
' never opens the menu.
function radioDownFive() as boolean
    now = UpTime(0)
    if m.downTaps = invalid then m.downTaps = []
    last = m.downTaps.count() - 1
    if last >= 0
        gap = now - m.downTaps[last].t
        if gap < 0.2 or now - m.downTaps[0].t > 3 then m.downTaps = []
    end if
    m.downTaps.push({t: now, sel: m.sel, first: m.first})
    if m.downTaps.count() < 5 then return false
    start = m.downTaps[0]
    m.downTaps = []
    m.sel = start.sel
    m.first = start.first
    showList()
    return true
end function

function shutdown() as dynamic
    m.clockTimer.control = "stop"
    m.songTimer.control = "stop"
    m.vuTimer.control = "stop"
    m.scene.unobserveFieldScoped("radioNow")
    return true
end function
