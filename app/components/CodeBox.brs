' The code's box: SIX CELLS ACROSS, as ReaderTizen's PadBox.ts (Epubunum's ui-design-3.md 5).
' Left / Right: the cell, the first and the last are ends. Up / Down: its number, 9 and 0
' next to each other. The numbers are never logged.

' The cells made.
sub init()
    m.numbers = [0, 0, 0, 0, 0, 0]
    m.at = 0
    m.set = false
    m.boxes = []
    m.labels = []
    cells = m.top.findNode("cells")
    for i = 0 to 5
        x = i * 144
        if i >= 3 then x += 24
        cell = cells.createChild("Rectangle")
        cell.width = 124
        cell.height = 180
        cell.translation = [x, 0]
        label = cells.createChild("Label")
        label.width = 124
        label.height = 180
        label.translation = [x, 0]
        label.horizAlign = "center"
        label.vertAlign = "center"
        label.font = "font:ExtraLargeBoldSystemFont"
        m.boxes.Push(cell)
        m.labels.Push(label)
    end for
    m.first = "It shows six numbers now. Set the same ones here."
    m.top.focusable = true
    show()
end sub

' Whom it pairs with.
sub onName()
    m.top.findNode("title").text = "Pair with " + m.top.name
    m.top.findNode("line").text = m.first
end sub

' What is said of the last try.
sub onHint()
    if m.top.hint <> "" then m.top.findNode("line").text = m.top.hint
end sub

' The numbers, and which cell is the one.
sub show()
    for i = 0 to 5
        m.labels[i].text = m.numbers[i].ToStr()
        if i = m.at
            m.boxes[i].color = "0xFFBE2EFF"
            m.labels[i].color = "0x1C3454FF"
        else
            m.boxes[i].color = "0x1C3454FF"
            m.labels[i].color = "0xFFFFFFFF"
        end if
    end for
end sub

' A key of the remote; Back is the screen's behind it.
function onKeyEvent(key as string, press as boolean) as boolean
    if key = "back" then return false
    if not press then return true
    if key = "left" and m.at > 0
        m.at--
    else if key = "right" and m.at < 5
        m.at++
    else if key = "up" or key = "down"
        by = 1
        if key = "down" then by = 9
        m.numbers[m.at] = (m.numbers[m.at] + by) mod 10
        m.set = true
        m.top.findNode("line").text = m.first
    else if key = "OK"
        if not m.set
            m.top.findNode("line").text = "Set the six numbers first: Up and Down change one, Left and Right go to the next."
            return true
        end if
        code = ""
        for each n in m.numbers
            code += n.ToStr()
        end for
        m.top.code = code
    end if
    show()
    return true
end function
