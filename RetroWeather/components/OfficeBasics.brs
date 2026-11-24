' Basics shared by the Launcher, the office apps and their settings menu:
' the office config file, settings saved on the TV, and drawing helpers.

' The office config file packaged with the Launcher: office.local.json (yours, kept out of git),
' or the committed sample office.example.json. Adds .source to say which one was read.
function officeConfig() as object
    for each f in ["pkg:/office.local.json", "pkg:/office.example.json"]
        s = ReadAsciiFile(f)
        if s <> ""
            j = ParseJson(s)
            if j <> invalid
                j.source = Mid(f, 6)
                return j
            end if
            print "[Office] couldn't read "; f; " (is it valid JSON?)"
        end if
    end for
    return {source: "NONE"}
end function

function cfgList(cfg as object, key as string) as object
    v = cfg[key]
    if v = invalid or type(v) <> "roArray" then return []
    return v
end function

' Settings saved on the TV, as strings
function settingGet(key as string, fallback as string) as string
    r = CreateObject("roRegistrySection", "OfficeApps")
    if r.Exists(key) then return r.Read(key)
    return fallback
end function

sub settingSet(key as string, value as string)
    r = CreateObject("roRegistrySection", "OfficeApps")
    r.Write(key, value)
    r.Flush()
end sub

' A drop-shadow label (the same component Retro Weather uses)
function oLabel(parent as object, x as float, y as float, size as integer, color as string, width = 0 as float, align = "left" as string) as object
    l = parent.createChild("ShadowLabel")
    l.translation = [x, y]
    l.fontSize = size
    l.color = color
    l.width = width
    l.horizAlign = align
    return l
end function

function oBox(parent as object, x as float, y as float, w as float, h as float, color as string) as object
    r = parent.createChild("Rectangle")
    r.translation = [x, y]
    r.width = w
    r.height = h
    r.color = color
    return r
end function

' True only for an actual true (a missing field is treated as false)
function isOn(v as dynamic) as boolean
    if v = invalid then return false
    if type(v) <> "Boolean" and type(v) <> "roBoolean" then return false
    return v
end function
