' An audiobook streamed whole through /slice addresses, by Roku's own Audio node: it asks the
' server for the ranges it wants. One file, or the many of a folder one after the other: m.from is the
' first that Roku was given, and a jump to another file gives it anew. The sound is sound.brs's.

' The parts taken.
sub init()
    m.state = m.top.findNode("state")
    soundInit(m.top.findNode("audio"))
    m.tries = 0
    ' the place asked for by the arrows (-1: none) and its file, and the one to go on from
    m.aim = -1.0
    m.aimPart = 0
    m.resumeAt = 0.0
    m.from = 0
    ' the book's files (one, as a rule), their names, their lengths (s, read by CoverTask; 0 not known), and
    ' the length Roku says. ITS WORD IS GOOD FOR THE FIRST FILE IT WAS GIVEN ONLY: of the fourth it said
    ' the length of one before (0:55 / 0:09, seen by zip 10)
    m.parts = []
    m.names = [""]
    m.lengths = []
    m.firstLong = 0.0
    m.told = ""
    m.toldPart = -1
    ' an address was asked for and is not here yet
    m.waiting = false
    ' its end was heard: it has no place until it plays again
    m.over = false
    m.heardFor = CreateObject("roTimespan")
    m.nextNote = 300
    ' the arrow held down ("": none), its timer, and how often that has moved the place
    m.held = ""
    m.holds = 0
    m.hold = m.top.findNode("hold")
    m.hold.observeField("fire", "onHold")
    m.awake = m.top.findNode("awake")
    ' the menu, while it is open
    m.menu = invalid
    m.top.findNode("settle").observeField("fire", "onSettle")
    m.top.findNode("second").observeField("fire", "show")
    m.top.findNode("keep").observeField("fire", "onKeep")
    m.top.focusable = true
end sub

' The book's name shown, its address asked for.
sub onBook()
    book = m.top.book
    m.top.findNode("title").text = book.title
    m.top.findNode("from").text = book.where
    m.state.text = "Starting"
    m.parts = [{ path: book.path, size: book.size }]
    if book.parts <> invalid
        m.parts = book.parts
        m.names = partNames(m.parts)
    end if
    showKeys()
    ' (on from where it was left)
    if book.place <> invalid
        if book.place.n > 0 and book.place.n < m.parts.Count() then m.from = book.place.n
        m.resumeAt = book.place.t
        m.base = m.resumeAt
        print "player: on from "; placeWords(m.from, m.resumeAt)
    end if
    m.asked.Mark()
    show()
    askAddress(false)
end sub

' What the keys do.
sub showKeys()
    text = "OK the menu     Play / Pause     Left Right 10 s     Rewind Fast forward 1 min     hold them to keep going" + Chr(10)
    if m.parts.Count() > 1 then text += "Up Down a part     "
    m.top.findNode("keys").text = text + "Back the books"
end sub

' The screensaver held off or let come. It may always come over a sound that stands.
sub onStayOn()
    m.awake.disableScreenSaver = m.top.stayOn and m.audio.state = "playing"
    if m.menu <> invalid then fillMenu()
end sub

' The menu opened, Play / Pause chosen (* cannot be it: while a sound plays Roku keeps that key).
sub openMenu()
    m.menu = m.top.createChild("MenuPanel")
    m.menu.title = m.top.book.title
    fillMenu()
end sub

' The menu's rows.
sub fillMenu()
    play = "Play"
    if m.audio.state = "playing" then play = "Pause"
    saver = "On"
    if m.top.stayOn then saver = "Off while it plays"
    m.menu.rows = [{ key: "play", text: play }, { key: "saver", text: "Screensaver", value: saver }]
end sub

' The menu closed.
sub closeMenu()
    if m.menu = invalid then return
    m.top.removeChild(m.menu)
    m.menu = invalid
end sub

