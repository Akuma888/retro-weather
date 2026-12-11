' Fixed location (ZIP 32570). IP lookup is unreliable on Starlink, which
' reports a distant ground station. Return invalid to use the IP lookup instead.
function fixedLocation() as dynamic
    return {city: "Milton", region: "FL", lat: 30.6604, lon: -87.0473}
end function

' METAR stations, nearest first: NAS Whiting Field (Milton), then Pensacola
function metarStations() as string
    return "KNSE,KPNS"
end function

sub init()
    m.top.functionName = "fetch"
end sub

' GET with a 15 s timeout and up to 3 tries; failures are printed to the
' debug console (telnet port 8085)
function httpGet(url as string) as string
    for attempt = 1 to 3
        xfer = CreateObject("roUrlTransfer")
        port = CreateObject("roMessagePort")
        xfer.SetMessagePort(port)
        xfer.SetUrl(url)
        xfer.AddHeader("User-Agent", "RetroWeatherRoku/1.1 (personal TV app)")
        xfer.AddHeader("Accept", "application/geo+json, application/json")
        if LCase(Left(url, 5)) = "https"
            xfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
            xfer.InitClientCertificates()
        end if
        if xfer.AsyncGetToString()
            msg = wait(15000, port)
            if type(msg) = "roUrlEvent"
                code = msg.GetResponseCode()
                if code = 200 then return msg.GetString()
                print "[RetroWeather] try "; attempt; " "; url; " -> "; code; " "; msg.GetFailureReason()
            else
                xfer.AsyncCancel()
                print "[RetroWeather] try "; attempt; " "; url; " -> timeout"
            end if
        end if
        sleep(2000)
    end for
    return ""
end function

function numStr(n as dynamic) as string
    return Str(n).Trim()
end function

function safe(s as dynamic) as string
    if s = invalid then return ""
    return s
end function

sub fetch()
    loc = fixedLocation()
    if loc = invalid
        ' Approximate location from the network's public IP (free, no key)
        geo = ParseJson(httpGet("http://ip-api.com/json/?fields=status,city,region,lat,lon"))
        if geo = invalid
            m.top.error = "CANNOT DETERMINE LOCATION"
            return
        end if
        if geo.status <> "success"
            m.top.error = "CANNOT DETERMINE LOCATION"
            return
        end if
        loc = {city: geo.city, region: geo.region, lat: geo.lat, lon: geo.lon}
    end if

    if m.top.mode = "lite"
        url = "https://api.open-meteo.com/v1/forecast?latitude=" + numStr(loc.lat) + "&longitude=" + numStr(loc.lon)
        url = url + "&current=temperature_2m,weather_code&temperature_unit=fahrenheit&timezone=auto"
        data = ParseJson(httpGet(url))
        if data = invalid
            m.top.error = "WEATHER SERVICE UNAVAILABLE"
            return
        end if
        m.top.result = {loc: loc, current: data.current, alerts: getAlerts(loc)}
        return
    end if

    url = "https://api.open-meteo.com/v1/forecast?latitude=" + numStr(loc.lat) + "&longitude=" + numStr(loc.lon)
    url = url + "&current=temperature_2m,relative_humidity_2m,apparent_temperature,dew_point_2m,is_day,weather_code,precipitation,wind_speed_10m,wind_direction_10m,wind_gusts_10m,wind_speed_120m,wind_direction_120m,pressure_msl,visibility,uv_index"
    url = url + "&hourly=temperature_2m,weather_code,precipitation_probability,is_day&forecast_hours=12"
    url = url + "&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,precipitation_probability_max,uv_index_max,wind_gusts_10m_max,apparent_temperature_max"
    ' The next 2 hours in 15-minute steps, for the rain heads-up
    url = url + "&minutely_15=precipitation&forecast_minutely_15=8"
    url = url + "&temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch&timezone=auto&forecast_days=6"

    data = ParseJson(httpGet(url))
    if data = invalid
        m.top.error = "WEATHER SERVICE UNAVAILABLE"
        return
    end if
    if data.current = invalid or data.daily = invalid
        m.top.error = "WEATHER SERVICE UNAVAILABLE"
        return
    end if

    ' Extras are optional: if one fails, its page shows "--" instead. Each is fetched only when the
    ' screen asks for it (m.top.want); the others come back invalid and the screen keeps its last copy.
    w = m.top.want
    if w = invalid then w = {}
    r = {loc: loc, current: data.current, daily: data.daily, hourly: data.hourly, minutely: data.minutely_15, alerts: getAlerts(loc), fetched: []}
    if wants(w, "metar") then r.metar = getMetar()
    if wants(w, "kp") then r.kp = getKp()
    if wants(w, "aqi") then r.aqi = getAqi(loc)
    if wants(w, "marine") then r.marine = getMarine()
    if wants(w, "surf") then r.surf = getSurf()
    if wants(w, "tropical") then r.tropical = getTropical()
    if wants(w, "regional") then r.regional = getRegional()
    if wants(w, "tides") then r.tides = getTides()
    if wants(w, "tfrs") then r.tfrs = getTfrs(loc)
    if wants(w, "history") then r.history = getHistory(loc)
    for each k in w
        if wants(w, k) then r.fetched.push(k)
    end for
    m.top.result = r
