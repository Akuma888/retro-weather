' The office apps' settings menu

sub init()
    m.sel = 0
    m.items = []
end sub

sub build()
    m.top.removeChildrenIndex(m.top.getChildCount(), 0)
    m.items = []
    rows = m.top.rows
    if rows = invalid then rows = []
    h = 170 + rows.count() * 70
    top = Int((1080 - h) / 2)
    oBox(m.top, 0, 0, 1920, 1080, "0x000000A0")
    oBox(m.top, 356, top - 4, 1208, h + 8, "0xFFC83CFF")
    oBox(m.top, 360, top, 1200, h, "0x0A1450FF")
    t = oLabel(m.top, 360, top + 22, 48, "0xFFE14AFF", 1200, "center")
    t.text = "SETTINGS"
    m.bar = oBox(m.top, 380, 0, 1160, 62, "0x2A3AB0FF")
    for i = 0 to rows.count() - 1
        y = top + 100 + i * 70
        lbl = oLabel(m.top, 410, y + 10, 34, "0xFFFFFFFF", 640)
        lbl.text = rows[i].label
        vl = oLabel(m.top, 1000, y + 10, 34, "0x7FE3FFFF", 520, "right")
        m.items.push({row: rows[i], y: y, vl: vl})
        showValue(i)
    end for
    hint = oLabel(m.top, 360, top + h - 52, 26, "0x8FB6FFFF", 1200, "center")
    hint.text = "UP/DOWN PICKS  -  LEFT/RIGHT OR OK CHANGES  -  BACK CLOSES"
    m.sel = 0
    moveBar()
end sub

sub showValue(i as integer)
    it = m.items[i]
    r = it.row
    if isOn(r.action)
        it.vl.text = "OK >"
    else if isOn(r.info)
        it.vl.text = r.value
    else
        it.vl.text = "<  " + r.value + "  >"
    end if
end sub

sub moveBar()
    if m.items.count() = 0 then return
    m.bar.translation = [380, m.items[m.sel].y]
end sub

' Next (dir = 1) or previous (dir = -1) choice for the selected row
sub change(dir as integer)
    it = m.items[m.sel]
    r = it.row
    if isOn(r.info) then return
    if isOn(r.action)
        m.top.changed = {key: r.key, action: true}
        return
    end if
    idx = 0
    for i = 0 to r.choices.count() - 1
        if r.choices[i] = r.value then idx = i
    end for
    n = r.choices.count()
    idx = (idx + dir + n) mod n
    r.value = r.choices[idx]
    showValue(m.sel)
    m.top.changed = {key: r.key, value: r.value}
end sub

function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return true
    if key = "up"
        if m.sel > 0 then m.sel = m.sel - 1
        moveBar()
    else if key = "down"
        if m.sel < m.items.count() - 1 then m.sel = m.sel + 1
        moveBar()
    else if key = "left"
        change(-1)
    else if key = "right" or key = "OK"
        change(1)
    else if key = "back"
        m.top.closed = true
    end if
    return true
end function
