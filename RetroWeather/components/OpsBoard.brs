' IT Ops Board. M1: the frame, the settings, and what the office config file holds.
' The live pages (cloud status, internal checks, security watch, world clocks, outage counter) come in M2.

sub init()
    f = officeFrame(m.top, "IT OPS BOARD", "0x1A6B4AFF")
    m.clock = f.clock
    m.clockTimer = m.top.findNode("clockTimer")
    m.clockTimer.observeField("fire", "onClock")
    m.clockTimer.control = "start"

    cfg = officeConfig()
    services = cfgList(cfg, "services")
    checks = cfgList(cfg, "checks")
    clocks = cfgList(cfg, "clocks")
    t = oLabel(m.top, 180, 240, 48, "0xFFE14AFF", 1560, "center")
    t.text = "COMING IN M2"
    body = oLabel(m.top, 200, 320, 36, "0xFFFFFFFF", 1520)
    body.wrap = true
    body.height = 160
    body.maxLines = 8
    body.text = "CLOUD STATUS, INTERNAL CHECKS, SECURITY WATCH, WORLD CLOCKS AND DAYS SINCE LAST OUTAGE, ROTATING LIKE RETRO WEATHER'S PAGES."
    cfgLbl = oLabel(m.top, 200, 500, 34, "0x7FE3FFFF", 1520)
    cfgLbl.wrap = true
    cfgLbl.height = 240
    cfgLbl.maxLines = 6
    if cfg.source = "NONE"
        cfgLbl.text = "OFFICE CONFIG: NOT FOUND. ADD OFFICE.LOCAL.JSON (OR THE EXAMPLE) AND REBUILD."
    else
        cfgLbl.text = "OFFICE CONFIG: " + UCase(cfg.source) + Chr(10) + Str(services.count()).Trim() + " CLOUD SERVICES, " + Str(checks.count()).Trim() + " INTERNAL CHECKS, " + Str(clocks.count()).Trim() + " WORLD CLOCKS"
    end if
    m.top.setFocus(true)
end sub

sub onClock()
    officeTick(m.clock)
end sub

function settingsRows() as object
    return [
        {label: "SECONDS PER PAGE", key: "ops_page", choices: ["10", "15", "20", "30"], value: settingGet("ops_page", "15")},
        {label: "CHIME WHEN SOMETHING GOES RED", key: "ops_chime", choices: ["OFF", "ON"], value: settingGet("ops_chime", "OFF")},
        {label: "RUN THE OFFICE TEST AGAIN", key: "ops_test", action: true},
        {label: "OFFICE CONFIG FILE", key: "", info: true, value: UCase(officeConfig().source)}
    ]
end function

sub onSettingSaved(key as string, value as string)
end sub

sub onSettingAction(key as string)
    if key = "ops_test"
        onSettingsClosed()
        m.top.getScene().callFunc("openOfficeTest", {})
    end if
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "down" and downFive()
        openSettings(settingsRows())
        return true
    end if
    return false
end function

function shutdown() as dynamic
    m.clockTimer.control = "stop"
    return true
end function
