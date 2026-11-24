' Office apps, milestone M0: the checks that need the network or the file system.
' Every result is also printed to the debug console (telnet port 8085).

sub init()
    m.top.functionName = "runChecks"
end sub

sub report(name as string, ok as boolean, detail as string)
    print "[OfficeTest] "; name; " | "; ok; " | "; detail
    m.top.row = {name: name, ok: ok, detail: UCase(detail)}
end sub

function kb(s as string) as string
    return Str(Int(Len(s) / 1024)).Trim() + " KB"
end function

' GET or HEAD with a timeout. Returns {code, body, ms, reason}.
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
    if not started then return {code: -1, body: "", ms: 0, reason: "COULD NOT START"}
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        xfer.AsyncCancel()
        return {code: 0, body: "", ms: t.TotalMilliseconds(), reason: "TIMED OUT"}
    end if
    body = ""
    if not head then body = msg.GetString()
    return {code: msg.GetResponseCode(), body: body, ms: t.TotalMilliseconds(), reason: msg.GetFailureReason()}
end function

function failText(r as object) as string
    if r.code = 0 then return "TIMED OUT AFTER " + Str(r.ms).Trim() + " MS"
    return "HTTP " + Str(r.code).Trim() + " " + r.reason
end function

' A Statuspage-style summary.json: overall status and how many components it lists
sub checkStatuspage(name as string, url as string)
    r = http(url, false, 20000)
    if r.code <> 200
        report(name, false, failText(r))
        return
    end if
    j = ParseJson(r.body)
    if j = invalid or j.status = invalid
        report(name, false, "DOWNLOADED BUT COULDN'T READ IT")
        return
    end if
    n = 0
    if j.components <> invalid then n = j.components.count()
    report(name, true, j.status.description + " (" + Str(n).Trim() + " PARTS, " + kb(r.body) + ", " + Str(r.ms).Trim() + " MS)")
end sub

sub checkRss(name as string, url as string)
    r = http(url, false, 20000)
    if r.code <> 200
        report(name, false, failText(r))
        return
    end if
    x = CreateObject("roXMLElement")
    if not x.Parse(r.body)
        report(name, false, "DOWNLOADED BUT COULDN'T READ THE RSS")
        return
    end if
    items = x.GetNamedElementsCi("channel").GetNamedElementsCi("item")
    report(name, true, Str(items.count()).Trim() + " RECENT NOTICES (" + kb(r.body) + ", " + Str(r.ms).Trim() + " MS)")
end sub

