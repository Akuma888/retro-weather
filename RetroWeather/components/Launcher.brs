sub init()
    m.COLS = 4
    m.TILE_W = 360
    m.TILE_H = 270
    m.STEP_X = 408
    m.STEP_Y = 330
    ' Unselected tiles stay fairly solid so the background photo doesn't show through
    m.DIMMED = 0.7

    m.home = m.top.findNode("home")
    m.grid = m.top.findNode("grid")
    m.timeLbl = m.top.findNode("time")
    m.dateLbl = m.top.findNode("date")
    m.tempLbl = m.top.findNode("temp")
    m.condLbl = m.top.findNode("cond")
    m.alertLbl = m.top.findNode("alert")
    m.appName = m.top.findNode("appName")
    m.radioLbl = m.top.findNode("radioLbl")
    m.radio = m.top.findNode("radio")
    m.officeTimer = m.top.findNode("officeTimer")
    m.songTimer = m.top.findNode("songTimer")
    m.clockTimer = m.top.findNode("clockTimer")
    m.weatherTimer = m.top.findNode("weatherTimer")
    m.focusAnim = m.top.findNode("focusAnim")
    m.growInterp = m.top.findNode("growInterp")
    m.shrinkInterp = m.top.findNode("shrinkInterp")

    ' Apps on the launcher, in order. To add one: put its Roku channel ID and
    ' name here and its icon at images/app_<id>.png (290x218).
    apps = [
        {id: "13535", name: "Plex"},
        {id: "186362", name: "Movies Anywhere"},
        {id: "837", name: "YouTube"},
        {id: "592369", name: "Jellyfin"},
        {id: "773622", name: "Backdrops"}
    ]
    m.items = [{kind: "weather", id: "", name: "Retro Weather", icon: "pkg:/images/icon_fhd.png"}]
    ' The office apps: built-in screens like Retro Weather (see OFFICE-APPS-PLAN.md)
    m.items.push({kind: "office", comp: "OpsBoard", name: "IT Ops Board", icon: "pkg:/images/icon_ops.png"})
    m.items.push({kind: "office", comp: "RadioApp", name: "Retro Radio", icon: "pkg:/images/icon_radio.png"})
    m.items.push({kind: "office", comp: "PhotoFrame", name: "Photo Frame", icon: "pkg:/images/icon_frame.png"})
    for each a in apps
        m.items.push({kind: "app", id: a.id, name: a.name, icon: "pkg:/images/app_" + a.id + ".png"})
    end for
    m.tiles = []
    m.focus = 0
    m.weather = invalid
    m.view = invalid   ' the office app on screen
    m.test = invalid   ' the Office Test (opened from the IT Ops Board's settings)
    m.lastMinute = -1

    m.clockTimer.observeField("fire", "tickClock")
    m.weatherTimer.observeField("fire", "fetchWeather")
    m.radio.observeField("state", "onRadioState")
    m.officeTimer.observeField("fire", "onOfficeTimer")
    m.officeTimer.control = "start"
    m.songTimer.observeField("fire", "fetchRadioSong")
    m.radioSong = ""
    m.top.radioNow = {name: "", state: "stopped", note: ""}
    startHomeTimers()

    buildGrid()
    fetchWeather()
    m.top.setFocus(true)
end sub

sub startHomeTimers()
    m.lastMinute = -1
    tickClock()
    m.clockTimer.control = "start"
    m.weatherTimer.control = "start"
end sub

' ---------- clock and weather header ----------

sub tickClock()
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    if dt.GetMinutes() = m.lastMinute then return
    m.lastMinute = dt.GetMinutes()
    h = dt.GetHours()
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    m.timeLbl.text = Str(h12).Trim() + ":" + Right("0" + Str(dt.GetMinutes()).Trim(), 2) + " " + ap
    months = ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"]
    m.dateLbl.text = dt.GetWeekday() + ", " + months[dt.GetMonth() - 1] + " " + Str(dt.GetDayOfMonth()).Trim()
