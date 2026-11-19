sub init()
    m.sh = m.top.findNode("sh")
    m.fg = m.top.findNode("fg")
    m.fontKey = ""
    update()
end sub

sub update()
    if m.top.bold then key = "b" else key = "r"
    key = key + Str(m.top.fontSize).Trim()
    if key <> m.fontKey
        m.fontKey = key
        for each lbl in [m.sh, m.fg]
            f = CreateObject("roSGNode", "Font")
            if m.top.bold then f.uri = "font:BoldSystemFontFile" else f.uri = "font:SystemFontFile"
            f.size = m.top.fontSize
            lbl.font = f
        end for
    end if
    for each lbl in [m.sh, m.fg]
        lbl.text = m.top.text
        lbl.width = m.top.width
        lbl.height = m.top.height
        lbl.horizAlign = m.top.horizAlign
        lbl.wrap = m.top.wrap
        lbl.maxLines = m.top.maxLines
    end for
    m.fg.color = m.top.color
    offset = Int(m.top.fontSize / 16) + 2
    m.sh.translation = [offset, offset]
end sub
