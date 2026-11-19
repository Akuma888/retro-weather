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
    for each a in apps
        m.items.push({kind: "app", id: a.id, name: a.name, icon: "pkg:/images/app_" + a.id + ".png"})
    end for
    m.tiles = []
    m.focus = 0
    m.weather = invalid
    m.lastMinute = -1

    m.clockTimer.observeField("fire", "tickClock")
    m.weatherTimer.observeField("fire", "fetchWeather")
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

' ---------- remote ----------

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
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