end sub

sub fetchWeather()
    if m.wTask <> invalid
        if m.wTask.state = "run" then return
    end if
    m.wTask = CreateObject("roSGNode", "WeatherTask")
    m.wTask.mode = "lite"
    m.wTask.observeField("result", "onWeather")
    m.wTask.control = "RUN"
end sub

sub onWeather()
    r = m.wTask.result
    if r = invalid then return
    c = r.current
    if c.temperature_2m <> invalid then m.tempLbl.text = Str(Cint(c.temperature_2m)).Trim() + Chr(176)
    m.condLbl.text = condition(c.weather_code) + "  " + Chr(183) + "  " + r.loc.city
    m.alertLbl.text = ""
    if r.alerts <> invalid
        if r.alerts.count() > 0 then m.alertLbl.text = UCase(r.alerts[0].event)
    end if
end sub

function condition(code as dynamic) as string
    if code = invalid then return ""
    if code = 0 then return "Clear"
    if code = 1 then return "Mostly clear"
    if code = 2 then return "Partly cloudy"
    if code = 3 then return "Cloudy"
    if code = 45 or code = 48 then return "Fog"
    if code >= 51 and code <= 57 then return "Drizzle"
    if code >= 61 and code <= 67 then return "Rain"
    if code >= 71 and code <= 77 then return "Snow"
    if code >= 80 and code <= 82 then return "Showers"
    if code = 85 or code = 86 then return "Snow showers"
    if code >= 95 then return "Thunderstorms"
    return ""
end function

' ---------- apps ----------

sub buildGrid()
    m.grid.removeChildrenIndex(m.grid.getChildCount(), 0)
    m.tiles = []
    for i = 0 to m.items.count() - 1
        tile = m.grid.createChild("Group")
        tile.id = "tile" + Str(i).Trim()
        tile.translation = [(i mod m.COLS) * m.STEP_X, (i \ m.COLS) * m.STEP_Y]
        tile.scaleRotateCenter = [m.TILE_W / 2, m.TILE_H / 2]
        tile.opacity = m.DIMMED

        ring = tile.createChild("Rectangle")
        ring.translation = [-5, -5]
        ring.width = m.TILE_W + 10
        ring.height = m.TILE_H + 10
        ring.color = "0xF2F4F8FF"
        ring.visible = false

        plate = tile.createChild("Rectangle")
        plate.width = m.TILE_W
        plate.height = m.TILE_H
        plate.color = "0x1A2131FF"

        icon = tile.createChild("Poster")
        icon.width = m.TILE_W
        icon.height = m.TILE_H
        icon.loadDisplayMode = "scaleToFit"
        icon.uri = m.items[i].icon

        m.tiles.push({group: tile, ring: ring})
    end for
    if m.focus > m.tiles.count() - 1 then m.focus = m.tiles.count() - 1
    focusTile(m.focus, m.focus)
end sub

sub focusTile(idx as integer, old as integer)
    for i = 0 to m.tiles.count() - 1
        t = m.tiles[i]
        t.group.opacity = m.DIMMED
        t.ring.visible = false
        if i <> idx and i <> old then t.group.scale = [1.0, 1.0]
    end for
    t = m.tiles[idx]
    t.group.opacity = 1.0
    t.ring.visible = true

    m.focusAnim.control = "stop"
    m.growInterp.fieldToInterp = t.group.id + ".scale"
    if old <> idx
        m.shrinkInterp.fieldToInterp = m.tiles[old].group.id + ".scale"
    else
        m.shrinkInterp.fieldToInterp = ""
    end if
    m.focusAnim.control = "start"

    ' Keep the focused row on screen when there are more than two rows
    row = idx \ m.COLS
    shift = 0
    if row > 1 then shift = (row - 1) * m.STEP_Y
    m.grid.translation = [168, 330 - shift]

    m.appName.text = m.items[idx].name
    m.focus = idx
