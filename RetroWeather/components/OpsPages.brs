' IT Ops Board's five pages, plus the date math they need. Each page is a Group that's cleared and
' redrawn when its data changes. Everything here runs on the screen's thread: no network, no files.

function levelColor(level as string) as string
    if level = "ok" then return "0x5BE37DFF"
    if level = "maint" then return "0x5A8AFFFF"
    if level = "degraded" then return "0xFFE14AFF"
    if level = "partial" then return "0xFF9A2AFF"
    if level = "major" then return "0xFF3A2AFF"
    return "0x7A7A8AFF"
end function

function levelWord(level as string) as string
    if level = "ok" then return "UP"
    if level = "maint" then return "MAINTENANCE"
    if level = "degraded" then return "DEGRADED"
    if level = "partial" then return "PARTIAL OUTAGE"
    if level = "major" then return "DOWN"
    return "UNKNOWN"
end function

sub pageTitle(g as object, text as string)
    t = oLabel(g, 120, 222, 50, "0xFFE14AFF", 1680, "center")
    t.text = text
end sub

' A square status lamp with a dark rim; red lamps blink
function lamp(g as object, x as integer, y as integer, level as string) as object
    oBox(g, x - 3, y - 3, 50, 50, "0x000000FF")
    l = oBox(g, x, y, 44, 44, levelColor(level))
    if level = "major" then m.cloudBlinkers.push(l)
    return l
end function

sub drawAll()
    m.cloudBlinkers = []
    m.checkBlinkers = []
    drawCloud(m.pages[0])
    drawChecks(m.pages[1])
    drawSecurity(m.pages[2])
    drawClocks(m.pages[3])
    drawOutage(m.pages[4])
end sub

sub clearPage(g as object)
    g.removeChildrenIndex(g.getChildCount(), 0)
end sub

' ---------- 1. Cloud Status ----------

sub drawCloud(g as object)
    clearPage(g)
    m.cloudBlinkers = []
    pageTitle(g, "CLOUD STATUS")
    list = m.status.services
    if list.count() = 0
        n = oLabel(g, 120, 520, 40, "0xFFFFFFFF", 1680, "center")
        if cfgList(m.cfg, "services").count() = 0 then n.text = "NO SERVICES IN THE OFFICE CONFIG" else n.text = "CHECKING..."
        return
    end if
    for i = 0 to list.count() - 1
        if i >= 8 then exit for
        s = list[i]
        y = 310 + i * 78
        lamp(g, 200, y, s.level)
        nm = oLabel(g, 270, y + 2, 40, "0xFFE14AFF", 560)
        nm.text = s.name
        st = oLabel(g, 840, y + 6, 32, levelColor(s.level), 300)
        st.text = levelWord(s.level)
        tx = oLabel(g, 1140, y + 10, 26, "0xFFFFFFFF", 620)
        tx.text = s.text
    end for
end sub

' ---------- 2. Internal Checks ----------

sub drawChecks(g as object)
    clearPage(g)
    m.checkBlinkers = []
    pageTitle(g, "INTERNAL CHECKS")
    list = m.status.checks
    if list.count() = 0
        n = oLabel(g, 120, 520, 40, "0xFFFFFFFF", 1680, "center")
        if cfgList(m.cfg, "checks").count() = 0 then n.text = "NO INTERNAL CHECKS IN THE OFFICE CONFIG" else n.text = "CHECKING..."
        return
    end if
    k = oLabel(g, 1290, 290, 22, "0x8FB6FFFF", 480)
    k.text = "LAST HOUR, EVERY 2 MINUTES"
    for i = 0 to list.count() - 1
        if i >= 8 then exit for
        c = list[i]
        y = 330 + i * 76
        oBox(g, 197, y - 3, 50, 50, "0x000000FF")
        l = oBox(g, 200, y, 44, 44, levelColor(c.level))
        if c.level = "major" then m.checkBlinkers.push(l)
        nm = oLabel(g, 270, y + 2, 40, "0xFFE14AFF", 520)
        nm.text = c.name
        tx = oLabel(g, 800, y + 8, 30, levelColor(c.level), 470)
        if c.level = "major" then tx.text = "DOWN" else tx.text = c.text
        ' History: one small bar per check, oldest on the left
        hist = m.history["chk:" + c.name]
        if hist = invalid then hist = []
        for h = 0 to 29
            col = "0x2A3A7AFF"
            idx = h - (30 - hist.count())
            if idx >= 0
                if hist[idx] then col = "0x5BE37DFF" else col = "0xFF3A2AFF"
            end if
            oBox(g, 1290 + h * 16, y + 6, 12, 32, col)
        end for
    end for
end sub

' ---------- 3. Security Watch ----------