' A key while the menu is open.
sub menuKey(key as string)
    row = m.menu.chosen
    if key = "back"
        closeMenu()
    else if key = "up"
        m.menu.move = -1
    else if key = "down"
        m.menu.move = 1
    else if key = "play"
        closeMenu()
        playOrPause()
    else if row = "saver" and (key = "OK" or key = "left" or key = "right")
        m.top.stayOn = not m.top.stayOn
        if m.top.stayOn
            print "player: the screensaver stays away while it plays"
        else
            print "player: the screensaver may come"
        end if
    else if key = "OK"
        closeMenu()
        playOrPause()
    end if
end sub

' Which of the files is heard.
function partNow() as integer
    n = m.from + m.item
    if n >= m.parts.Count() then n = m.parts.Count() - 1
    return n
end function

' A file's length, s; 0: not known.
function lengthOf(n as integer) as double
    if n < m.lengths.Count()
        if m.lengths[n] > 0 then return m.lengths[n]
    end if
    if n = m.from then return m.firstLong
    return 0.0
end function

' The files' lengths were read, all or some.
sub onLengths()
    m.lengths = m.top.lengths
    show()
end sub

' A place in words, for the log.
function placeWords(n as integer, at as double) as string
    if m.parts.Count() < 2 then return clockWords(at)
    return "file " + (n + 1).ToStr() + " of " + m.parts.Count().ToStr() + ", " + clockWords(at)
end function

' Each 15 s (Home ends the app with no word: seen, zip 08), and when the sound stops: where it is.
sub onKeep()
    if m.first or m.over then return
    keepAt(partNow(), heardAt())
end sub

' A place, to be kept; the last seconds of the last file are the book's end.
sub keepAt(n as integer, at as double)
    length = lengthOf(n)
    if length <= 0 and m.parts.Count() < 2 then return
    if n = m.parts.Count() - 1 and length > 0 and at > length - 5
        m.top.place = { over: true }
    else
        m.top.place = { n: n, c: 0, t: Int(at), length: Int(length), lengths: m.lengths }
    end if
end sub

' The address of the whole file is wanted, or of those from m.from on.
sub askAddress(fresh as boolean)
    m.waiting = true
    m.over = false
    if m.parts.Count() > 1
        m.top.want = { from: m.from, type: "audio/mpeg", fresh: fresh }
        return
    end if
    size& = m.top.book.size
    kind = "audio/mp4"
    if LCase(m.top.book.path).EndsWith(".mp3") then kind = "audio/mpeg"
    m.top.want = { offset: 0, length: size&, type: kind, fresh: fresh }
end sub