end sub

sub activate()
    item = m.items[m.focus]
    if item.kind = "weather"
        openWeather()
    else if item.kind = "office"
        openView(item.comp)
    else
        m.appName.text = "Opening " + item.name + "..."
        m.launchName = item.name
        m.launchTask = CreateObject("roSGNode", "LauncherTask")
        m.launchTask.appId = item.id
        m.launchTask.functionName = "launchApp"
        m.launchTask.observeField("status", "onLaunchStatus")
        m.launchTask.control = "RUN"
    end if
end sub

sub onLaunchStatus()
    if m.launchTask.status <> "ok"
        m.appName.text = "Couldn't open " + m.launchName + "."
    end if
end sub

' ---------- Retro Weather ----------

sub openWeather()
    if m.weather <> invalid then return
    m.clockTimer.control = "stop"
    m.weatherTimer.control = "stop"
    m.home.visible = false
    m.weather = m.top.createChild("WeatherScreen")
    m.weather.radioOn = m.top.radioOn   ' Retro Weather stays quiet while the radio plays
    m.weather.radioLine = radioLine()   ' and its ticker says what's on
    m.weather.setFocus(true)
end sub

sub closeWeather()
    m.weather.callFunc("shutdown")
    m.top.removeChild(m.weather)
    m.weather = invalid
    m.home.visible = true
    startHomeTimers()
    m.top.setFocus(true)
end sub

' ---------- office apps ----------

sub openView(comp as string)
    if m.view <> invalid then return
    m.clockTimer.control = "stop"
    m.weatherTimer.control = "stop"
    m.home.visible = false
    m.view = m.top.createChild(comp)
    m.view.setFocus(true)
end sub

sub closeView()
    m.view.callFunc("shutdown")
    m.top.removeChild(m.view)
    m.view = invalid
    m.home.visible = true
    startHomeTimers()
    m.top.setFocus(true)
end sub

' The M0 Office Test, now run from the IT Ops Board's settings to recheck feeds, streams and USB
function openOfficeTest(params as object) as dynamic
    if m.test <> invalid then return false
    radioStop({})   ' the test plays its own streams
    m.test = m.top.createChild("OfficeTest")
    m.test.setFocus(true)
    return true
end function

sub closeTest()
    m.test.callFunc("shutdown")
    m.top.removeChild(m.test)
    m.test = invalid
    if m.view <> invalid then m.view.setFocus(true) else m.top.setFocus(true)
end sub

' ---------- Retro Radio's player (here, so it keeps playing on every screen) ----------

' params: {name, url, format ("mp3", "es.aac-adts" or "hls"), station (Retro Radio's details, kept for its Now Playing)}
function radioPlay(params as object) as dynamic
    c = CreateObject("roSGNode", "ContentNode")
    c.url = params.url
    c.title = params.name
    c.streamFormat = params.format
    m.radio.control = "stop"
    m.radio.content = c
    m.radio.control = "play"
    m.top.radioNow = {name: params.name, state: "buffering", note: "", station: params.station}
    setRadioOn(true)
    return true
end function

function radioStop(params as object) as dynamic
    m.radio.control = "stop"
    note = ""
    if params <> invalid and params.note <> invalid then note = params.note
    now = m.top.radioNow
    m.top.radioNow = {name: now.name, state: "stopped", note: note, station: now.station}
    setRadioOn(false)
    return true
end function

sub setRadioOn(isPlaying as boolean)
    m.top.radioOn = isPlaying
    if m.weather <> invalid then m.weather.radioOn = isPlaying
    if isPlaying then m.radioLbl.text = "RADIO: " + UCase(m.top.radioNow.name) else m.radioLbl.text = ""
    m.radioSong = ""
    m.songTimer.control = "stop"
    if isPlaying
        fetchRadioSong()
        m.songTimer.control = "start"
    end if
    updateRadioLine()
end sub

