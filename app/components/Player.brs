' An audiobook streamed whole through one /slice address, by Roku's own Audio node: it
' asks the server for the ranges it wants. The sound itself is sound.brs.

' The parts taken.
sub init()
    m.state = m.top.findNode("state")
    soundInit(m.top.findNode("audio"))
    m.tries = 0
    ' the place asked for by the arrows (-1: none), and the one to go on from
    m.aim = -1.0
    m.resumeAt = 0.0
    m.told = ""
    m.nextNote = 300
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
    ' (on from where it was left)
    if book.place <> invalid
        m.resumeAt = book.place.t
        m.base = m.resumeAt
        print "player: on from "; clockWords(m.resumeAt)
    end if
    m.asked.Mark()
    askAddress(false)
end sub

' Each 15 s (Home ends the app with no word: seen, zip 08), at a jump, and when the sound stops: where it is.
sub onKeep()
    if m.audio.duration <= 0 or m.first then return
    at = heardAt()
    if at > m.audio.duration - 5
        m.top.place = { over: true }
    else
        m.top.place = { n: 0, c: 0, t: Int(at), length: Int(m.audio.duration) }
    end if
end sub

' An address of the whole file is wanted.
sub askAddress(fresh as boolean)
    size& = m.top.book.size
    m.top.want = { offset: 0, length: size&, type: "audio/mp4", fresh: fresh }
end sub

' The address is here: the sound asked for.
sub onUrl()
    if m.top.url = "" then return
    print "player: """; m.top.book.title; """, "; Int(m.top.book.size / 1048576); " MB - asked for"
    soundPlay(m.top.url, "m4a", m.resumeAt)
    m.top.findNode("second").control = "start"
end sub

' Words of the reader's: why nothing plays.
sub onWords()
    m.state.text = m.top.words
end sub

' The sound's state changed (sound.brs).
sub soundChanged(state as string)
    if state = "playing"
        tell("playing")
        m.top.findNode("keep").control = "start"
    else if state = "paused"
        tell("paused")
        onKeep()
    else if state = "finished"
        m.top.place = { over: true }
        m.base = 0.0
        m.resumeAt = 0.0
        tell("stopped")
    else if state = "error"
        ' (a session that ended: one more try, with another address)
        if m.tries < 1
            m.tries++
            m.resumeAt = m.base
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
    if m.base > m.nextNote
        print "player: still playing at "; clockWords(m.base)
        m.nextNote = m.base + 300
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

' The server is to be told, when it is news (LinkTask says it again every 30 s).
sub tell(state as string)
    if state = m.told then return
    if state = "stopped" and m.told = "" then return
    m.told = state
    m.top.heard = state
end sub

' The arrows rest: the player goes where they led.
sub onSettle()
    if m.aim < 0 then return
    print "player: to "; clockWords(m.aim)
    soundTo(m.aim)
    m.aim = -1.0
    onKeep()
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
    m.top.findNode("second").control = "stop"
    m.top.findNode("settle").control = "stop"
    m.top.findNode("keep").control = "stop"
    if m.audio.state <> "finished" then onKeep()
    soundEnd()
    tell("stopped")
end sub

' A key of the remote; Back is the screen's behind it.
function onKeyEvent(key as string, press as boolean) as boolean
    if key = "back" then return false
    if not press then return true
    if key = "OK" or key = "play"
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
