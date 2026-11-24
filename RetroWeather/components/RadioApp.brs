' Retro Radio. M1: plays one SomaFM station through the Launcher's player, so you can check that the
' music keeps going on every screen and that Retro Weather stays quiet. Stations, presets and
' Now Playing come in M3.

sub init()
    f = officeFrame(m.top, "RETRO RADIO", "0x7A1E6BFF")
    m.clock = f.clock
    m.clockTimer = m.top.findNode("clockTimer")
    m.clockTimer.observeField("fire", "onClock")
    m.clockTimer.control = "start"
    m.scene = m.top.getScene()

    m.station = {name: "Groove Salad (SomaFM)", pls: "https://somafm.com/groovesalad256.pls", format: "mp3"}
    t = oLabel(m.top, 180, 240, 48, "0xFFE14AFF", 1560, "center")
    t.text = "NOW: " + UCase(m.station.name)
    m.stateLbl = oLabel(m.top, 180, 330, 60, "0xFFFFFFFF", 1560, "center")
    help = oLabel(m.top, 200, 470, 34, "0x7FE3FFFF", 1520)
    help.wrap = true
    help.height = 320
    help.maxLines = 6
    help.text = "OK PLAYS OR STOPS IT. THE RADIO KEEPS PLAYING WHEN YOU GO BACK TO THE LAUNCHER OR OPEN ANOTHER APP, AND RETRO WEATHER STAYS QUIET WHILE IT'S ON." + Chr(10) + Chr(10) + "COMING IN M3: ALL OF SOMAFM'S STATIONS, 6 PRESETS, SEARCH AND A BIG NOW PLAYING SCREEN."
    m.hoursLbl = oLabel(m.top, 200, 820, 30, "0xFFC83CFF", 1520)
    showHours()
    m.scene.observeFieldScoped("radioNow", "showState")
    showState()
    m.top.setFocus(true)
end sub

sub onClock()
    officeTick(m.clock)
end sub

sub showHours()
    stopAt = settingGet("radio_stop", "5:00 PM")
    if stopAt = "OFF" then m.hoursLbl.text = "OFFICE HOURS: OFF (THE RADIO PLAYS UNTIL YOU STOP IT)" else m.hoursLbl.text = "OFFICE HOURS: THE RADIO STOPS AT " + stopAt
end sub

sub showState()
    n = m.scene.radioNow
    if n = invalid then return
    s = n.state
    if m.scene.radioOn and s = "playing"
        m.stateLbl.text = "PLAYING"
    else if m.scene.radioOn
        m.stateLbl.text = "TUNING IN..."
    else if n.note <> invalid and n.note <> ""
        m.stateLbl.text = n.note
    else
        m.stateLbl.text = "STOPPED"
    end if
end sub

sub togglePlay()
    if m.scene.radioOn
        m.scene.callFunc("radioStop", {})
        return
    end if
    m.stateLbl.text = "TUNING IN..."
    m.pls = CreateObject("roSGNode", "PlsTask")
    m.pls.pls = m.station.pls
    m.pls.observeField("stream", "onStream")
    m.pls.control = "RUN"
end sub

sub onStream()
    url = m.pls.stream
    if url = ""
        m.stateLbl.text = "COULDN'T REACH THE STATION"
        return
    end if
    m.scene.callFunc("radioPlay", {name: m.station.name, url: url, format: m.station.format})
end sub

function settingsRows() as object
    return [
        {label: "OFFICE HOURS: STOP THE RADIO AT", key: "radio_stop", choices: ["OFF", "4:00 PM", "4:30 PM", "5:00 PM", "5:30 PM", "6:00 PM", "7:00 PM"], value: settingGet("radio_stop", "5:00 PM")}
    ]
end function

sub onSettingSaved(key as string, value as string)
    if key = "radio_stop" then showHours()
end sub

sub onSettingAction(key as string)
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "OK"
        togglePlay()
        return true
    end if
    if key = "down" and downFive()
        openSettings(settingsRows())
        return true
    end if
    return false
end function

function shutdown() as dynamic
    m.clockTimer.control = "stop"
    m.scene.unobserveFieldScoped("radioNow")
    return true
end function