sub drawSecurity(g as object)
    clearPage(g)
    pageTitle(g, "SECURITY WATCH")
    pt = patchTuesday()
    p = oLabel(g, 120, 296, 40, "0x7FE3FFFF", 1680, "center")
    if pt.days = 0 then p.text = "TODAY IS PATCH TUESDAY" else p.text = "PATCH TUESDAY: " + pt.label + "  (" + Str(pt.days).Trim() + " DAYS)"
    h = oLabel(g, 200, 358, 28, "0xFFFFFFFF", 1520)
    h.text = "NEWEST ON CISA'S KNOWN EXPLOITED VULNERABILITIES LIST"
    if m.kev = invalid
        w = oLabel(g, 120, 560, 36, "0xFFFFFFFF", 1680, "center")
        w.text = "LOADING CISA'S LIST..."
        return
    end if
    if m.kev.count() = 0
        w = oLabel(g, 120, 560, 36, "0xFFFFFFFF", 1680, "center")
        w.text = m.kevError
        return
    end if
    for i = 0 to m.kev.count() - 1
        v = m.kev[i]
        y = 404 + i * 104
        oBox(g, 180, y, 1560, 96, "0x16207AFF")
        a = oLabel(g, 200, y + 8, 32, "0xFFE14AFF", 1100)
        a.text = v.cve + "   " + v.vendor + " " + v.product
        if v.ransomware
            rw = oLabel(g, 1400, y + 10, 26, "0xFF5A4AFF", 320, "right")
            rw.text = "USED IN RANSOMWARE"
        end if
        b = oLabel(g, 200, y + 52, 26, "0xFFFFFFFF", 1080)
        b.text = v.name
        dd = oLabel(g, 1290, y + 54, 24, "0x7FE3FFFF", 430, "right")
        dd.text = "ADDED " + shortDay(v.added) + "  -  FIX BY " + shortDay(v.due)
    end for
end sub

' ---------- 4. World Clocks ----------

sub drawClocks(g as object)
    clearPage(g)
    pageTitle(g, "WORLD CLOCKS")
    list = cfgList(m.cfg, "clocks")
    if list.count() = 0
        n = oLabel(g, 120, 520, 40, "0xFFFFFFFF", 1680, "center")
        n.text = "NO CLOCKS IN THE OFFICE CONFIG"
        return
    end if
    nowUtc = CreateObject("roDateTime").AsSeconds()
    here = CreateObject("roDateTime")
    here.ToLocalTime()
    hereKey = here.GetYear() * 400 + here.GetMonth() * 32 + here.GetDayOfMonth()
    for i = 0 to list.count() - 1
        if i >= 6 then exit for
        c = list[i]
        x = 150 + (i mod 3) * 540
        y = 310 + (i \ 3) * 300
        oBox(g, x, y, 500, 270, "0x16207AFF")
        off = 0
        if c.utcOffset <> invalid then off = c.utcOffset
        rule = "none"
        if c.dst <> invalid then rule = LCase(c.dst)
        secs = nowUtc + Int(off * 3600)
        if inDst(nowUtc, rule, off) then secs = secs + 3600
        t = CreateObject("roDateTime")
        t.FromSeconds(secs)
        nm = oLabel(g, x, y + 20, 40, "0xFFE14AFF", 500, "center")
        nm.text = UCase(c.name)
        tm = oLabel(g, x, y + 80, 96, "0xFFFFFFFF", 500, "center")
        tm.text = hhmm(t.GetHours(), t.GetMinutes())
        dn = oLabel(g, x, y + 210, 28, "0x7FE3FFFF", 500, "center")
        ' Compare the clock's calendar date with the TV's own
        tKey = t.GetYear() * 400 + t.GetMonth() * 32 + t.GetDayOfMonth()
        if tKey = hereKey
            dn.text = "TODAY"
        else if tKey > hereKey
            dn.text = "TOMORROW"
        else
            dn.text = "YESTERDAY"
        end if
    end for
end sub

' Daylight saving: "us" (2nd Sunday of March to 1st Sunday of November, 2 AM local) or
' "eu" (last Sunday of March to last Sunday of October, 1 AM UTC); "none" never
function inDst(nowUtc as integer, rule as string, off as float) as boolean
    y = CreateObject("roDateTime")
    y.FromSeconds(nowUtc)
    year = y.GetYear()
    if rule = "us"
        startS = dayStart(year, 3, nthSunday(year, 3, 2)) + Int((2 - off) * 3600)
        endS = dayStart(year, 11, nthSunday(year, 11, 1)) + Int((2 - off - 1) * 3600)
        return nowUtc >= startS and nowUtc < endS
    else if rule = "eu"
        startS = dayStart(year, 3, lastSunday(year, 3)) + 3600
        endS = dayStart(year, 10, lastSunday(year, 10)) + 3600
        return nowUtc >= startS and nowUtc < endS
    end if
    return false
end function