' The address is here: the sound asked for.
sub onUrl()
    if m.top.url = "" then return
    m.waiting = false
    print "player: """; m.top.book.title; """, "; Int(m.top.book.size / 1048576); " MB - asked for"
    format = "m4a"
    if LCase(m.top.book.path).EndsWith(".mp3") then format = "mp3"
    soundPlay(m.top.url, format, m.resumeAt)
    m.top.findNode("second").control = "start"
end sub

' The addresses of many are here.
sub onUrls()
    urls = m.top.urls
    ' (those of an earlier jump: others are on their way)
    if urls.Count() = 0 or urls.Count() <> m.parts.Count() - m.from then return
    m.waiting = false
    print "player: """; m.top.book.title; """, "; placeWords(m.from, m.resumeAt); ", "; Int(m.top.book.total / 1048576); " MB in all - asked for"
    soundPlay(urls, "mp3", m.resumeAt)
    m.top.findNode("second").control = "start"
end sub

' Words of the reader's: why nothing plays.
sub onWords()
    m.state.text = m.top.words
end sub

' The sound's state changed (sound.brs).
sub soundChanged(state as string)
    if m.menu <> invalid then fillMenu()
    if state <> "buffering" then m.awake.disableScreenSaver = m.top.stayOn and state = "playing"
    if state = "playing"
        tell("playing")
        m.top.findNode("keep").control = "start"
    else if state = "paused"
        tell("paused")
        onKeep()
    else if state = "finished"
        m.over = true
        m.top.place = { over: true }
        m.base = 0.0
        m.resumeAt = 0.0
        m.from = 0
        m.item = 0
        tell("stopped")
    else if state = "error"
        ' (a session that ended: one more try, with another address)
        if m.tries < 1
            m.tries++
            m.resumeAt = m.base
            m.from = partNow()
            m.item = 0
            m.asked.Mark()
            askAddress(true)
            return
        end if
        tell("stopped")
        m.state.text = "No sound: error " + m.audio.errorCode.ToStr()
        return
    end if
    show()
end sub

' The sound said where it is (sound.brs).
sub soundPlaced()
    m.tries = 0
    n = partNow()
    if m.item = 0 and m.audio.duration > 0 then m.firstLong = m.audio.duration
    if m.heardFor.TotalSeconds() > m.nextNote
        print "player: still playing at "; placeWords(n, m.base)
        m.nextNote = m.heardFor.TotalSeconds() + 300
    end if
    show()
end sub

' Roku went on to the next file (sound.brs).
sub soundItem()
    print "player: "; placeWords(partNow(), 0.0); " begins"
    if m.audio.state = "playing" then tell("playing")
    show()
end sub

' Where that is in the whole book, once every file's length is known.
function wholeWords(n as integer, at as double) as string
    if m.lengths.Count() <> m.parts.Count() then return ""
    before = at
    sum = 0
    for i = 0 to m.lengths.Count() - 1
        if m.lengths[i] <= 0 then return ""
        if i < n then before += m.lengths[i]
        sum += m.lengths[i]
    end for
    return "  -  " + clockWords(before) + " of " + clockWords(sum) + " in all"
end function

' The place, the length, the state.
sub show()
    n = partNow()
    at = heardAt()
    if m.aim >= 0
        n = m.aimPart
        at = m.aim
    end if
    length = lengthOf(n)
    text = clockWords(at)
    if length > 0 then text += " / " + clockWords(length)
    m.top.findNode("time").text = text
    part = 0
    if length > 0 then part = at / length
    if part > 1 then part = 1
    m.top.findNode("bar").width = Int(1600 * part)
    if m.parts.Count() > 1
        text = "Part " + (n + 1).ToStr() + " of " + m.parts.Count().ToStr()
        if m.names[n] <> "" then text += "  -  " + m.names[n]
        text += wholeWords(n, at)
        m.top.findNode("part").text = text
    end if
    state = m.audio.state
    if state = "playing" and m.sound
        m.state.text = "Playing"
    else if state = "paused"
        m.state.text = "Paused"
    else if state = "finished"
        m.state.text = "The end"
    else if state = "buffering" or state = "playing"
        m.state.text = "Starting the sound"
    end if
end sub

' The server is to be told, when it is news (LinkTask says it again every 30 s).
sub tell(state as string)
    if state = m.told and m.toldPart = partNow() then return
    if state = "stopped" and m.told = "" then return
    m.told = state
    m.toldPart = partNow()
    m.top.path = m.parts[m.toldPart].path
    m.top.heard = state
end sub

' The arrows rest: the player goes where they led.
sub onSettle()
    if m.aim < 0 then return
    at = m.aim
    n = m.aimPart
    m.aim = -1.0
    print "player: to "; placeWords(n, at)
    keepAt(n, at)
    if n = partNow()
        if m.waiting
            m.base = at
            m.resumeAt = at
            return
        else if m.past = 0
            soundTo(at)
            return
        end if
    end if
    if n <> m.from then m.firstLong = 0.0
    m.from = n
    m.item = 0
    m.base = at
    m.sound = false
    m.resumeAt = at
    m.asked.Mark()
    m.audio.control = "stop"
    m.state.text = "Starting the sound"
    askAddress(false)
end sub

' So many seconds on; presses that follow each other are one way. Over a file's end to the beginning
' of the next, over its beginning into the one before. NEVER OVER A WHOLE FILE: one of 9 s was passed
' over by 10 s (seen, zip 11).
sub moveBy(seconds as integer)
    if m.first then return
    if m.aim < 0
        m.aimPart = partNow()
        m.aim = heardAt()
    end if
    ' (a file whose length is not known yet is not left this way)
    at = m.aim + seconds
    while at < 0 and m.aimPart > 0
        if lengthOf(m.aimPart - 1) <= 0 then exit while
        m.aimPart--
        at += lengthOf(m.aimPart)
        if at < 0 then at = 0.0
    end while
    if at < 0 then at = 0.0
    if m.aimPart < m.parts.Count() - 1 and lengthOf(m.aimPart) > 0 and at >= lengthOf(m.aimPart)
        at = 0.0
        m.aimPart++
    end if
    ' (the book's last seconds are left to be heard)
    rest = 1
    if m.aimPart = m.parts.Count() - 1 then rest = 5
    if lengthOf(m.aimPart) > 0 and at > lengthOf(m.aimPart) - rest then at = lengthOf(m.aimPart) - rest
    if at < 0 then at = 0.0
    m.aim = at
    settleSoon()
end sub

' To the next file, or to the beginning of this one, and from there to the one before.
sub movePart(way as integer)
    if m.parts.Count() < 2 then return
    n = partNow()
    at = heardAt()
    if m.aim >= 0
        n = m.aimPart
        at = m.aim
    end if
    if way < 0 and at > 5 then way = 0
    n += way
    if n < 0 or n >= m.parts.Count() then return
    m.aimPart = n
    m.aim = 0.0
    settleSoon()
end sub

' The arrows were pressed: it goes there when they rest (not while one is held).
sub settleSoon()
    settle = m.top.findNode("settle")
    settle.control = "stop"
    if m.held = "" then settle.control = "start"
    show()
end sub

' An arrow's way, so many times over.
sub goBy(key as string, times as integer)
    if key = "left"
        moveBy(-10 * times)
    else if key = "right"
        moveBy(10 * times)
    else if key = "rewind"
        moveBy(-60 * times)
    else if key = "fastforward"
        moveBy(60 * times)
    else if key = "up"
        movePart(-1)
    else if key = "down"
        movePart(1)
    end if
end sub

' AN ARROW IS HELD (Roku says a key once, however long it is down): five times a second, further each
' time from the second second on, and again from the fourth. Parts two a second.
sub onHold()
    if m.held = "" then return
    m.holds++
    ' (a letting go that nobody told)
    if m.holds > 600
        letGo()
        return
    end if
    if m.held = "up" or m.held = "down"
        m.hold.duration = 0.5
        goBy(m.held, 1)
    else
        m.hold.duration = 0.2
        times = 1
        if m.holds > 8 then times = 3
        if m.holds > 20 then times = 6
        goBy(m.held, times)
    end if
    m.hold.control = "start"
end sub

' The arrow is let go: the player goes there.
sub letGo()
    if m.held = "" then return
    m.held = ""
    m.hold.control = "stop"
    if m.aim >= 0 then settleSoon()
end sub

' The book is left.
sub onLeave()
    if not m.top.leave then return
    print "player: left at "; placeWords(partNow(), heardAt())
    m.top.findNode("second").control = "stop"
    m.top.findNode("settle").control = "stop"
    m.top.findNode("keep").control = "stop"
    m.held = ""
    m.hold.control = "stop"
    m.awake.disableScreenSaver = false
    if m.audio.state <> "finished" then onKeep()
    soundEnd()
    tell("stopped")
end sub

' It plays, or stands.
sub playOrPause()
    state = m.audio.state
    if state = "playing"
        m.audio.control = "pause"
    else if state = "paused"
        m.audio.control = "resume"
    else if state = "finished" or state = "stopped" or state = "error"
        m.tries = 0
        m.asked.Mark()
        m.state.text = "Starting"
        askAddress(true)
    end if
end sub

' A key of the remote; Back is the screen's behind it, unless the menu is open.
function onKeyEvent(key as string, press as boolean) as boolean
    if m.menu <> invalid
        if press then menuKey(key)
        return true
    end if
    if key = "back" then return false
    if not press
        if key = m.held then letGo()
        return true
    end if
    if key = "OK"
        letGo()
        openMenu()
    else if key = "play"
        playOrPause()
    else if key = "left" or key = "right" or key = "rewind" or key = "fastforward" or key = "up" or key = "down"
        m.held = key
        m.holds = 0
        goBy(key, 1)
        m.hold.control = "stop"
        m.hold.duration = 0.5
        m.hold.control = "start"
    end if
    return true
end function