end sub

function wants(w as object, key as string) as boolean
    if not w.DoesExist(key) then return false
    return (type(w[key]) = "roBoolean" or type(w[key]) = "Boolean") and w[key]
end function

' The year's records so far (hottest, coldest, wettest, windiest days) from Open-Meteo's archive
function getHistory(loc as object) as dynamic
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    y = Str(dt.GetYear()).Trim()
    yest = CreateObject("roDateTime")
    yest.FromSeconds(dt.AsSeconds() - 86400)
    ends = Str(yest.GetYear()).Trim() + "-" + Right("0" + Str(yest.GetMonth()).Trim(), 2) + "-" + Right("0" + Str(yest.GetDayOfMonth()).Trim(), 2)
    url = "https://archive-api.open-meteo.com/v1/archive?latitude=" + numStr(loc.lat) + "&longitude=" + numStr(loc.lon) + "&start_date=" + y + "-01-01&end_date=" + ends
    url = url + "&daily=temperature_2m_max,temperature_2m_min,precipitation_sum,wind_gusts_10m_max&temperature_unit=fahrenheit&wind_speed_unit=mph&precipitation_unit=inch&timezone=auto"
    j = ParseJson(httpGet(url))
    if j = invalid then return invalid
    d = j.daily
    if d = invalid then return invalid
    if d.time = invalid then return invalid
    return {
        year: dt.GetYear(),
        hot: topFive(d.time, d.temperature_2m_max, true),
        cold: topFive(d.time, d.temperature_2m_min, false),
        wet: topFive(d.time, d.precipitation_sum, true),
        wind: topFive(d.time, d.wind_gusts_10m_max, true)
    }
end function

' The five highest (or lowest) days, as [{t: "2026-08-18", v: 97.5}, ...]
function topFive(times as object, vals as object, highest as boolean) as object
    list = []
    if vals = invalid then return list
    for i = 0 to times.count() - 1
        if vals[i] <> invalid
            if highest then key = -vals[i] else key = vals[i]
            list.push({t: times[i], v: vals[i], k: key})
        end if
    end for
    list.SortBy("k")
    out = []
    for i = 0 to 4
        if i < list.count() then out.push({t: list[i].t, v: list[i].v})
    end for
    return out
end function

' ---------- regional observations, tides, flight restrictions ----------

' Nearby towns for the Regional Observations page: name, latitude, longitude
function regionTowns() as object
    return [
        ["MILTON", 30.6324, -87.0397], ["PACE", 30.5994, -87.1611], ["PENSACOLA", 30.4213, -87.2169],
        ["GULF BREEZE", 30.3571, -87.1639], ["PENSACOLA BEACH", 30.3330, -87.1420], ["NAVARRE", 30.4016, -86.8636],
        ["CRESTVIEW", 30.7621, -86.5705], ["FORT WALTON BEACH", 30.4058, -86.6188], ["MOBILE, AL", 30.6954, -88.0399]
    ]
end function

