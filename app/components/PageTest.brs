' The test of ReaderRoku's zip 01 (notes/Roku.md): pages laid out word by word, and the
' word that is heard lit. All of it runs on the render thread; it says in the log what
' each part took.

' The screen's fields and children taken, the ways a sound may be played listed.
sub init()
    m.lit = m.top.findNode("lit")
    m.page = m.top.findNode("page")
    m.status = m.top.findNode("status")
    m.tick = m.top.findNode("tick")
    m.patience = m.top.findNode("patience")
    m.top.findNode("keys").text = "OK play / pause     Left Right 10 s     Up Down the light earlier / later     * text size     Back leaves"

    m.sizes = [36, 44, 54, 66]
    m.sizeAt = 1
    ' the page's edges
    m.left = 160
    m.right = 1760
    m.top_ = 90
    m.bottom = 930

    m.words = []
    m.pages = []
    m.pageAt = -1
    m.litAt = -1
    m.pageCount = 0
    ' the light is moved by this many ms (Up: earlier)
    m.shift = 0

    ' which player and file: the next is tried when one gives nothing (zip 01 had four;
    ' the first played, 2026-12-30)
    m.ways = [
        { node: "Audio", url: "pkg:/audio/words.m4a" }
    ]
    m.wayAt = -1
    m.player = invalid
    m.state = "none"
    ' the time heard: the player's last word, and a clock from there
    m.base = 0.0
    m.clock = CreateObject("roTimespan")
    m.asked = CreateObject("roTimespan")
    m.heard = false
    ' nothing plays: the light by the clock alone
    m.silent = false
    clearDrift()
    ' how often the screen's timer comes
    m.gap = CreateObject("roTimespan")
    m.ticks = 0
    m.gapMost = 0

    m.tick.observeField("fire", "onTick")
    m.patience.observeField("fire", "onPatience")
    m.top.focusable = true
end sub

' The words are here: how text is measured is tried out, the pages laid, the sound begun.
sub onWords()
    m.words = m.top.words
    if m.words = invalid or m.words.Count() = 0 then return
    tryLabels("SimpleLabel")
    tryLabels("Label")
    layOut()
    showPage(0)
    m.tick.control = "start"
    nextWay()
end sub

' A label for a word in the size now: its kind is SimpleLabel or Label.
function wordLabel(kind as string, word as object, size as integer) as object
    uri = "pkg:/fonts/Gelasio-Regular.ttf"
    if word.i then uri = "pkg:/fonts/Gelasio-Italic.ttf"
    node = CreateObject("roSGNode", kind)
    if kind = "SimpleLabel"
        node.fontUri = uri
        node.fontSize = size
        node.vertOrigin = "top"
    else
        font = CreateObject("roSGNode", "Font")
        font.uri = uri
        font.size = size
        node.font = font
    end if
    node.color = "0xE8E4DAFF"
    node.text = word.w
    return node
end function

' How long this kind of label takes to be made and measured, and whether it can be.
sub tryLabels(kind as string)
    clock = CreateObject("roTimespan")
    total = 0.0
    none = 0
    for each word in m.words
        width = wordLabel(kind, word, 44).boundingRect().width
        total += width
        if width <= 0 then none++
    end for
    took = clock.TotalMilliseconds()
    print "reader: "; kind; " - "; m.words.Count(); " words made and measured in "; took; " ms, "; total; " wide in all, "; none; " with no width"
    if kind = "SimpleLabel"
        m.kind = "SimpleLabel"
        if none > 0 then m.kind = "Label"
    end if
end sub

' Every word given its page, line and place, lines filled to both edges as in a book.
' m.pages: arrays of { at: the word's number, x, y, width }.
sub layOut()
    clock = CreateObject("roTimespan")
    size = m.sizes[m.sizeAt]
    m.lineHeight = Int(size * 1.45)
    ' a blank's width: what it adds between two letters
    plain = { w: "nn", i: false }
    spaced = { w: "n n", i: false }
    blank = wordLabel(m.kind, spaced, size).boundingRect().width - wordLabel(m.kind, plain, size).boundingRect().width
    if blank <= 0 then blank = size * 0.25

    m.pages = []
    m.pageOf = []
    page = []
    line = []
    x = m.left
    y = m.top_
    for at = 0 to m.words.Count() - 1
        word = m.words[at]
        width = wordLabel(m.kind, word, size).boundingRect().width
        if word.p and at > 0
            ' the paragraph before: its last line stays as it is
            putLine(page, line, false)
            line = []
            y += m.lineHeight
            x = m.left + size
        else if x + width > m.right and line.Count() > 0
            putLine(page, line, true)
            line = []
            y += m.lineHeight
            x = m.left
        end if
        if y + m.lineHeight > m.bottom
            m.pages.Push(page)
            page = []
            y = m.top_
        end if
        line.Push({ at: at, x: x, y: y, width: width })
        m.pageOf.Push(m.pages.Count())
        x += width + blank
    end for
    putLine(page, line, false)
    if page.Count() > 0 then m.pages.Push(page)
    m.layTook = clock.TotalMilliseconds()
    print "reader: laid out at size "; size; " by "; m.kind; " - "; m.pages.Count(); " pages in "; m.layTook; " ms"
