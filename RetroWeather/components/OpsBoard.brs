' IT Ops Board: the board's state, timers, red alerts, ticker and settings.
' The five pages are drawn by OpsPages.brs.

sub init()
    f = officeFrame(m.top, "IT OPS BOARD", "0x1A6B4AFF")
    m.clock = f.clock
    f.footer.visible = false   ' the ticker takes the footer's place
    hint = oLabel(m.top, 1040, 112, 24, "0xCFEFDDFF", 800, "right")
    hint.text = "LEFT/RIGHT: PAGES  -  DOWN 5 TIMES: SETTINGS"

    m.cfg = officeConfig()
    m.status = {services: [], checks: []}
    m.miss = {}        ' name -> misses in a row (reach checks turn red on the 2nd)
    m.red = {}         ' name -> true while it's red
    m.history = {}     ' check name -> last 30 results (true/false)
    m.kev = invalid
    m.kevError = ""

    m.pageNames = ["cloud", "checks", "security", "clocks", "outage"]
    m.pages = []
    for each p in m.pageNames
        g = m.top.createChild("Group")
        g.visible = false
        m.pages.push(g)
    end for
    m.pageIdx = 0
    m.holdUntil = 0

    ' The ticker band along the bottom (red while something is down)
    m.tickerBand = oBox(m.top, 0, 956, 1920, 76, "0x0A1450FF")
    oBox(m.top, 0, 956, 1920, 4, "0xFFC83CFF")
    m.ticker = oLabel(m.top, 1920, 972, 40, "0xFFE14AFF")

    m.chime = m.top.findNode("chime")
    m.timers = {}
    for each id in ["clockTimer", "pageTimer", "statusTimer", "kevTimer", "blinkTimer", "tickerTimer"]
        m.timers[id] = m.top.findNode(id)
    end for
    m.timers.clockTimer.observeField("fire", "onClock")
    m.timers.pageTimer.observeField("fire", "onPageTimer")
    m.timers.statusTimer.observeField("fire", "fetchStatus")
    m.timers.kevTimer.observeField("fire", "fetchKev")
    m.timers.blinkTimer.observeField("fire", "onBlink")
    m.timers.tickerTimer.observeField("fire", "onTicker")
    m.timers.pageTimer.duration = Val(settingGet("ops_page", "15"))
    for each id in m.timers
        m.timers[id].control = "start"
    end for

    if settingGet("ops_lastOutage", "") = "" then setOutage(todayIso(), "COUNTER STARTED")
    drawAll()
    showPage(0)
    fetchStatus()
    fetchKev()
    m.top.setFocus(true)
end sub

sub onClock()
    officeTick(m.clock)
    drawClocks(m.pages[3])
    drawOutage(m.pages[4])
end sub

' ---------- data ----------

sub fetchStatus()
    if m.statusTask <> invalid
        if m.statusTask.state = "run" then return
    end if
    m.statusTask = CreateObject("roSGNode", "OpsTask")
    m.statusTask.mode = "status"
    m.statusTask.config = {services: cfgList(m.cfg, "services"), checks: cfgList(m.cfg, "checks")}
    m.statusTask.observeField("result", "onStatus")
    m.statusTask.control = "RUN"
end sub

sub fetchKev()
    if m.kevTask <> invalid
        if m.kevTask.state = "run" then return
    end if
    m.kevTask = CreateObject("roSGNode", "OpsTask")
    m.kevTask.mode = "kev"
    m.kevTask.observeField("result", "onKev")
    m.kevTask.control = "RUN"
end sub

sub onStatus()
    r = m.statusTask.result
    if r = invalid then return
    newlyRed = ""
    ' Reach checks (and internal checks) turn red only on the 2nd miss in a row, so one slow
    ' answer doesn't set off an alarm or reset the outage counter; the 1st miss shows RETRYING
    for each s in r.services
        key = "svc:" + s.name
        wasRed = isOn(m.red[key])
        if s.level = "major"
            miss = 1
            if m.miss[key] <> invalid then miss = m.miss[key] + 1
            m.miss[key] = miss
            if miss < 2
                s.level = "degraded"
                s.text = "RETRYING (" + s.text + ")"
            end if
        else
            m.miss[key] = 0
        end if
        m.red[key] = (s.level = "major")
        if m.red[key] and not wasRed then newlyRed = s.name
    end for
    for each c in r.checks
        key = "chk:" + c.name
        wasRed = isOn(m.red[key])
        hist = m.history[key]
        if hist = invalid then hist = []
        hist.push(c.ok)
        if hist.count() > 30 then hist.Shift()
        m.history[key] = hist
        c.level = "ok"
        if not c.ok
            miss = 1
            if m.miss[key] <> invalid then miss = m.miss[key] + 1
            m.miss[key] = miss
            if miss < 2
                c.level = "degraded"
                c.text = "RETRYING"
            else
                c.level = "major"
            end if
        else
            m.miss[key] = 0
        end if
        m.red[key] = (c.level = "major")
        if m.red[key] and not wasRed then newlyRed = c.name
    end for
    m.status = r
    drawCloud(m.pages[0])
    drawChecks(m.pages[1])
    if newlyRed <> ""
        ' Something just went red: record the outage, jump to its page and hold it there a minute
        setOutage(todayIso(), newlyRed)
        idx = 0
        for each c in r.checks
            if c.name = newlyRed then idx = 1
        end for
        showPage(idx)
        m.holdUntil = UpTime(0) + 60
        if settingGet("ops_chime", "OFF") = "ON" then m.chime.control = "play"
    end if
    updateTicker()