' Current conditions in all the towns with one Open-Meteo request
function getRegional() as dynamic
    towns = regionTowns()
    lats = []
    lons = []
    for each t in towns
        lats.push(numStr(t[1]))
        lons.push(numStr(t[2]))
    end for
    url = "https://api.open-meteo.com/v1/forecast?latitude=" + lats.Join(",") + "&longitude=" + lons.Join(",")
    url = url + "&current=temperature_2m,weather_code,is_day,wind_speed_10m,wind_direction_10m&temperature_unit=fahrenheit&wind_speed_unit=mph&timezone=auto"
    j = ParseJson(httpGet(url))
    if j = invalid then return invalid
    if type(j) <> "roArray" then return invalid
    if j.count() <> towns.count() then return invalid
    out = []
    for i = 0 to towns.count() - 1
        c = j[i].current
        if c = invalid then c = {}
        c.name = towns[i][0]
        out.push(c)
    end for
    return out
end function

' NOAA tide predictions for Pensacola (station 8729840): highs and lows for four days,
' and the hourly water level for today, in feet above MLLW
function getTides() as dynamic
    dt = CreateObject("roDateTime")
    dt.ToLocalTime()
    day = Str(dt.GetYear()).Trim() + Right("0" + Str(dt.GetMonth()).Trim(), 2) + Right("0" + Str(dt.GetDayOfMonth()).Trim(), 2)
    base = "https://api.tidesandcurrents.noaa.gov/api/prod/datagetter?product=predictions&application=RetroWeather&datum=MLLW&station=8729840&time_zone=lst_ldt&units=english&format=json&begin_date=" + day
    hilo = ParseJson(httpGet(base + "&range=96&interval=hilo"))
    hourly = ParseJson(httpGet(base + "&range=24&interval=h"))
    if hilo = invalid or hourly = invalid then return invalid
    if hilo.predictions = invalid or hourly.predictions = invalid then return invalid
    events = []
    for each p in hilo.predictions
        events.push({t: safe(p.t), v: Val(safe(p.v)), type: safe(p.type)})
    end for
    levels = []
    for each p in hourly.predictions
        levels.push(Val(safe(p.v)))
    end for
    return {events: events, levels: levels}
end function

' FAA temporary flight restrictions within 40 miles: shapes from the FAA TFR map service,
' start and end times (UTC seconds; 0 = not given) from each NOTAM.
' The service is asked only for restrictions near here (a bounding box), not the whole country.
function getTfrs(loc as object) as dynamic
    bbox = numStr(loc.lon - 0.95) + "," + numStr(loc.lat - 0.8) + "," + numStr(loc.lon + 0.95) + "," + numStr(loc.lat + 0.8) + ",EPSG:4326"
    j = ParseJson(httpGet("https://tfr.faa.gov/geoserver/TFR/ows?service=WFS&version=1.1.0&request=GetFeature&typeName=TFR:V_TFR_LOC&outputFormat=application/json&bbox=" + bbox))
    if j = invalid then return invalid
    if j.features = invalid then return invalid
    near = []
    for each f in j.features
        p = f.properties
        g = f.geometry
        if p <> invalid and g <> invalid
            ring = invalid
            if g.type = "Polygon" then ring = g.coordinates[0]
            if g.type = "MultiPolygon" then ring = g.coordinates[0][0]
            if ring <> invalid
                d = ringDistanceMi(ring, loc.lat, loc.lon)
                if d <= 40
                    parts = safe(p.TITLE).Split(",")
                    place = parts[0]
                    if parts.count() > 1 then place = place + "," + parts[1]
                    clat = 0
                    clon = 0
                    for each pt in ring
                        clon = clon + pt[0]
                        clat = clat + pt[1]
                    end for
                    near.push({id: safe(p.NOTAM_KEY).Split("-")[0], place: UCase(place.Trim()), dist: d, clat: clat / ring.count(), clon: clon / ring.count(), start: 0, ends: 0})
                end if
            end if
        end if
    end for
    now = CreateObject("roDateTime").AsSeconds()
    out = []
    for i = 0 to near.count() - 1
        t = near[i]
        if i < 6
            xml = httpGet("https://tfr.faa.gov/download/detail_" + t.id.Replace("/", "_") + ".xml")
            t.start = xmlTime(xml, "dateEffective")
            t.ends = xmlTime(xml, "dateExpire")
        end if
        ' Drop ones already over
        if t.ends = 0 or t.ends > now then out.push(t)
    end for
    ' Soonest first
    out.SortBy("start")
    return out