sub runChecks()
    hand = {}

    ' ---- the TV ----
    di = CreateObject("roDeviceInfo")
    os = di.GetOSVersion()
    osText = ""
    if os <> invalid then osText = safeStr(os.major) + "." + safeStr(os.minor) + "." + safeStr(os.revision)
    mem = ""
    mm = CreateObject("roAppMemoryMonitor")
    if mm <> invalid
        avail = mm.GetChannelAvailableMemory()
        if avail <> invalid then mem = ", " + Str(Int(avail / 1024)).Trim() + " MB FREE FOR APPS"
    end if
    report("THIS TV", true, di.GetModel() + ", ROKU OS " + osText + mem)

    ' ---- IT Ops Board: cloud status feeds ----
    checkStatuspage("GITHUB STATUS", "https://www.githubstatus.com/api/v2/summary.json")
    checkStatuspage("CLOUDFLARE STATUS (230 KB)", "https://www.cloudflarestatus.com/api/v2/summary.json")
    checkStatuspage("ZOOM STATUS", "https://status.zoom.us/api/v2/summary.json")

    r = http("https://www.google.com/appsstatus/dashboard/incidents.json", false, 20000)
    if r.code = 200
        j = ParseJson(r.body)
        if j <> invalid then report("GOOGLE WORKSPACE STATUS", true, Str(j.count()).Trim() + " INCIDENTS ON FILE (" + kb(r.body) + ", " + Str(r.ms).Trim() + " MS)") else report("GOOGLE WORKSPACE STATUS", false, "DOWNLOADED BUT COULDN'T READ IT")
    else
        report("GOOGLE WORKSPACE STATUS", false, failText(r))
    end if
    checkRss("AWS STATUS (RSS)", "https://status.aws.amazon.com/rss/all.rss")
    checkRss("AZURE STATUS (RSS)", "https://azure.status.microsoft/en-us/status/feed/")

    ' ---- IT Ops Board: CISA's Known Exploited Vulnerabilities list (about 1.9 MB) ----
    r = http("https://www.cisa.gov/sites/default/files/feeds/known_exploited_vulnerabilities.json", false, 60000)
    if r.code = 200
        size = kb(r.body)
        dl = Str(r.ms).Trim()
        t = CreateObject("roTimespan")
        j = ParseJson(r.body)
        parseMs = Str(t.TotalMilliseconds()).Trim()
        if j <> invalid and j.vulnerabilities <> invalid
            newest = ""
            for each v in j.vulnerabilities
                if v.dateAdded <> invalid and v.dateAdded > newest then newest = v.dateAdded
            end for
            report("CISA VULNERABILITY LIST", true, Str(j.vulnerabilities.count()).Trim() + " ENTRIES, NEWEST " + newest + " (" + size + " IN " + dl + " MS, READ IN " + parseMs + " MS)")
        else
            ' The fallback plan: find the newest entries in the text without reading it all
            p = Instr(1, r.body, Chr(34) + "dateAdded" + Chr(34))
            report("CISA VULNERABILITY LIST", false, "DOWNLOADED " + size + " BUT TOO BIG TO READ AT ONCE (TEXT SEARCH " + iif(p > 0, "WORKS", "ALSO FAILED") + ")")
        end if
    else
        report("CISA VULNERABILITY LIST", false, failText(r))
    end if

    ' ---- IT Ops Board: internal checks. Your router's own web page stands in for an internal site. ----
    gw = ""
    ci = di.GetConnectionInfo()
    if ci <> invalid and ci.gateway <> invalid then gw = ci.gateway
    if gw <> ""
        r = http("http://" + gw + "/", true, 8000)
        if r.code > 0 then report("LOCAL WEB CHECK (YOUR ROUTER)", true, "ANSWERED HTTP " + Str(r.code).Trim() + " IN " + Str(r.ms).Trim() + " MS") else report("LOCAL WEB CHECK (YOUR ROUTER)", false, failText(r) + " (SOME ROUTERS HAVE NO WEB PAGE)")
    else
        report("LOCAL WEB CHECK (YOUR ROUTER)", false, "COULDN'T FIND THE ROUTER'S ADDRESS")
    end if
    r = http("https://www.google.com/", true, 8000)
    if r.code > 0 then report("OUTSIDE WEB CHECK (GOOGLE)", true, "ANSWERED HTTP " + Str(r.code).Trim() + " IN " + Str(r.ms).Trim() + " MS") else report("OUTSIDE WEB CHECK (GOOGLE)", false, failText(r))

    ' ---- Retro Radio ----
    r = http("https://somafm.com/channels.json", false, 20000)
    if r.code = 200
        j = ParseJson(r.body)
        if j <> invalid and j.channels <> invalid then report("SOMAFM STATION LIST", true, Str(j.channels.count()).Trim() + " STATIONS (" + kb(r.body) + ")") else report("SOMAFM STATION LIST", false, "DOWNLOADED BUT COULDN'T READ IT")
    else
        report("SOMAFM STATION LIST", false, failText(r))
    end if
    ' SomaFM lists playlists (.pls); the real stream address is the File1= line
    hand.mp3 = plsStream("https://somafm.com/groovesalad256.pls")
    hand.aac = plsStream("https://somafm.com/groovesalad130.pls")
    if hand.mp3 <> "" then report("SOMAFM PLAYLIST (MP3)", true, "STREAM: " + hand.mp3) else report("SOMAFM PLAYLIST (MP3)", false, "COULDN'T GET THE STREAM ADDRESS")
    if hand.aac <> "" then report("SOMAFM PLAYLIST (AAC)", true, "STREAM: " + hand.aac) else report("SOMAFM PLAYLIST (AAC)", false, "COULDN'T GET THE STREAM ADDRESS")

    r = http("https://de1.api.radio-browser.info/json/stations/search?tag=jazz&limit=50&hidebroken=true&order=clickcount&reverse=true", false, 20000)
    if r.code = 200
        j = ParseJson(r.body)
        if j <> invalid
            counts = {}
            for each st in j
                c = "OTHER"
                if st.codec <> invalid and st.codec <> "" then c = UCase(st.codec)
                if counts[c] = invalid then counts[c] = 0
                counts[c] = counts[c] + 1
            end for
            parts = ""
            for each c in counts
                if parts <> "" then parts = parts + ", "
                parts = parts + c + " " + Str(counts[c]).Trim()
            end for
            report("RADIO BROWSER DIRECTORY", true, Str(j.count()).Trim() + " JAZZ STATIONS: " + parts)
        else
            report("RADIO BROWSER DIRECTORY", false, "DOWNLOADED BUT COULDN'T READ IT")
        end if
    else
        report("RADIO BROWSER DIRECTORY", false, failText(r))
    end if

    ' ---- Photo Frame: a USB stick ----
    fs = CreateObject("roFileSystem")
    vols = fs.GetVolumeList()
    usb = ""
    for each v in vols
        if Left(v, 3) = "ext" then usb = v
    end for
    if usb = ""
        report("USB STICK", false, "NONE FOUND. PLUG ONE INTO THE TV AND RUN THE TEST AGAIN (VOLUMES: " + joinList(vols) + ")")
    else
        ' The top level is tried as both "ext1:/" and "ext1:" (the first test only tried the second and saw nothing)
        photos = []
        others = []
        seen = ""
        for each folder in [usb + "/Photos", usb + "/photos", usb + "/PHOTOS", usb + "/", usb]
            if photos.count() = 0
                listing = fs.GetDirectoryListing(folder)
                if listing <> invalid and listing.count() > 0
                    if seen = "" then seen = folder + " HAS: " + joinList(listing)
                    for each f in listing
                        dot = 0
                        for i = Len(f) to 1 step -1
                            if Mid(f, i, 1) = "."
                                dot = i
                                exit for
                            end if
                        end for
                        e = ""
                        if dot > 0 then e = LCase(Mid(f, dot + 1))
                        full = folder + "/" + f
                        if Right(folder, 1) = "/" then full = folder + f
                        if e = "jpg" or e = "jpeg" or e = "png"
                            photos.push(full)
                        else if e = "heic" or e = "heif" or e = "webp" or e = "gif" or e = "bmp" or e = "tif" or e = "tiff"
                            others.push(f)
                        end if
                    end for
                end if
            end if
        end for
        if seen.Len() > 160 then seen = Left(seen, 157) + "..."
        if photos.count() > 0
            hand.photo = photos[0]
            report("USB STICK", true, usb + " WITH " + Str(photos.count()).Trim() + " PHOTOS (FIRST: " + photos[0] + ")")
        else if others.count() > 0
            report("USB STICK", false, "FOUND " + joinList(others) + ", BUT THE TV SHOWS ONLY .JPG AND .PNG. " + seen)
        else
            report("USB STICK", false, usb + " FOUND, BUT NO .JPG OR .PNG. " + iif(seen <> "", seen, "THE TV COULDN'T LIST ANY FILES ON IT"))
        end if
    end if

    m.top.handoff = hand
    m.top.done = true
end sub

' The first stream address in a .pls playlist
function plsStream(url as string) as string
    r = http(url, false, 15000)
    if r.code <> 200 then return ""
    for each line in r.body.Split(Chr(10))
        line = line.Trim()
        if LCase(Left(line, 6)) = "file1=" then return Mid(line, 7)
    end for
    return ""
end function

function joinList(a as object) as string
    s = ""
    for each x in a
        if s <> "" then s = s + ", "
        s = s + x
    end for
    if s = "" then s = "NONE"
    return s
end function

function safeStr(v as dynamic) as string
    if v = invalid then return "?"
    if type(v) = "String" or type(v) = "roString" then return v
    return Str(v).Trim()
end function

function iif(c as boolean, a as string, b as string) as string
    if c then return a
    return b
end function