end sub

sub onKev()
    r = m.kevTask.result
    if r = invalid then return
    if r.error <> invalid
        m.kevError = r.error
        if m.kev = invalid then m.kev = []
    else
        m.kev = r.kev
        m.kevTotal = r.total
        m.kevError = ""
    end if
    drawSecurity(m.pages[2])
    updateTicker()
end sub

function anyRed() as boolean
    for each k in m.red
        if m.red[k] = true then return true
    end for
    return false
end function

' ---------- outage counter (saved on the TV) ----------

sub setOutage(day as string, what as string)
    last = settingGet("ops_lastOutage", "")
    if last <> ""
        streak = daysBetween(last, day)
        if streak > Int(Val(settingGet("ops_record", "0"))) then settingSet("ops_record", Str(streak).Trim())
    end if
    settingSet("ops_lastOutage", day)
    settingSet("ops_lastWhat", UCase(what))
end sub

' ---------- pages, rotation, ticker ----------

sub showPage(i as integer)
    m.pageIdx = (i + m.pages.count()) mod m.pages.count()
    for k = 0 to m.pages.count() - 1
        m.pages[k].visible = (k = m.pageIdx)
    end for
    m.timers.pageTimer.control = "stop"
    m.timers.pageTimer.control = "start"
end sub

sub onPageTimer()
    if UpTime(0) < m.holdUntil then return
    showPage(m.pageIdx + 1)
end sub

' Red lamps on both status pages blink
sub onBlink()
    for each list in [m.cloudBlinkers, m.checkBlinkers]
        if list <> invalid
            for each bl in list
                if bl.opacity > 0.5 then bl.opacity = 0.25 else bl.opacity = 1
            end for
        end if
    end for
end sub

sub updateTicker()
    sep = "   ...   "
    t = ""
    problems = []
    for each s in m.status.services
        if s.level = "major" or s.level = "partial" then problems.push(s.name + ": " + s.text)
    end for
    for each c in m.status.checks
        if c.level = "major" then problems.push(c.name + ": NO ANSWER")
    end for
    if problems.count() > 0
        for each p in problems
            t = t + "PROBLEM: " + p + sep
        end for
        m.tickerBand.color = "0xB4141EFF"
    else
        t = "ALL SYSTEMS NORMAL" + sep
        m.tickerBand.color = "0x0A1450FF"
    end if
    for each s in m.status.services
        if s.level = "degraded" or s.level = "maint" then t = t + s.name + ": " + s.text + sep
    end for
    pt = patchTuesday()
    if pt.days = 0 then t = t + "TODAY IS PATCH TUESDAY" + sep else t = t + "PATCH TUESDAY IN " + Str(pt.days).Trim() + " DAYS (" + pt.label + ")" + sep
    if m.kev <> invalid and m.kev.count() > 0 then t = t + "NEWEST ON CISA'S EXPLOITED LIST: " + m.kev[0].cve + " (" + m.kev[0].vendor + " " + m.kev[0].product + ")" + sep
    t = t + Str(daysSinceOutage()).Trim() + " DAYS SINCE THE LAST OUTAGE"
    if m.ticker.text <> t
        m.ticker.text = t
        m.tickerW = 0
    end if
end sub

' Scrolls the ticker left, about 120 pixels a second
sub onTicker()
    x = m.ticker.translation[0] - 4
    if m.tickerW = invalid or m.tickerW = 0 then m.tickerW = m.ticker.boundingRect().width
    if x < -m.tickerW then x = 1920
    m.ticker.translation = [x, 972]
end sub

' ---------- settings ----------

function settingsRows() as object
    return [
        {label: "SECONDS PER PAGE", key: "ops_page", choices: ["10", "15", "20", "30"], value: settingGet("ops_page", "15")},
        {label: "CHIME WHEN SOMETHING GOES RED", key: "ops_chime", choices: ["OFF", "ON"], value: settingGet("ops_chime", "OFF")},
        {label: "RESET DAYS SINCE LAST OUTAGE", key: "ops_reset", action: true},
        {label: "RUN THE OFFICE TEST AGAIN", key: "ops_test", action: true},
        {label: "OFFICE CONFIG FILE", key: "", info: true, value: UCase(m.cfg.source)}
    ]
end function

sub onSettingSaved(key as string, value as string)
    if key = "ops_page" then m.timers.pageTimer.duration = Val(value)
end sub

sub onSettingAction(key as string)
    if key = "ops_reset"
        setOutage(todayIso(), "RESET BY HAND")
        drawOutage(m.pages[4])
        updateTicker()
        onSettingsClosed()
        showPage(4)
    else if key = "ops_test"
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
    if key = "right"
        m.holdUntil = 0
        showPage(m.pageIdx + 1)
        return true
    else if key = "left"
        m.holdUntil = 0
        showPage(m.pageIdx - 1)
        return true
    end if
    return false
end function

function shutdown() as dynamic
    for each id in m.timers
        m.timers[id].control = "stop"
    end for
    if m.statusTask <> invalid then m.statusTask.control = "STOP"
    if m.kevTask <> invalid then m.kevTask.control = "STOP"
    return true
end function
