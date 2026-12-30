' An audiobook streamed whole through one /slice address, by Roku's own Audio node: it
' asks the server for the ranges it wants. The log says what each step took.

' The parts taken.
sub init()
    m.audio = m.top.findNode("audio")
    m.state = m.top.findNode("state")
    m.base = 0.0
    m.clock = CreateObject("roTimespan")
    m.asked = CreateObject("roTimespan")
    m.sound = false
    m.first = true
    m.tries = 0
    ' the place asked for by the arrows (-1: none), and the one to go on from
    m.aim = -1.0
    m.resumeAt = 0.0
    m.told = ""
    m.nextNote = 300
    m.audio.notificationInterval = 0.5
    m.audio.observeField("state", "onState")
    m.audio.observeField("position", "onPosition")
    m.top.findNode("beat").observeField("fire", "onBeat")
    m.top.findNode("settle").observeField("fire", "onSettle")
    m.top.findNode("second").observeField("fire", "show")
    m.top.focusable = true
end sub

' The book's name shown; its address is asked for by the reader.
sub onBook()
    book = m.top.book
    m.top.findNode("title").text = book.title
    m.top.findNode("from").text = book.where
    m.state.text = "Starting"
    m.asked.Mark()
end sub

' The address is here: the sound asked for.
sub onUrl()
    if m.top.url = "" then return
    content = CreateObject("roSGNode", "ContentNode")
    content.url = m.top.url
    content.streamFormat = "m4a"
    print "player: """; m.top.book.title; """, "; Int(m.top.book.size / 1048576); " MB - asked for"
    m.sound = false
    m.audio.content = content
    m.audio.control = "play"
    if m.resumeAt > 0 then m.audio.seek = m.resumeAt
    m.top.findNode("beat").control = "start"
    m.top.findNode("second").control = "start"
end sub

' Words of the reader's: why nothing plays.
sub onWords()
    m.state.text = m.top.words
end sub

' The place heard now, s.
function heardAt() as double
    if m.audio.state = "playing" and m.sound then return m.base + m.clock.TotalMilliseconds() / 1000
    return m.base
end function

' The player's state changed.
sub onState()
    state = m.audio.state
    print "player: "; state; " at "; clockWords(m.base); ", "; m.asked.TotalMilliseconds(); " ms after it was asked for"
    if state = "playing"
        tell("playing")
    else if state = "paused"
        m.sound = false
        tell("paused")
    else if state = "finished"
        m.base = 0.0
        m.resumeAt = 0.0
        tell("stopped")
    else if state = "error"
        print "player: error "; m.audio.errorCode; " "; safeText(m.audio.errorMsg)
        m.sound = false
        ' (a long pause ends the session the address was signed with)
        if m.tries < 1
            m.tries++
            m.resumeAt = m.base
            m.asked.Mark()
            m.top.again = m.top.again + 1
            return
        end if
        tell("stopped")
        m.state.text = "No sound: error " + m.audio.errorCode.ToStr()
        return
    end if
    show()
end sub

' An error's words with no address in them.
function safeText(text as dynamic) as string
    if text = invalid then return ""
    at = Instr(1, LCase(text), "http")
    if at > 0 then return Left(text, at - 1) + "(an address)"
    return text
end function

' The player says where it is.
sub onPosition()
    position = m.audio.position
    if position <= 0 and not m.sound then return
    if not m.sound
        m.sound = true
        if m.first
            m.first = false
            print "player: FIRST SOUND after "; m.asked.TotalMilliseconds(); " ms, at "; position; " s of "; m.audio.duration; " s, format "; m.audio.audioFormat
        else
            print "player: sound again after "; m.asked.TotalMilliseconds(); " ms, at "; clockWords(position)
        end if
        m.tries = 0
    end if
    m.base = position
    m.clock.Mark()
    if position > m.nextNote
        print "player: still playing at "; clockWords(position)
        m.nextNote = position + 300
    end if
    show()
end sub

' The place, the length, the state.
sub show()
    length = m.audio.duration
    at = heardAt()
    if m.aim >= 0 then at = m.aim
    m.top.findNode("time").text = clockWords(at) + " / " + clockWords(length)
    if length > 0
        part = at / length
        if part > 1 then part = 1
        m.top.findNode("bar").width = Int(1600 * part)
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

' Seconds as 1:02:03.
function clockWords(seconds as dynamic) as string
    s = Int(seconds)
    out = Right("0" + (s mod 60).ToStr(), 2)
    minutes = Int(s / 60) mod 60
    hours = Int(s / 3600)
    if hours > 0 then return hours.ToStr() + ":" + Right("0" + minutes.ToStr(), 2) + ":" + out
    return minutes.ToStr() + ":" + out
end function

' The server is to be told, when it is news.
sub tell(state as string)
    if state = m.told then return
    if state = "stopped" and m.told = "" then return
    m.told = state
    m.top.heard = state
end sub

' Every 30 s while a book is open: said again.
sub onBeat()
    if m.told = "playing" or m.told = "paused" then m.top.heard = m.told
end sub

' The arrows rest: the player goes where they led.
sub onSettle()
    if m.aim < 0 then return
    print "player: to "; clockWords(m.aim)
    m.asked.Mark()
    m.base = m.aim
    m.sound = false
    m.audio.seek = m.aim
    m.aim = -1.0
end sub

' So many seconds on; presses that follow each other are one way.
sub moveBy(seconds as integer)
    if m.audio.duration <= 0 then return
    at = m.aim
    if at < 0 then at = heardAt()
    at += seconds
    if at < 0 then at = 0.0
    if at > m.audio.duration - 5 then at = m.audio.duration - 5
    m.aim = at
    settle = m.top.findNode("settle")
    settle.control = "stop"
    settle.control = "start"
    show()
end sub

' The book is left.
sub onLeave()
    if not m.top.leave then return
    print "player: left at "; clockWords(heardAt())
    m.top.findNode("beat").control = "stop"
    m.top.findNode("second").control = "stop"
    m.top.findNode("settle").control = "stop"
    m.audio.unobserveField("state")
    m.audio.unobserveField("position")
    m.audio.control = "stop"
    tell("stopped")
end sub

' A key of the remote; Back is the screen's behind it.
function onKeyEvent(key as string, press as boolean) as boolean
    if key = "back" then return false
    if not press then return true
    if key = "OK" or key = "play"
        state = m.audio.state
        if state = "playing"
            m.base = heardAt()
            m.audio.control = "pause"
        else if state = "paused"
            m.asked.Mark()
            m.audio.control = "resume"
        else if state = "finished" or state = "stopped" or state = "error"
            m.tries = 0
            m.asked.Mark()
            m.state.text = "Starting"
            m.top.again = m.top.again + 1
        end if
    else if key = "left"
        moveBy(-10)
    else if key = "right"
        moveBy(10)
    else if key = "rewind"
        moveBy(-60)
    else if key = "fastforward"
        moveBy(60)
    end if
    return true
end function
