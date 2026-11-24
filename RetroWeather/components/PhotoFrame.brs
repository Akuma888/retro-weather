' Photo Frame. M1: finds the photos on the USB stick (in PhotoTask) and the slides in the office
' config, and shows the first photo. The slideshow itself comes in M4.

sub init()
    f = officeFrame(m.top, "PHOTO FRAME", "0x1E4A8CFF")
    m.clock = f.clock
    m.clockTimer = m.top.findNode("clockTimer")
    m.clockTimer.observeField("fire", "onClock")
    m.clockTimer.control = "start"

    t = oLabel(m.top, 180, 240, 48, "0xFFE14AFF", 1560, "center")
    t.text = "COMING IN M4"
    m.info = oLabel(m.top, 200, 320, 34, "0xFFFFFFFF", 760)
    m.info.wrap = true
    m.info.height = 480
    m.info.maxLines = 12
    m.info.text = "LOOKING FOR PHOTOS ON THE USB STICK..."
    ' The file system can only be read from a task (reading it here froze the TV)
    m.photoTask = CreateObject("roSGNode", "PhotoTask")
    m.photoTask.observeField("photos", "onPhotos")
    m.photoTask.control = "RUN"
    m.top.setFocus(true)
end sub

sub onClock()
    officeTick(m.clock)
end sub

sub onPhotos()
    photos = m.photoTask.photos
    if photos = invalid then photos = []
    slides = cfgList(officeConfig(), "slides")
    lines = "A SLIDESHOW OF PHOTOS FROM A USB STICK, MIXED WITH SLIDES FROM THE OFFICE CONFIG FILE." + Chr(10) + Chr(10)
    if photos.count() > 0
        lines = lines + "USB STICK: " + Str(photos.count()).Trim() + " PHOTOS FOUND."
    else
        lines = lines + "USB STICK: NO PHOTOS FOUND. PUT .JPG OR .PNG FILES IN A PHOTOS FOLDER OR AT THE TOP OF THE STICK."
    end if
    lines = lines + Chr(10) + "SLIDES IN THE CONFIG: " + Str(slides.count()).Trim()
    m.info.text = lines
    if photos.count() > 0
        oBox(m.top, 1000, 316, 728, 488, "0x000000FF")
        p = m.top.createChild("Poster")
        p.translation = [1004, 320]
        p.width = 720
        p.height = 480
        p.loadDisplayMode = "scaleToFit"
        p.loadWidth = 720
        p.loadHeight = 480
        p.uri = photos[0]
    end if
end sub

function settingsRows() as object
    return [
        {label: "SECONDS PER SLIDE", key: "frame_secs", choices: ["8", "15", "30", "60"], value: settingGet("frame_secs", "15")},
        {label: "SHUFFLE", key: "frame_shuffle", choices: ["ON", "OFF"], value: settingGet("frame_shuffle", "ON")},
        {label: "PHOTOS COME FROM", key: "", info: true, value: "USB STICK"}
    ]
end function

sub onSettingSaved(key as string, value as string)
end sub

sub onSettingAction(key as string)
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
    if m.photoTask <> invalid then m.photoTask.control = "STOP"
    return true
end function