end function

' First <tag>2026-11-16T14:00:00</tag> in the NOTAM, as UTC seconds (0 if missing)
function xmlTime(xml as string, tag as string) as integer
    found = CreateObject("roRegex", "<" + tag + ">([^<]+)<", "").Match(xml)
    if found.count() < 2 then return 0
    dt = CreateObject("roDateTime")
    dt.FromISO8601String(Left(found[1], 19))
    return dt.AsSeconds()
end function

' Miles from a point to a TFR outline (0 when inside it)
function ringDistanceMi(ring as object, lat as float, lon as float) as float
    best = 99999.0
    inside = false
    n = ring.count()
    k = n - 1
    for i = 0 to n - 1
        xi = ring[i][0]
        yi = ring[i][1]
        xk = ring[k][0]
        yk = ring[k][1]
        if (yi > lat) <> (yk > lat)
            if lon < (xk - xi) * (lat - yi) / (yk - yi) + xi then inside = not inside
        end if
        d = taskDistanceMi(lat, lon, yi, xi)
        if d < best then best = d
        k = i
    end for
    if inside then return 0
    return best
end function

function taskDistanceMi(lat1 as float, lon1 as float, lat2 as float, lon2 as float) as float
    rad = 3.14159265 / 180
    dLat = (lat2 - lat1) * rad
    dLon = (lon2 - lon1) * rad
    a = Sin(dLat / 2) * Sin(dLat / 2) + Cos(lat1 * rad) * Cos(lat2 * rad) * Sin(dLon / 2) * Sin(dLon / 2)
    if a >= 1 then return 12436.0
    return 3958.8 * 2 * Atn(Sqr(a) / Sqr(1 - a))
end function

' ---------- air quality, beaches, tropics ----------

' US AQI from Open-Meteo (pollen data there covers Europe only)
function getAqi(loc as object) as dynamic
    j = ParseJson(httpGet("https://air-quality-api.open-meteo.com/v1/air-quality?latitude=" + numStr(loc.lat) + "&longitude=" + numStr(loc.lon) + "&current=us_aqi&timezone=auto"))
    if j = invalid then return invalid
    if j.current = invalid then return invalid
    return j.current.us_aqi
end function

' Waves and water temperature at the two nearest Gulf beaches
function getMarine() as dynamic
    beaches = {pcola: "30.333,-87.142", navarre: "30.376,-86.865"}
    out = {}
    for each key in beaches
        ll = beaches[key].Split(",")
        url = "https://marine-api.open-meteo.com/v1/marine?latitude=" + ll[0] + "&longitude=" + ll[1]
        url = url + "&current=wave_height,wave_period,sea_surface_temperature&length_unit=imperial&temperature_unit=fahrenheit&timezone=auto"
        j = ParseJson(httpGet(url))
        if j <> invalid then out[key] = j.current
    end for
    return out
end function

' NWS Mobile surf zone forecast for the Escambia / Santa Rosa / Okaloosa beaches
function getSurf() as dynamic
    list = ParseJson(httpGet("https://api.weather.gov/products/types/SRF/locations/MOB"))
    if list = invalid then return invalid
    graph = list["@graph"]
    if graph = invalid then return invalid
    if graph.count() = 0 then return invalid
    newest = graph[0]
    ' Off season or stale: only use a forecast from the last 36 hours
    issued = CreateObject("roDateTime")
    issued.FromISO8601String(Left(safe(newest.issuanceTime), 19))
    if CreateObject("roDateTime").AsSeconds() - issued.AsSeconds() > 36 * 3600 then return {stale: true}
    prod = ParseJson(httpGet("https://api.weather.gov/products/" + safe(newest.id)))
    if prod = invalid then return invalid
    text = safe(prod.productText)
    start = Instr(1, UCase(text), "SANTA ROSA COASTAL")
    if start = 0 then return invalid
    finish = Instr(start, text, "$$")
    if finish = 0 then finish = Len(text)
    seg = Mid(text, start, finish - start)
    return {
        stale: false,
        period: srfField(seg, "\n\.([A-Z ]+)\.\.\."),
        rip: srfField(seg, "Rip Current Risk\*?\.+\s*([A-Za-z ]+)"),
        surf: srfField(seg, "Surf Height\.+\s*([^\n]+)"),
        tidePcola: srfField(seg, "Pensacola Pass\.+\s*([^\n]+)"),
        tideNavarre: srfField(seg, "Navarre Beach\.+\s*([^\n]+)")
    }
