' IT Ops Board's network work. Levels used everywhere on the board:
'   ok, maint (blue), degraded (yellow), partial (orange), major (red), unknown (gray)

sub init()
    m.top.functionName = "run"
end sub

sub run()
    if m.top.mode = "kev" then fetchKev() else fetchStatus()
end sub

' GET or HEAD with a timeout. Returns {code, body, ms}. code 0 = no answer in time.
function http(url as string, head as boolean, timeoutMs as integer) as object
    xfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    xfer.SetMessagePort(port)
    xfer.SetUrl(url)
    xfer.AddHeader("User-Agent", "RetroWeatherRoku/1.1 (personal TV app)")
    xfer.EnableEncodings(true)
    if LCase(Left(url, 5)) = "https"
        xfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        xfer.InitClientCertificates()
    end if
    t = CreateObject("roTimespan")
    started = false
    if head then started = xfer.AsyncHead() else started = xfer.AsyncGetToString()
    if not started then return {code: -1, body: "", ms: 0}
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        xfer.AsyncCancel()
        return {code: 0, body: "", ms: t.TotalMilliseconds()}
    end if
    body = ""
    if not head then body = msg.GetString()
    return {code: msg.GetResponseCode(), body: body, ms: t.TotalMilliseconds()}
end function

function msText(ms as integer) as string
    return Str(ms).Trim() + " MS"
end function

' ---------- status: every service and internal check ----------

sub fetchStatus()
    cfg = m.top.config
    if cfg = invalid then cfg = {}
    out = {services: [], checks: []}
    if cfg.services <> invalid
        for each s in cfg.services
            out.services.push(checkService(s))
        end for
    end if
    if cfg.checks <> invalid
        for each c in cfg.checks
            r = {code: 0, ms: 0}
            if c.url <> invalid then r = http(c.url, true, 8000)
            item = {name: UCase(safe(c.name)), ok: r.code > 0, ms: r.ms, text: ""}
            if r.code > 0 then item.text = "UP  " + msText(r.ms) else item.text = "NO ANSWER"
            out.checks.push(item)
        end for
    end if
    m.top.result = out
end sub

function checkService(s as object) as object
    name = UCase(safe(s.name))
    kind = LCase(safe(s.type))
    url = safe(s.url)
    if kind = "reach"
        r = http(url, true, 8000)
        if r.code > 0 then return {name: name, level: "ok", text: "UP  " + msText(r.ms), ms: r.ms}
        return {name: name, level: "major", text: "NO ANSWER FROM THE OFFICE", ms: r.ms}
    else if kind = "statuspage"
        r = http(url + "/api/v2/summary.json", false, 15000)
        j = invalid
        if r.code = 200 then j = ParseJson(r.body)
        if j = invalid or j.status = invalid then return {name: name, level: "unknown", text: "STATUS FEED DIDN'T ANSWER", ms: r.ms}
        lv = "ok"
        ind = safe(j.status.indicator)
        if ind = "minor" then lv = "degraded"
        if ind = "major" then lv = "partial"
        if ind = "critical" then lv = "major"
        if ind = "maintenance" then lv = "maint"
        return {name: name, level: lv, text: UCase(safe(j.status.description)), ms: r.ms}
    else if kind = "google"
        r = http("https://www.google.com/appsstatus/dashboard/incidents.json", false, 15000)
        j = invalid
        if r.code = 200 then j = ParseJson(r.body)
        if j = invalid then return {name: name, level: "unknown", text: "STATUS FEED DIDN'T ANSWER", ms: r.ms}
        active = 0
        first = ""
        for each inc in j
            ended = inc["end"]   ' "end" is a BrightScript keyword, so it can't follow a dot
            if ended = invalid or ended = ""
                active = active + 1
                if first = "" and inc.external_desc <> invalid then first = inc.external_desc
            end if
        end for
        if active = 0 then return {name: name, level: "ok", text: "NO ACTIVE INCIDENTS", ms: r.ms}
        return {name: name, level: "degraded", text: Str(active).Trim() + " ACTIVE: " + UCase(oneLine(first)), ms: r.ms}
    else if kind = "aws" or kind = "azure"
        feed = "https://status.aws.amazon.com/rss/all.rss"
        if kind = "azure" then feed = "https://azure.status.microsoft/en-us/status/feed/"
        r = http(feed, false, 15000)
        x = CreateObject("roXMLElement")
        if r.code <> 200 or not x.Parse(r.body) then return {name: name, level: "unknown", text: "STATUS FEED DIDN'T ANSWER", ms: r.ms}
        ' A notice from the last 6 hours that isn't marked resolved counts as a current issue
        now = CreateObject("roDateTime").AsSeconds()
        for each it in x.GetNamedElementsCi("channel").GetNamedElementsCi("item")
            title = xmlText(it, "title")
            pub = rssSeconds(xmlText(it, "pubDate"))
            if pub > 0 and now - pub < 6 * 3600 and Instr(1, UCase(title), "RESOLVED") = 0
                return {name: name, level: "degraded", text: UCase(oneLine(title)), ms: r.ms}
            end if
        end for
        return {name: name, level: "ok", text: "NO CURRENT ISSUES", ms: r.ms}
    end if
    return {name: name, level: "unknown", text: "UNKNOWN TYPE " + UCase(kind) + " IN THE CONFIG", ms: 0}
