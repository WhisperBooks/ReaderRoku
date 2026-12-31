' The sound as the player and the page have it: one Audio node, and a clock between two of its
' words about where it is. Whoever has this file has the functions soundChanged(state),
' soundPlaced() and soundItem(), told of a change, of a place and of another file of many.

' The node taken.
sub soundInit(node as object)
    m.audio = node
    ' the place it said last, s, and when
    m.base = 0.0
    m.clock = CreateObject("roTimespan")
    m.asked = CreateObject("roTimespan")
    ' whether it is heard now
    m.sound = false
    m.first = true
    ' where it was sent (-1: nowhere), and how far that is: 1 asked for, 2 its buffer fills
    m.goal = -1.0
    m.seeking = 0
    m.again = 0
    ' which of its files is heard, of a sound of many (0: the first it was given)
    m.item = 0
    m.many = false
    ' what is to be taken off the places said, s: not 0 when Roku counts on from one file into the next
    m.past = 0
    m.rawWas = 0
    m.turned = false
    m.rawAge = CreateObject("roTimespan")
    m.followed = false
    m.audio.observeField("contentIndex", "onSoundItem")
    m.audio.notificationInterval = 0.5
    m.audio.observeField("state", "onSoundState")
    m.audio.observeField("position", "onSoundPosition")
end sub

' An address played from a place (s); an array of them: one after the other, the place is in the
' first. ROKU GOES FROM ONE TO THE NEXT BY ITSELF (its playlist): behind its screensaver nothing of
' ours on this thread would.
sub soundPlay(url as dynamic, format as string, at as double)
    content = CreateObject("roSGNode", "ContentNode")
    first = content
    m.many = Type(url) = "roArray"
    m.past = 0
    m.turned = false
    m.item = 0
    if m.many
        for each address in url
            one = content.createChild("ContentNode")
            one.url = address
            one.streamFormat = format
        end for
        first = content.getChild(0)
    else
        content.url = url
        content.streamFormat = format
    end if
    m.sound = false
    m.goal = -1.0
    m.seeking = 0
    m.again = 0
    m.base = at
    ' ITS PLACE GIVEN WITH IT, in silence until it is known that it was taken (zip 09: begun at
    ' its beginning and sent on, a nine hour file was loaded twice - 6 s for 2.6)
    ' - Roku's papers do not promise it for a sound: where it was passed over once, not again
    m.passed = "noPlayStart"
    if m.many then m.passed = "noListStart"
    given = at > 0.5 and not m.global.hasField(m.passed)
    m.audio.mute = given
    if given
        first.playStart = at
        m.goal = at
    end if
    if m.audio.contentIsPlaylist <> m.many then m.audio.contentIsPlaylist = m.many
    m.audio.content = content
    m.audio.control = "play"
    if at > 0.5 and not given then soundTo(at)
end sub

' To another place (s) of the same sound.
sub soundTo(at as double)
    m.asked.Mark()
    m.base = at
    m.goal = at
    m.seeking = 1
    m.sound = false
    ' (one that stands goes on standing: whoever has this file may say so)
    m.audio.mute = false
    m.audio.autoplayAfterSeek = not (m.stands = true)
    m.audio.seek = at
end sub

' The place heard now, s.
function heardAt() as double
    if m.sound and m.audio.state = "playing" then return m.base + m.clock.TotalMilliseconds() / 1000
    return m.base
end function

' The node let go.
sub soundEnd()
    m.audio.unobserveField("state")
    m.audio.unobserveField("position")
    m.audio.unobserveField("contentIndex")
    m.audio.control = "stop"
end sub

' Another file of many is heard.
sub onSoundItem()
    n = m.audio.contentIndex
    if not m.many or n < 0 or n = m.item then return
    m.item = n
    m.turned = true
    ' (behind the screensaver nobody listened: the place said last may be of long ago)
    m.followed = m.rawAge.TotalMilliseconds() < 5000
    m.turnedFor = CreateObject("roTimespan")
    ' (from its beginning, until it says a place of its own)
    m.base = 0.0
    m.sound = false
    m.goal = -1.0
    m.seeking = 0
    soundItem()
end sub

' Its state changed.
sub onSoundState()
    state = m.audio.state
    if state = "buffering" and m.seeking = 1 then m.seeking = 2
    if state = "playing"
        if m.seeking = 2
            m.seeking = 0
            print "sound: at "; clockWords(m.goal); ", "; m.asked.TotalMilliseconds(); " ms after it was sent there"
        end if
    else if state = "paused"
        m.base = heardAt()
        m.sound = false
        print "sound: paused at "; clockWords(m.base)
    else if state = "finished"
        m.sound = false
        print "sound: at its end"
    else if state = "error"
        m.sound = false
        print "sound: error "; m.audio.errorCode; " "; safeText(m.audio.errorMsg); " at "; clockWords(m.base)
    end if
    soundChanged(state)
end sub

' It says where it is. ONE THAT WAS SENT ELSEWHERE SAYS ITS OLD PLACE ONCE MORE (seen, zip 02:
' "0:24" after it was sent to 0:34): not listened to until its buffer was filled anew.
sub onSoundPosition()
    raw = m.audio.position
    if m.turned
        ' ANOTHER FILE: does its time begin at 0, or go on from the one before? The old place may be
        ' said once more, so one that is not lower is believed only after a while
        if m.followed and raw >= m.rawWas and m.turnedFor.TotalMilliseconds() < 2500 then return
        m.turned = false
        m.past = 0
        if m.followed and raw >= m.rawWas then m.past = m.rawWas
        print "sound: Roku says "; clockWords(raw); " of "; clockWords(m.audio.duration); " in this file, the one before ended at "; clockWords(m.rawWas)
    end if
    m.rawWas = raw
    m.rawAge.Mark()
    place = raw - m.past
    if m.seeking > 0 and m.asked.TotalMilliseconds() < 6000 then return
    m.seeking = 0
    if place <= 0 and not m.sound then return
    if m.goal >= 0
        ' (a start in the middle that the player passed over)
        near = 5
        if m.audio.mute then near = 1.5
        if m.again < 1 and place < m.goal - near
            m.again++
            print "sound: it began at "; clockWords(place); ", sent to "; clockWords(m.goal)
            if m.audio.mute
                print "sound: Roku passes over a place given with a sound; sent there from now on"
                if not m.global.hasField(m.passed) then m.global.addField(m.passed, "boolean", false)
            end if
            soundTo(m.goal)
            m.audio.mute = true
            return
        end if
        if m.audio.mute then print "sound: at "; clockWords(place); " at once"
        m.goal = -1.0
    end if
    if not m.sound and m.audio.state <> "playing" then return
    if m.first
        m.first = false
        print "sound: FIRST SOUND after "; m.asked.TotalMilliseconds(); " ms, at "; clockWords(place); " of "; clockWords(m.audio.duration); ", "; m.audio.audioFormat
    end if
    if m.audio.mute then m.audio.mute = false
    m.sound = true
    m.base = place
    m.clock.Mark()
    soundPlaced()
end sub

' An error's words with no address in them.
function safeText(text as dynamic) as string
    if text = invalid then return ""
    at = Instr(1, LCase(text), "http")
    if at > 0 then return Left(text, at - 1) + "(an address)"
    return text
end function