end function

function srfField(text as string, pattern as string) as string
    found = CreateObject("roRegex", pattern, "i").Match(text)
    if found.count() < 2 then return ""
    v = UCase(found[1].Trim())
    if Right(v, 1) = "." then v = Left(v, Len(v) - 1)
    return CreateObject("roRegex", " FEET \(MLLW\)", "").ReplaceAll(v, " FT")
end function

' Active Atlantic storms and the National Hurricane Center 7-day outlook
function getTropical() as dynamic
    out = {storms: [], outlook: [], noneExpected: false}
    j = ParseJson(httpGet("https://www.nhc.noaa.gov/CurrentStorms.json"))
    if j <> invalid
        if j.activeStorms <> invalid
            for each s in j.activeStorms
                if LCase(Left(safe(s.id), 2)) = "al" then out.storms.push(s)
            end for
        end if
    end if
    rss = httpGet("https://www.nhc.noaa.gov/xml/TWOAT.xml")
    a = Instr(1, rss, "<![CDATA[")
    b = Instr(a + 1, rss, "]]>")
    if a > 0 and b > a
        body = Mid(rss, a + 9, b - a - 9)
        body = CreateObject("roRegex", "<br\s*/?>", "i").ReplaceAll(body, Chr(10))
        if Instr(1, LCase(body), "formation is not expected") > 0 then out.noneExpected = true
        current = invalid
        for each raw in body.Split(Chr(10))
            line = raw.Trim()
            if Right(line, 1) = ":" and Len(line) < 70 and Left(line, 7) <> "For the"
                current = {area: UCase(Left(line, Len(line) - 1)), two: "", seven: ""}
                out.outlook.push(current)
            else if current <> invalid
                c48 = CreateObject("roRegex", "through 48 hours\.\.\.([a-z]+)\.\.\.(.+) percent", "i").Match(line)
                c7 = CreateObject("roRegex", "through 7 days\.\.\.([a-z]+)\.\.\.(.+) percent", "i").Match(line)
                if c48.count() > 2 then current.two = UCase(c48[1] + " " + c48[2] + "%")
                if c7.count() > 2 then current.seven = UCase(c7[1] + " " + c7[2] + "%")
            end if
        end for
    end if
    return out
end function

' Active National Weather Service alerts for this exact point
function getAlerts(loc as object) as dynamic
    j = ParseJson(httpGet("https://api.weather.gov/alerts/active?point=" + numStr(loc.lat) + "," + numStr(loc.lon)))
    if j = invalid then return invalid
    list = []
    if j.features = invalid then return list
    for each f in j.features
        p = f.properties
        if p <> invalid
            ends = p.ends
            if ends = invalid then ends = p.expires
            list.push({
                id: safe(p.id),
                event: safe(p.event),
                severity: safe(p.severity),
                headline: safe(p.headline),
                desc: safe(p.description),
                expires: safe(ends)
            })
        end if
    end for
    return list
end function

' Latest METAR from the nearest reporting airport
function getMetar() as dynamic
    j = ParseJson(httpGet("https://aviationweather.gov/api/data/metar?ids=" + metarStations() + "&format=json"))
    if j = invalid then return invalid
    if type(j) <> "roArray" then return invalid
    if j.count() = 0 then return invalid
    for each id in metarStations().Split(",")
        for each s in j
            if safe(s.icaoId) = id then return s
        end for
    end for
    return j[0]
end function

' Planetary K-index from NOAA SWPC (geomagnetic activity, affects GPS)
function getKp() as dynamic
    j = ParseJson(httpGet("https://services.swpc.noaa.gov/products/noaa-planetary-k-index.json"))
    if j = invalid then return invalid
    if type(j) <> "roArray" then return invalid
    if j.count() = 0 then return invalid
    row = j[j.count() - 1]
    if type(row) = "roAssociativeArray" then return row.Kp
    if type(row) = "roArray" then return Val(row[1])
    return invalid
end function