end sub

' A line's words given to the page; filled: spread to the right edge.
sub putLine(page as object, line as object, filled as boolean)
    count = line.Count()
    if count = 0 then return
    more = 0.0
    if filled and count > 1
        last = line[count - 1]
        more = (m.right - last.x - last.width) / (count - 1)
    end if
    for i = 0 to count - 1
        line[i].x += more * i
        page.Push(line[i])
    end for
end sub

' A page's words put on the screen.
sub showPage(number as integer)
    clock = CreateObject("roTimespan")
    size = m.sizes[m.sizeAt]
    m.page.removeChildrenIndex(m.page.getChildCount(), 0)
    labels = []
    for each place in m.pages[number]
        node = wordLabel(m.kind, m.words[place.at], size)
        node.translation = [place.x, place.y]
        labels.Push(node)
    end for
    m.page.appendChildren(labels)
    m.pageAt = number
    m.pageTook = clock.TotalMilliseconds()
    print "reader: page "; number + 1; " of "; m.pages.Count(); " - "; labels.Count(); " words drawn in "; m.pageTook; " ms"
    say()
end sub

' The word that is heard at ms lit, its page turned to.
sub light(ms as float)
    at = m.litAt
    if at < 0 or m.words[at].t > ms then at = -1
    while at + 1 < m.words.Count()
        if m.words[at + 1].t > ms then exit while
        at++
    end while
    if at = m.litAt then return
    m.litAt = at
    if at < 0
        m.lit.visible = false
        return
    end if
    if m.pageOf[at] <> m.pageAt then showPage(m.pageOf[at])
    place = m.pages[m.pageAt][at - m.pages[m.pageAt][0].at]
    size = m.sizes[m.sizeAt]
    m.lit.translation = [place.x - 6, place.y - 2]
    m.lit.width = place.width + 12
    m.lit.height = Int(size * 1.3)
    m.lit.visible = true
end sub

' The time heard now, in seconds.
function heardAt() as float
    if m.state = "playing" and m.heard then return m.base + m.clock.TotalMilliseconds() / 1000
    return m.base
end function

' Each turn of the screen's timer: the light where the sound is.
sub onTick()
    gap = m.gap.TotalMilliseconds()
    m.gap.Mark()
    if m.state <> "playing" or not m.heard then return
    m.ticks++
    if gap > m.gapMost then m.gapMost = gap
    light(heardAt() * 1000 - m.shift)
    if m.silent and heardAt() > m.words[m.words.Count() - 1].t / 1000 + 2
        m.base = 0.0
        m.state = "finished"
        ended()
    end if
end sub

' The test is left.
sub onLeave()
    m.tick.control = "stop"
    m.patience.control = "stop"
    dropPlayer()
end sub

' ----------------------------------------------------------------- the sound

' The next player and file tried; none left: said, and the pages stay.
sub nextWay()
    m.wayAt++
    dropPlayer()
    if m.wayAt >= m.ways.Count()
        print "reader: NO WAY PLAYED THE SOUND - the light goes by the clock, in silence"
        m.silent = true
        m.base = 0.0
        m.clock.Mark()
        m.heard = true
        m.state = "playing"
        say()
        return
    end if
    way = m.ways[m.wayAt]
    print "reader: sound - "; way.node; " asked for "; way.url
    m.player = CreateObject("roSGNode", way.node)
    if way.node = "Video"
        m.player.visible = false
        m.player.enableUI = false
    end if
    m.player.notificationInterval = 0.25
    m.top.appendChild(m.player)
    m.player.observeField("state", "onState")
    m.player.observeField("position", "onPosition")
    content = CreateObject("roSGNode", "ContentNode")
    content.url = way.url
    content.streamFormat = "mp4"
    if way.node = "Audio" then content.streamFormat = "m4a"
    m.player.content = content
    m.base = 0.0
    m.heard = false
    m.asked.Mark()
    m.player.control = "play"
    m.patience.control = "stop"
    m.patience.control = "start"
end sub

' The player let go.
sub dropPlayer()
    if m.player = invalid then return
    m.player.unobserveField("state")
    m.player.unobserveField("position")
    m.player.control = "stop"
    m.top.removeChild(m.player)
    m.player = invalid
end sub