end function

' "Mon, 24 Nov 2026 14:03:00 PST" (or GMT, +0000...) -> UTC seconds; 0 if it can't be read
function rssSeconds(s as string) as integer
    parts = s.Trim().Split(" ")
    if parts.count() < 5 then return 0
    months = {jan: "01", feb: "02", mar: "03", apr: "04", may: "05", jun: "06", jul: "07", aug: "08", sep: "09", oct: "10", nov: "11", dec: "12"}
    mo = months[LCase(Left(parts[2], 3))]
    if mo = invalid then return 0
    d = Right("0" + parts[1], 2)
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(parts[3] + "-" + mo + "-" + d + "T" + parts[4])
    secs = dt.AsSeconds()
    zone = "GMT"
    if parts.count() > 5 then zone = UCase(parts[5])
    offsets = {PST: -8, PDT: -7, MST: -7, MDT: -6, CST: -6, CDT: -5, EST: -5, EDT: -4, GMT: 0, UTC: 0, Z: 0}
    if offsets[zone] <> invalid
        secs = secs - offsets[zone] * 3600
    else if Len(zone) = 5 and (Left(zone, 1) = "+" or Left(zone, 1) = "-")
        mins = Int(Val(Mid(zone, 2, 2))) * 60 + Int(Val(Mid(zone, 4, 2)))
        if Left(zone, 1) = "+" then secs = secs - mins * 60 else secs = secs + mins * 60
    end if
    return secs
end function

' ---------- CISA's Known Exploited Vulnerabilities: the newest 5 ----------

sub fetchKev()
    r = http("https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json", false, 60000)
    if r.code <> 200
        m.top.result = {kev: [], total: 0, error: "CISA'S LIST DIDN'T ANSWER"}
        return
    end if
    j = ParseJson(r.body)
    if j = invalid or j.vulnerabilities = invalid
        m.top.result = {kev: [], total: 0, error: "COULDN'T READ CISA'S LIST"}
        return
    end if
    newest = []
    for each v in j.vulnerabilities
        added = safe(v.dateAdded)
        ' Keep the 5 newest, newest first: add it at the end, swap it up into place, drop a 6th
        if newest.count() < 5 or added > newest[newest.count() - 1].added
            newest.Push({cve: safe(v.cveID), vendor: UCase(safe(v.vendorProject)), product: UCase(safe(v.product)), name: UCase(safe(v.vulnerabilityName)), added: added, due: safe(v.dueDate), ransomware: (LCase(safe(v.knownRansomwareCampaignUse)) = "known")})
            k = newest.count() - 1
            while k > 0 and newest[k - 1].added < newest[k].added
                tmp = newest[k - 1]
                newest[k - 1] = newest[k]
                newest[k] = tmp
                k = k - 1
            end while
            if newest.count() > 5 then newest.Pop()
        end if
    end for
    m.top.result = {kev: newest, total: j.vulnerabilities.count()}
end sub

' The text of an RSS item's first <name> child, or ""
function xmlText(item as object, name as string) as string
    list = item.GetNamedElementsCi(name)
    if list.count() = 0 then return ""
    return list[0].GetText()
end function

function safe(v as dynamic) as string
    if v = invalid then return ""
    if type(v) = "String" or type(v) = "roString" then return v
    return Str(v).Trim()
end function

function oneLine(s as string) as string
    s = s.Replace(Chr(10), " ").Replace(Chr(13), " ")
    if Len(s) > 70 then s = Left(s, 67) + "..."
    return s
end function