' What song is on, for SomaFM stations (the free-directory stations don't say)
sub fetchRadioSong()
    st = m.top.radioNow.station
    if not m.top.radioOn or st = invalid or st.id = invalid then return
    if Left(st.id, 3) = "rb:" then return
    m.radioSongTask = CreateObject("roSGNode", "RadioTask")
    m.radioSongTask.mode = "song"
    m.radioSongTask.arg = st.id
    m.radioSongTask.observeField("result", "onRadioSong")
    m.radioSongTask.control = "RUN"
end sub

sub onRadioSong()
    r = m.radioSongTask.result
    st = m.top.radioNow.station
    if r = invalid or r.artist = invalid or not m.top.radioOn or st = invalid or st.id <> r.id then return
    song = ""
    if r.artist <> "" then song = r.artist + " - " + r.title
    if song = m.radioSong then return
    m.radioSong = song
    updateRadioLine()
end sub

' "NOW ON RETRO RADIO: GROOVE SALAD ... NOW PLAYING: ARTIST - TITLE", or "" when the radio is off
function radioLine() as string
    if not m.top.radioOn then return ""
    line = "NOW ON RETRO RADIO: " + UCase(m.top.radioNow.name)
    if m.radioSong <> "" then line = line + " ... NOW PLAYING: " + m.radioSong
    return line
end function

sub updateRadioLine()
    if m.weather <> invalid then m.weather.radioLine = radioLine()
end sub

sub onRadioState()
    s = m.radio.state
    now = m.top.radioNow
    if s = "error"
        print "[Radio] couldn't play "; now.name; ": "; m.radio.errorMsg
        m.top.radioNow = {name: now.name, state: "error", note: "COULDN'T PLAY THIS STATION", station: now.station}
        setRadioOn(false)
    else if m.top.radioOn
        m.top.radioNow = {name: now.name, state: s, note: now.note, station: now.station}
    end if
end sub

' Office hours: at the stop time chosen in Retro Radio's settings, the radio stops for the day
sub onOfficeTimer()
    if not m.top.radioOn then return
    stopAt = settingGet("radio_stop", "5:00 PM")
    if stopAt = "OFF" then return
    stopMins = clockMinutes(stopAt)
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    nowMins = dt.GetHours() * 60 + dt.GetMinutes()
    ' Only in the half hour after the stop time, so starting the radio later in the evening still works
    if nowMins >= stopMins and nowMins < stopMins + 30 then radioStop({note: "STOPPED FOR THE DAY AT " + stopAt})
end sub

' "5:30 PM" -> minutes after midnight
function clockMinutes(t as string) as integer
    parts = t.Split(" ")
    hm = parts[0].Split(":")
    h = Int(Val(hm[0])) mod 12
    if parts.count() > 1 and UCase(parts[1]) = "PM" then h = h + 12
    return h * 60 + Int(Val(hm[1]))
end function
' ---------- remote ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if m.test <> invalid
        if key = "back" then closeTest()
        return true
    end if
    if m.view <> invalid
        ' Keys the app didn't use come here: Back closes it
        if key = "back"
            closeView()
            return true
        end if
        return false
    end if
    if m.weather <> invalid
        if key = "back"
            closeWeather()
            return true
        end if
        return false
    end if

    n = m.tiles.count()
    target = m.focus
    if key = "right"
        if m.focus < n - 1 then target = m.focus + 1
    else if key = "left"
        if m.focus > 0 then target = m.focus - 1
    else if key = "down"
        if m.focus + m.COLS <= n - 1
            target = m.focus + m.COLS
        else if (m.focus \ m.COLS) < ((n - 1) \ m.COLS)
            target = n - 1
        end if
    else if key = "up"
        if m.focus - m.COLS >= 0 then target = m.focus - m.COLS
    else if key = "OK"
        activate()
        return true
    else
        return false
    end if
    if target <> m.focus then focusTile(target, m.focus)
    return true
end function
