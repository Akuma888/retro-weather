' Retro Radio's network work. Every result is an associative array in m.top.result.

sub init()
    m.top.functionName = "run"
end sub

sub run()
    mode = m.top.mode
    if mode = "somafm"
        m.top.result = somaStations()
    else if mode = "song"
        m.top.result = somaSong(m.top.arg)
    else if mode = "search"
        m.top.result = browse(m.top.arg)
    else if mode = "pls"
        m.top.result = {url: plsStream(m.top.arg)}
    end if
end sub

function getText(url as string, timeoutMs as integer) as string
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
    if not xfer.AsyncGetToString() then return ""
    msg = wait(timeoutMs, port)
    if type(msg) <> "roUrlEvent"
        xfer.AsyncCancel()
        return ""
    end if
    if msg.GetResponseCode() <> 200 then return ""
    return msg.GetString()
end function

' SomaFM's stations, most listeners first. Each plays from its highest-quality MP3 playlist.
function somaStations() as object
    j = ParseJson(getText("https://somafm.com/channels.json", 20000))
    if j = invalid or j.channels = invalid then return {error: "COULDN'T REACH SOMAFM"}
    list = []
    for each c in j.channels
        pls = ""
        for each p in c.playlists
            if pls = "" and p.format = "mp3" then pls = p.url
        end for
        if pls <> ""
            n = 0
            if c.listeners <> invalid then n = Int(Val(c.listeners))
            list.push({id: c.id, name: UCase(c.title), genre: UCase(asText(c.genre).Replace("|", ", ")), listeners: n, image: asText(c.largeimage), pls: pls, format: "mp3", note: oneLine(UCase(asText(c.description)))})
        end if
    end for
    ' Most listeners first (a simple insertion sort; about 50 stations)
    for i = 1 to list.count() - 1
        k = i
        while k > 0 and list[k - 1].listeners < list[k].listeners
            tmp = list[k - 1]
            list[k - 1] = list[k]
            list[k] = tmp
            k = k - 1
        end while
    end for
    return {stations: list}
end function

' The song playing now on a SomaFM station
function somaSong(id as string) as object
    j = ParseJson(getText("https://somafm.com/songs/" + id + ".json", 10000))
    if j = invalid or j.songs = invalid or j.songs.count() = 0 then return {id: id, artist: "", title: ""}
    s = j.songs[0]
    return {id: id, artist: UCase(asText(s.artist)), title: UCase(asText(s.title))}
end function

' Radio Browser: the 40 most-played stations for a genre that use formats the TV plays (MP3, AAC, HLS)
function browse(tag as string) as object
    url = "https://de1.api.radio-browser.info/json/stations/search?tag=" + tag + "&limit=80&hidebroken=true&order=clickcount&reverse=true"
    j = ParseJson(getText(url, 20000))
    if j = invalid then return {error: "COULDN'T REACH THE STATION DIRECTORY"}
    list = []
    for each s in j
        codec = UCase(asText(s.codec))
        u = asText(s.url_resolved)
        fmt = ""
        if (s.hls <> invalid and s.hls = 1) or LCase(Right(u, 5)) = ".m3u8"
            fmt = "hls"
        else if codec = "MP3"
            fmt = "mp3"
        else if codec = "AAC" or codec = "AAC+"
            fmt = "es.aac-adts"
        end if
        if fmt <> "" and u <> "" and list.count() < 40
            where = UCase(asText(s.countrycode))
            kbps = ""
            if s.bitrate <> invalid and s.bitrate > 0 then kbps = asText(s.bitrate) + " KBPS"
            list.push({id: "rb:" + asText(s.stationuuid), name: oneLine(UCase(asText(s.name)).Trim()), genre: UCase(tag), listeners: 0, image: "", pls: "", url: u, format: fmt, note: (where + "  " + codec + " " + kbps).Trim()})
        end if
    end for
    if list.count() = 0 then return {error: "NO PLAYABLE STATIONS FOR " + UCase(tag)}
    return {stations: list}
end function

' The first File1= line of a .pls playlist
function plsStream(url as string) as string
    for each line in getText(url, 15000).Split(Chr(10))
        line = line.Trim()
        if LCase(Left(line, 6)) = "file1=" then return Mid(line, 7)
    end for
    return ""
end function

function asText(v as dynamic) as string
    if v = invalid then return ""
    if type(v) = "String" or type(v) = "roString" then return v
    return Str(v).Trim()
end function

function oneLine(s as string) as string
    s = s.Replace(Chr(10), " ").Replace(Chr(13), " ")
    if Len(s) > 64 then s = Left(s, 61) + "..."
    return s
end function