' Midnight UTC of a date, in seconds
function dayStart(year as integer, month as integer, day as integer) as integer
    d = CreateObject("roDateTime")
    d.FromISO8601String(Str(year).Trim() + "-" + Right("0" + Str(month).Trim(), 2) + "-" + Right("0" + Str(day).Trim(), 2) + "T00:00:00")
    return d.AsSeconds()
end function

function weekdayOf(year as integer, month as integer, day as integer) as integer
    d = CreateObject("roDateTime")
    d.FromSeconds(dayStart(year, month, day) + 43200)
    return d.GetDayOfWeek()   ' 0 = Sunday
end function

function nthSunday(year as integer, month as integer, n as integer) as integer
    first = 1 + (7 - weekdayOf(year, month, 1)) mod 7
    return first + (n - 1) * 7
end function

function lastSunday(year as integer, month as integer) as integer
    d = CreateObject("roDateTime")
    d.FromSeconds(dayStart(year, month, 1) + 43200)
    last = d.GetLastDayOfMonth()
    return last - weekdayOf(year, month, last)
end function

function hhmm(h as integer, mins as integer) as string
    ap = "AM"
    if h >= 12 then ap = "PM"
    h12 = h mod 12
    if h12 = 0 then h12 = 12
    return Str(h12).Trim() + ":" + Right("0" + Str(mins).Trim(), 2) + " " + ap
end function

' ---------- 5. Days Since Last Outage ----------

sub drawOutage(g as object)
    clearPage(g)
    pageTitle(g, "DAYS SINCE LAST OUTAGE")
    days = daysSinceOutage()
    big = oLabel(g, 120, 330, 260, "0x5BE37DFF", 1680, "center")
    if days = 0 then big.color = "0xFFE14AFF"
    big.text = Str(days).Trim()
    last = settingGet("ops_lastOutage", "")
    what = settingGet("ops_lastWhat", "")
    l1 = oLabel(g, 120, 680, 36, "0xFFFFFFFF", 1680, "center")
    l1.text = "LAST: " + shortDay(last) + "  -  " + what
    rec = Int(Val(settingGet("ops_record", "0")))
    if days > rec then rec = days
    l2 = oLabel(g, 120, 740, 32, "0x7FE3FFFF", 1680, "center")
    l2.text = "RECORD: " + Str(rec).Trim() + " DAYS"
    l3 = oLabel(g, 120, 820, 24, "0x8FB6FFFF", 1680, "center")
    l3.text = "COUNTS WHILE THIS BOARD IS OPEN.  RESET IT FROM SETTINGS (DOWN 5 TIMES)."
end sub

function daysSinceOutage() as integer
    last = settingGet("ops_lastOutage", "")
    if last = "" then return 0
    return daysBetween(last, todayIso())
end function

' ---------- dates ----------

' Today's local date as "2026-11-24"
function todayIso() as string
    d = CreateObject("roDateTime")
    d.ToLocalTime()
    return Str(d.GetYear()).Trim() + "-" + Right("0" + Str(d.GetMonth()).Trim(), 2) + "-" + Right("0" + Str(d.GetDayOfMonth()).Trim(), 2)
end function

function dayNumber(iso as string) as integer
    d = CreateObject("roDateTime")
    d.FromISO8601String(Left(iso, 10) + "T12:00:00")
    return d.AsSeconds() \ 86400
end function

function daysBetween(a as string, b as string) as integer
    if a = "" or b = "" then return 0
    n = dayNumber(b) - dayNumber(a)
    if n < 0 then n = 0
    return n
end function

' "2026-11-23" -> "NOV 23"
function shortDay(iso as string) as string
    if Len(iso) < 10 then return "--"
    months = ["JAN", "FEB", "MAR", "APR", "MAY", "JUN", "JUL", "AUG", "SEP", "OCT", "NOV", "DEC"]
    mo = Int(Val(Mid(iso, 6, 2)))
    if mo < 1 or mo > 12 then return iso
    return months[mo - 1] + " " + Str(Int(Val(Mid(iso, 9, 2)))).Trim()
end function

' The next Patch Tuesday (Microsoft's second Tuesday of the month): {days, label}
function patchTuesday() as object
    d = CreateObject("roDateTime")
    d.ToLocalTime()
    year = d.GetYear()
    month = d.GetMonth()
    today = d.GetDayOfMonth()
    for tries = 1 to 2
        first = 1 + (2 - weekdayOf(year, month, 1) + 7) mod 7
        second = first + 7
        if tries = 2 or second >= today
            iso = Str(year).Trim() + "-" + Right("0" + Str(month).Trim(), 2) + "-" + Right("0" + Str(second).Trim(), 2)
            return {days: daysBetween(todayIso(), iso), label: shortDay(iso)}
        end if
        month = month + 1
        if month > 12
            month = 1
            year = year + 1
        end if
    end for
    return {days: 0, label: ""}
end function
