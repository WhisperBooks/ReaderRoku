' A menu's panel (MenuPanel.xml): its rows drawn, the one chosen kept.

' Nothing chosen yet.
sub init()
    m.at = 0
    m.list = m.top.findNode("list")
    m.bar = m.top.findNode("bar")
end sub

' The rows drawn; the row chosen before is looked for by its key.
sub show()
    m.top.findNode("title").text = m.top.title
    rows = m.top.rows
    if rows = invalid or rows.Count() = 0 then return
    for i = 0 to rows.Count() - 1
        if rows[i].key = m.top.chosen then m.at = i
    end for
    if m.at >= rows.Count() then m.at = rows.Count() - 1
    m.top.chosen = rows[m.at].key
    m.list.removeChildrenIndex(m.list.getChildCount(), 0)
    for i = 0 to rows.Count() - 1
        colour = "0xFFFFFFFF"
        if i = m.at then colour = "0x1C3454FF"
        y = 230 + i * 80
        put(rows[i].text, "left", y, colour)
        if rows[i].value <> invalid then put(rows[i].value, "right", y, colour)
    end for
    m.bar.translation = [1190, 230 + m.at * 80]
end sub

' A row's text at one of its sides.
sub put(text as string, side as string, y as integer, colour as string)
    label = m.list.createChild("Label")
    label.translation = [1220, y]
    label.width = 640
    label.height = 72
    label.vertAlign = "center"
    label.horizAlign = side
    label.font = "font:MediumSystemFont"
    label.color = colour
    label.text = text
end sub

' Up or down; the first and the last are ends.
sub onMove()
    rows = m.top.rows
    at = m.at + m.top.move
    if rows = invalid or at < 0 or at >= rows.Count() then return
    m.at = at
    m.top.chosen = rows[at].key
    show()
end sub