' Eight seconds and no sound: the next way.
sub onPatience()
    if m.heard or m.player = invalid then return
    print "reader: sound - nothing after 8 s, state "; m.player.state
    nextWay()
end sub

' The player's state changed.
sub onState()
    if m.player = invalid then return
    was = m.state
    if was = "playing" and m.heard
        m.base = m.base + m.clock.TotalMilliseconds() / 1000
        m.clock.Mark()
    end if
    m.state = m.player.state
    print "reader: sound - "; m.state; " at "; m.base; " s, "; m.asked.TotalMilliseconds(); " ms after it was asked for"
    if m.state = "error"
        print "reader: sound - error "; m.player.errorCode; " "; m.player.errorMsg
        nextWay()
        return
    end if
    if m.state = "finished" then ended()
    if m.state = "paused" then summary()
    say()
end sub

' The end was reached: what was counted said, the light out.
sub ended()
    summary()
    m.litAt = -1
    m.lit.visible = false
    say()
end sub

' OK while nothing plays: the clock held, or going on.
sub silentOk()
    if m.state = "playing"
        m.base = heardAt()
        m.state = "paused"
        summary()
    else
        m.clock.Mark()
        m.state = "playing"
    end if
    say()
end sub

' The player says where it is: how far the clock was off, then the clock set by it.
sub onPosition()
    if m.player = invalid then return
    position = m.player.position
    if not m.heard
        if position <= 0 then return
        m.heard = true
        m.firstTook = m.asked.TotalMilliseconds()
        m.patience.control = "stop"
        print "reader: sound - the first place said, "; position; " s, "; m.firstTook; " ms after it was asked for; length "; m.player.duration; " s"
    else if m.state = "playing"
        off = (position - heardAt()) * 1000
        m.offCount++
        m.offSum += off
        if Abs(off) > Abs(m.offMost) then m.offMost = off
    end if
    m.base = position
    m.clock.Mark()
    say()
end sub

' The counts of how far the clock was off begun again.
sub clearDrift()
    m.offCount = 0
    m.offSum = 0.0
    m.offMost = 0.0
end sub

' What was counted since the last time, in the log.
sub summary()
    if m.offCount > 0 then print "reader: places said "; m.offCount; " times; the clock was off by "; m.offSum / m.offCount; " ms on average, "; m.offMost; " ms at most"
    if m.ticks > 0 then print "reader: the light looked at "; m.ticks; " times, the longest gap "; m.gapMost; " ms; it is moved by "; m.shift; " ms"
    clearDrift()
    m.ticks = 0
    m.gapMost = 0
end sub

' To another place, in seconds.
sub moveTo(seconds as float)
    if m.player = invalid and not m.silent then return
    if seconds < 0 then seconds = 0.0
    if seconds > m.words[m.words.Count() - 1].t / 1000 then return
    print "reader: to "; seconds; " s"
    m.asked.Mark()
    m.base = seconds
    m.clock.Mark()
    m.litAt = -1
    if not m.silent then m.player.seek = seconds
    light(seconds * 1000 - m.shift)
end sub

' ------------------------------------------------------------- keys and words

' The line under the page.
sub say()
    way = "sound"
    if m.silent then way = "SILENT, no sound played -"
    if m.wayAt >= 0 and m.wayAt < m.ways.Count() then way = m.ways[m.wayAt].node + " " + Left(m.ways[m.wayAt].url, 5)
    m.status.text = "ReaderRoku " + m.top.version + "     page " + (m.pageAt + 1).ToStr() + " of " + m.pages.Count().ToStr() + ", drawn in " + m.pageTook.ToStr() + " ms     " + way + " " + m.state + " " + Int(m.base).ToStr() + " s     light moved " + m.shift.ToStr() + " ms"
end sub

' A key of the remote.
function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return key <> "back"
    if key = "OK" or key = "play"
        if m.silent
            silentOk()
            return true
        end if
        if m.player = invalid then return true
        if m.state = "playing"
            m.player.control = "pause"
        else if m.state = "paused"
            m.player.control = "resume"
        else if m.state = "finished" or m.state = "stopped"
            m.base = 0.0
            m.heard = false
            m.asked.Mark()
            m.player.control = "play"
        end if
    else if key = "left"
        moveTo(heardAt() - 10)
    else if key = "right"
        moveTo(heardAt() + 10)
    else if key = "up"
        m.shift -= 20
        say()
    else if key = "down"
        m.shift += 20
        say()
    else if key = "options"
        m.sizeAt = (m.sizeAt + 1) mod m.sizes.Count()
        at = m.litAt
        layOut()
        m.litAt = -1
        if at < 0 then at = 0
        showPage(m.pageOf[at])
        light(m.words[at].t)
    else
        return false
    end if
    return true
end function
