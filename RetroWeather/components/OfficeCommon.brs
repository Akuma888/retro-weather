' App-only pieces shared by the office apps (IT Ops Board, Retro Radio, Photo Frame).
' Each app also includes OfficeBasics.brs, and defines onSettingSaved(key, value) and onSettingAction(key).

' The retro frame every office app shares: dark blue backdrop, a header bar in the app's own color
' with a gold rule, the app's title and a clock, and a blue panel. Returns {panel, clock, footer}.
function officeFrame(parent as object, title as string, headerColor as string) as object
    oBox(parent, 0, 0, 1920, 1080, "0x0A1450FF")
    oBox(parent, 0, 0, 1920, 150, headerColor)
    oBox(parent, 0, 150, 1920, 6, "0xFFC83CFF")
    titleLbl = oLabel(parent, 80, 40, 64, "0xFFE14AFF")
    titleLbl.text = title
    clock = oLabel(parent, 1040, 40, 64, "0xFFFFFFFF", 800, "right")
    oBox(parent, 116, 196, 1688, 748, "0x000000FF")
    panel = oBox(parent, 120, 200, 1680, 740, "0x1E2A8CFF")
    oBox(parent, 120, 200, 1680, 6, "0x3A4AC8FF")
    footer = oLabel(parent, 0, 990, 30, "0x8FB6FFFF", 1920, "center")
    footer.text = "BACK RETURNS TO THE LAUNCHER  -  DOWN 5 TIMES OPENS SETTINGS"
    officeTick(clock)
    return {panel: panel, clock: clock, footer: footer}
end function

' "9:41 AM"
sub officeTick(clock as object)
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    h = dt.GetHours()
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    clock.text = Str(h12).Trim() + ":" + Right("0" + Str(dt.GetMinutes()).Trim(), 2) + " " + ap
end sub

' Down pressed 5 times within 3 seconds: the settings shortcut (the same as Retro Weather's engineer's menu)
function downFive() as boolean
    now = UpTime(0)
    if m.downTimes = invalid then m.downTimes = []
    m.downTimes.push(now)
    while m.downTimes.count() > 5
        m.downTimes.Shift()
    end while
    if m.downTimes.count() = 5 and now - m.downTimes[0] <= 3
        m.downTimes = []
        return true
    end if
    return false
end function

' Opens the shared settings menu over the app. rows: [{label, key, choices: [...], value}];
' a row with info: true just shows its value. Changes are saved as they're made.
sub openSettings(rows as object)
    if m.settingsMenu <> invalid then return
    m.settingsMenu = m.top.createChild("SettingsMenu")
    m.settingsMenu.rows = rows
    m.settingsMenu.observeField("changed", "onSettingChanged")
    m.settingsMenu.observeField("closed", "onSettingsClosed")
    m.settingsMenu.setFocus(true)
end sub

sub onSettingChanged()
    c = m.settingsMenu.changed
    if c = invalid or c.key = invalid then return
    if isOn(c.action)
        onSettingAction(c.key)
    else
        settingSet(c.key, c.value)
        onSettingSaved(c.key, c.value)
    end if
end sub

sub onSettingsClosed()
    if m.settingsMenu = invalid then return
    m.top.removeChild(m.settingsMenu)
    m.settingsMenu = invalid
    m.top.setFocus(true)
end sub
