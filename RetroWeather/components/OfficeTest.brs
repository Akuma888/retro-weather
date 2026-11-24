' Office apps, milestone M0: the test screen. The task does the network and USB checks; this screen
' adds a row for each, then tries the things that need the screen itself: playing each radio stream
' and showing a USB photo.

sub init()
    m.rows = m.top.findNode("rows")
    m.status = m.top.findNode("status")
    m.player = m.top.findNode("player")
    m.photo = m.top.findNode("photo")
    m.photoFrame = m.top.findNode("photoFrame")
    m.listenTimer = m.top.findNode("listenTimer")
    m.count = 0
    m.passed = 0
    m.streams = []

    m.task = CreateObject("roSGNode", "OfficeTestTask")
    m.task.observeField("row", "onRow")
    m.task.observeField("done", "onTaskDone")
    m.task.control = "RUN"
end sub

' One row: name, PASS or FAIL, and the detail. Two columns once the first fills up.
sub addRow(name as string, ok as boolean, detail as string)
    col = m.count \ 13
    y = (m.count mod 13) * 64
    x = col * 900
    g = m.rows.createChild("Group")
    g.translation = [x, y]
    mark = sl(g, 0, 0, 30, true, 0)
    if ok
        mark.text = "PASS"
        mark.color = "0x5BE37DFF"
        m.passed = m.passed + 1
    else
        mark.text = "FAIL"
        mark.color = "0xFF5A4AFF"
    end if
    nm = sl(g, 100, 0, 30, true, 0)
    nm.color = "0xFFE14AFF"
    nm.text = name
    dt = sl(g, 100, 34, 22, false, 780)
    dt.color = "0xFFFFFFFF"
    dt.text = detail
    m.count = m.count + 1
    m.status.text = Str(m.passed).Trim() + " OF " + Str(m.count).Trim() + " PASSED SO FAR..."
end sub

' A drop-shadow label, the same component Retro Weather uses
function sl(parent as object, x as float, y as float, size as integer, bold as boolean, width as float) as object
    l = parent.createChild("ShadowLabel")
    l.translation = [x, y]
    l.fontSize = size
    l.bold = bold
    l.width = width
    return l
end function

sub onRow()
    r = m.task.row
    if r <> invalid and r.name <> invalid then addRow(r.name, r.ok, r.detail)
end sub

' The task is finished: now listen to each stream for a few seconds, and show the photo
sub onTaskDone()
    h = m.task.handoff
    if h = invalid then h = {}
    if h.mp3 <> invalid and h.mp3 <> "" then m.streams.push({name: "RADIO PLAYS (MP3 STREAM)", url: h.mp3, format: "mp3"})
    if h.aac <> invalid and h.aac <> "" then m.streams.push({name: "RADIO PLAYS (AAC STREAM)", url: h.aac, format: "es.aac-adts"})
    if h.photo <> invalid and h.photo <> ""
        m.photoFrame.visible = true
        m.photo.observeField("loadStatus", "onPhoto")
        m.photo.uri = h.photo
    end if
    m.player.observeField("state", "onPlayerState")
    m.listenTimer.observeField("fire", "onListened")
    nextStream()
end sub

sub onPhoto()
    s = m.photo.loadStatus
    if s = "ready"
        addRow("USB PHOTO SHOWS", true, "THE FIRST PHOTO LOADED (SEE THE CORNER)")
    else if s = "failed"
        addRow("USB PHOTO SHOWS", false, "THE PHOTO WAS FOUND BUT WOULDN'T LOAD")
    end if
end sub

sub nextStream()
    if m.streams.count() = 0
        m.player.control = "stop"
        m.status.text = "DONE: " + Str(m.passed).Trim() + " OF " + Str(m.count).Trim() + " PASSED"
        print "[OfficeTest] done: "; m.passed; " of "; m.count; " passed"
        return
    end if
    m.current = m.streams.Shift()
    m.heard = false
    m.status.text = "LISTEN: PLAYING " + m.current.name + "..."
    c = CreateObject("roSGNode", "ContentNode")
    c.url = m.current.url
    c.streamFormat = m.current.format
    m.player.content = c
    m.player.control = "play"
    m.listenTimer.control = "start"
end sub

sub onPlayerState()
    if m.current = invalid then return
    print "[OfficeTest] audio state: "; m.player.state
    if m.player.state = "playing" then m.heard = true
    if m.player.state = "error"
        m.listenTimer.control = "stop"
        addRow(m.current.name, false, "THE TV COULDN'T PLAY IT: " + safeText(m.player.errorMsg))
        m.player.control = "stop"
        m.current = invalid
        nextStream()
    end if
end sub

sub onListened()
    if m.current = invalid then return
    if m.heard then addRow(m.current.name, true, "PLAYED FOR 12 SECONDS (YOU SHOULD HAVE HEARD IT)") else addRow(m.current.name, false, "STILL NOT PLAYING AFTER 12 SECONDS (STATE: " + UCase(m.player.state) + ")")
    m.player.control = "stop"
    m.current = invalid
    nextStream()
end sub

function safeText(s as dynamic) as string
    if s = invalid or s = "" then return "NO REASON GIVEN"
    return UCase(s)
end function

' Called by the Launcher before it removes this screen
function shutdown() as dynamic
    m.listenTimer.control = "stop"
    m.player.control = "stop"
    if m.task <> invalid then m.task.control = "STOP"
    return true
end function
