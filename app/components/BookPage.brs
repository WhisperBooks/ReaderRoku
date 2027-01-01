' A page of an .epub and its sound. BookTask reads the book and lays its pages out; here they
' are drawn, the word (or the sentence, as the book's clips are) that is heard is lit, the
' page turned when the sound comes to the next, and the next chapter begun after the last.
' The keys are the other readers': Left / Right a sentence, Up / Down a paragraph, OK the menu.
' ("*" IS ROKU'S: its own panel comes while there is a sound, even a paused one - zip 03.)

' The parts taken.
sub init()
    ' the word that is heard, and its sentence behind it: the patches each has, and the colours of
    ' the readers' theme Dark (Epubunum's notes/reader-themes.json), as the page's and the text's
    m.wordMark = { group: m.top.findNode("lights"), colour: "0x6B5310FF", pool: [] }
    m.sentenceMark = { group: m.top.findNode("sentence"), colour: "0x2A3850FF", pool: [] }
    m.sentence = -1
    m.page = m.top.findNode("page")
    m.note = m.top.findNode("note")
    m.status = m.top.findNode("status")
    m.tick = m.top.findNode("tick")
    m.settle = m.top.findNode("settle")
    m.awake = m.top.findNode("awake")
    m.files = ["pkg:/fonts/Gelasio-Regular.ttf", "pkg:/fonts/Gelasio-Italic.ttf", "pkg:/fonts/Gelasio-Bold.ttf"]
    m.sizes = [36, 44, 54, 66]
    m.sizeAt = 1
    ' the chapters had, by number: { said, pages, last }
    m.had = {}
    m.asking = {}
    m.chapters = []
    m.n = -1
    m.pageAt = -1
    ' the clip lit; the one to go to when its chapter is here (-1: the first, -2: the last)
    m.clip = -1
    m.toClip = -1
    ' the sound's file now, and the clip it is to begin at
    m.track = ""
    m.beginAt = -1
    m.wanted = invalid
    m.tries = 0
    m.playing = true
    m.told = ""
    ' the book was heard to its end: it has no place
    m.ended = false
    ' the menu, while it is open
    m.menu = invalid
    ' the sound goes on from one chapter into the next by itself
    m.flowing = false
    soundInit(m.top.findNode("audio"))
    m.tick.observeField("fire", "onTick")
    m.settle.observeField("fire", "onSettle")
    m.top.findNode("keep").observeField("fire", "onKeep")
    m.top.focusable = true
end sub

' The book is to be opened.
sub onBook()
    m.note.text = "Opening """ + m.top.book.title + """"
    m.clockAll = CreateObject("roTimespan")
    m.reader = CreateObject("roSGNode", "BookTask")
    m.reader.observeField("said", "onSaid")
    m.reader.ask = { what: "open", book: m.top.book }
    m.reader.control = "RUN"
end sub

' BookTask answered.
sub onSaid()
    said = m.reader.said
    if said.what = "book"
        if said.why <> ""
            m.note.text = "This book was not opened: " + said.why
            return
        end if
        m.chapters = said.chapters
        m.title = said.title
        m.start = said.start
        if m.title = "" then m.title = m.top.book.title
        ' (on from where it was left)
        place = m.top.book.place
        if place <> invalid and place.n < m.chapters.Count()
            print "page: on from chapter "; place.n + 1; ", clip "; place.c
            toChapter(place.n, place.c)
        else
            toChapter(said.start, -1)
        end if
    else if said.what = "chapter"
        if said.size <> m.sizes[m.sizeAt] then return
        m.had[said.n.ToStr()] = { said: said, pages: [], last: false }
        if said.n = m.n and said.why <> "" then notRead(said.why)
    else if said.what = "pages"
        had = m.had[said.n.ToStr()]
        if had = invalid or said.size <> m.sizes[m.sizeAt] then return
        had.pages.Append(said.pages)
        had.last = said.last
        if said.last then m.asking.Delete(said.n.ToStr())
        if said.n = m.n
            if m.pageAt < 0 then beginChapter()
            if m.pageAt >= 0 then showStatus()
            ' the next one made ready: at once where there is no sound, else when this one's is heard
            ' (soundPlaced) - its reading made the first sound 7.8 s late (zip 03)
            if had.said.begins.Count() = 0 or m.sound then askNext()
        end if
    end if
end sub

' The chapter after this one, when this one is all here.
sub askNext()
    if m.n < 0 or m.n + 1 >= m.chapters.Count() then return
    had = m.had[m.n.ToStr()]
    if had <> invalid and had.last then askChapter(m.n + 1)
end sub

' A chapter asked for, unless it is here or on its way.
sub askChapter(n as integer)
    key = n.ToStr()
    if m.had[key] <> invalid or m.asking[key] <> invalid then return
    m.asking[key] = true
    m.reader.ask = { what: "chapter", n: n, size: m.sizes[m.sizeAt] }
end sub

' To a chapter, at a clip of it (-1: its first, -2: its last).
sub toChapter(n as integer, clip as integer)
    if n < 0 or n >= m.chapters.Count() then return
    m.n = n
    m.pageAt = -1
    m.clip = -1
    m.toClip = clip
    hideLights()
    for each key in m.had.Keys()
        if Abs(Val(key, 10) - n) > 1 then m.had.Delete(key)
    end for
    askChapter(n)
    had = m.had[n.ToStr()]
    if had <> invalid and had.pages.Count() > 0
        beginChapter()
        if had.said.begins.Count() = 0 or m.sound then askNext()
    else
        clearPage()
        m.note.text = "Reading the chapter"
        if had <> invalid and had.said.why <> "" then notRead(had.said.why)
    end if
end sub

' Each 15 s (Home ends the app with no word: seen, zip 08), at a jump, a new chapter, and when the sound stops: where the book is.
sub onKeep()
    if m.n < 0 or m.pageAt < 0 then return
    clip = m.clip
    if clip < 0 then clip = 0
    m.top.place = { n: m.n, c: clip, t: Int(heardAt()) }
end sub

' The size kept from another time, given before the book is opened.
sub onSizeAt()
    if m.n < 0 and m.top.sizeAt >= 0 and m.top.sizeAt < m.sizes.Count() then m.sizeAt = m.top.sizeAt
end sub

' A chapter could not be read: said, and no sound goes on without its words.
sub notRead(why as string)
    m.note.text = "This chapter was not read: " + why
    m.status.text = m.title + "     chapter " + (m.n + 1).ToStr() + " of " + m.chapters.Count().ToStr()
    m.audio.control = "pause"
end sub

' The chapter is here (or as much of it as is wanted): its page, its sound.
sub beginChapter()
    had = m.had[m.n.ToStr()]
    count = had.said.begins.Count()
    if count = 0
        ' no sound in it: only pages
        page = 0
        if m.toClip = -2
            if not had.last then return
            page = had.pages.Count() - 1
        end if
        showPage(page)
        if m.playing then m.audio.control = "pause"
        m.flowing = false
        onKeep()
        return
    end if
    clip = m.toClip
    if clip = -1 then clip = 0
    if clip = -2 or clip >= count then clip = count - 1
    page = pageOfClip(clip)
    if page < 0 then return
    showPage(page)
    lightClip(clip)
    playFrom(clip)
    m.flowing = false
    onKeep()
end sub

' The page a clip is on, -1: not here yet. Looked for from the page shown.
function pageOfClip(clip as integer) as integer
    had = m.had[m.n.ToStr()]
    pages = had.pages
    at = m.pageAt
    if at < 0 then at = 0
    if at < pages.Count() and pages[at].c0 > clip then at = 0
    for i = at to pages.Count() - 1
        if pages[i].c1 >= clip then return i
    end for
    if had.last and pages.Count() > 0 then return pages.Count() - 1
    return -1
end function

' A page's words taken off.
sub clearPage()
    m.page.removeChildrenIndex(m.page.getChildCount(), 0)
end sub

' A page drawn.
sub showPage(at as integer)
    clock = CreateObject("roTimespan")
    page = m.had[m.n.ToStr()].pages[at]
    clearPage()
    m.note.text = ""
    nodes = []
    for each word in page.words
        if word.pic = invalid
            node = CreateObject("roSGNode", "SimpleLabel")
            node.fontUri = m.files[word.s]
            node.fontSize = word.p
            node.color = "0xD8D8D8FF"
            node.text = word.w
            node.translation = [word.x, word.y]
            nodes.Push(node)
        else
            ' (black lines on nothing were made for paper)
            if word.clear
                paper = CreateObject("roSGNode", "Rectangle")
                paper.color = "0xE8E4DAFF"
                paper.width = word.d + 24
                paper.height = word.h
                paper.translation = [word.x - 12, word.y]
                nodes.Push(paper)
            end if
            node = CreateObject("roSGNode", "Poster")
            ' (made small as it is loaded: a page's scan is larger than Roku takes)
            node.loadDisplayMode = "limitSize"
            node.loadWidth = word.d
            node.loadHeight = word.h
            node.width = word.d
            node.height = word.h
            node.translation = [word.x, word.y]
            node.observeField("loadStatus", "onPicture")
            node.uri = word.pic
            nodes.Push(node)
        end if
    end for
    m.page.appendChildren(nodes)
    m.pageAt = at
    ' (the same sentence has other places on another page)
    hideLights()
    if m.clockAll <> invalid
        print "page: THE FIRST PAGE after "; m.clockAll.TotalMilliseconds(); " ms"
        m.clockAll = invalid
    end if
    print "page: chapter "; m.n + 1; ", page "; at + 1; " - "; nodes.Count(); " words and pictures drawn in "; clock.TotalMilliseconds(); " ms"
    showStatus()
end sub

' A picture came, or did not.
sub onPicture(event as object)
    if event.GetData() = "failed" then print "page: a picture was NOT shown: "; Right(event.GetRoSGNode().uri, 12)
end sub

' The line under the page.
sub showStatus()
    had = m.had[m.n.ToStr()]
    if had = invalid or m.pageAt < 0 then return
    pages = had.pages.Count().ToStr()
    if not had.last then pages += "+"
    if m.menu <> invalid then fillMenu()
    text = m.title + "     chapter " + (m.n + 1).ToStr() + " of " + m.chapters.Count().ToStr() + "     page " + (m.pageAt + 1).ToStr() + " of " + pages
    if had.said.begins.Count() = 0
        text += "     no sound in this chapter"
    else if not m.playing
        text += "     paused"
    end if
    m.status.text = text
end sub

' ------------------------------------------------------------- the light

' No light, no sentence.
sub hideLights()
    for each mark in [m.wordMark, m.sentenceMark]
        for each r in mark.pool
            r.visible = false
        end for
    end for
    m.sentence = -1
end sub

' A clip's words lit, and behind them their sentence: what of it is on this page.
sub lightClip(clip as integer)
    m.clip = clip
    words = m.had[m.n.ToStr()].pages[m.pageAt].words
    first = invalid
    for each word in words
        if word.c = clip
            first = word
            exit for
        end if
    end for
    if first = invalid
        hideLights()
        return
    end if
    markWords(m.wordMark, words, "c", clip)
    if first.z <> m.sentence
        m.sentence = first.z
        markWords(m.sentenceMark, words, "z", first.z)
    end if
end sub

' The words whose `key` is `value` marked: one patch for each line of them.
sub markWords(mark as object, words as object, key as string, value as integer)
    used = 0
    run_ = invalid
    for each word in words
        if word[key] = value
            if run_ <> invalid and run_.y = word.y
                run_.to = word.x + word.d
            else
                if run_ <> invalid
                    patch(mark, used, run_)
                    used++
                end if
                run_ = { x: word.x, y: word.y, to: word.x + word.d, p: word.p }
            end if
        else if run_ <> invalid and word[key] > value
            exit for
        end if
    end for
    if run_ <> invalid
        patch(mark, used, run_)
        used++
    end if
    for i = used to mark.pool.Count() - 1
        mark.pool[i].visible = false
    end for
end sub

' One patch of a mark.
sub patch(mark as object, i as integer, r as object)
    if i >= mark.pool.Count()
        node = mark.group.createChild("Rectangle")
        node.color = mark.colour
        mark.pool.Push(node)
    end if
    node = mark.pool[i]
    node.translation = [r.x - 6, r.y - 2]
    node.width = r.to - r.x + 12
    node.height = Int(r.p * 1.3)
    node.visible = true
end sub

' Each turn of the screen's timer: the light where the sound is.
sub onTick()
    if m.ended or not m.sound or m.clip < 0 or m.pageAt < 0 then return
    said = m.had[m.n.ToStr()].said
    ms = heardAt() * 1000
    clip = m.clip
    count = said.begins.Count()
    track = said.trackOf[clip]
    if said.tracks[track].path <> m.track then return
    while clip + 1 < count
        if said.trackOf[clip + 1] <> track or said.begins[clip + 1] > ms then exit while
        clip++
    end while
    if clip = count - 1
        ' the chapter's last: after it the next one
        if ms > smilMs(said.ends[clip]) + 150
            chapterOver()
            return
        end if
    else if said.trackOf[clip + 1] <> track and ms > smilMs(said.ends[clip]) + 150
        playFrom(clip + 1)
        clip++
    end if
    if clip = m.clip then return
    page = pageOfClip(clip)
    if page < 0 then return
    if page <> m.pageAt then showPage(page)
    lightClip(clip)
end sub

' The chapter was heard: the next one, its sound going on when it is the same file's.
sub chapterOver()
    ' (a licence and the like after the last chapter that is read: the book was heard to its end)
    more = false
    for i = m.n + 1 to m.chapters.Count() - 1
        if m.chapters[i] then more = true
    end for
    if not more
        print "page: the book's end"
        m.playing = false
        m.audio.control = "pause"
        m.top.place = { over: true }
        m.ended = true
        return
    end if
    print "page: chapter "; m.n + 1; " heard to its end"
    m.flowing = true
    toChapter(m.n + 1, -1)
end sub

' ------------------------------------------------------------- the sound

' The sound from a clip: the same file is sent there, another is asked for.
sub playFrom(clip as integer)
    said = m.had[m.n.ToStr()].said
    track = said.tracks[said.trackOf[clip]]
    at = said.begins[clip] / 1000
    m.clip = clip
    m.stands = not m.playing
    if m.playing then m.ended = false
    if track.path = m.track and (m.audio.state = "playing" or m.audio.state = "paused" or m.audio.state = "buffering")
        ' (read on from one chapter into the next: it comes there by itself - sent there, it was
        ' silent for 0.9 s at each join, zip 05)
        if m.sound and Abs(heardAt() - at) < 0.6 then return
        if m.flowing and m.sound and heardAt() > at - 20 and heardAt() < at + 30
            print "page: the sound goes on, "; at - heardAt(); " s before the chapter's first word"
            return
        end if
        soundTo(at)
        if m.playing and m.audio.state = "paused" then m.audio.control = "resume"
        return
    end if
    m.sound = false
    m.track = track.path
    m.beginAt = at
    m.wanted = track
    m.asked.Mark()
    askAddress(false)
end sub

' The address of the sound wanted.
sub askAddress(fresh as boolean)
    t = m.wanted
    m.top.want = { offset: t.offset, length: t.length, type: t.kind, fresh: fresh }
end sub

' It is here.
sub onUrl()
    if m.top.url = "" or m.top.leave then return
    format = "m4a"
    if m.wanted.kind = "audio/mpeg" then format = "mp3"
    print "page: the sound, "; Int(m.wanted.length / 1048576); " MB, asked for from "; clockWords(m.beginAt)
    soundPlay(m.top.url, format, m.beginAt)
    if not m.playing then m.audio.control = "pause"
end sub

' The sound's state changed (sound.brs).
sub soundChanged(state as string)
    if state = "playing"
        ' the screensaver stays away while words are lit, and may come over a page that stands
        m.awake.disableScreenSaver = true
        m.tick.control = "start"
        m.top.findNode("keep").control = "start"
        m.ended = false
        tell("playing")
    else if state = "paused"
        m.awake.disableScreenSaver = false
        m.tick.control = "stop"
        tell("paused")
        if not m.ended then onKeep()
    else if state = "finished"
        m.awake.disableScreenSaver = false
        m.track = ""
        soundOver()
    else if state = "error"
        m.awake.disableScreenSaver = false
        if m.tries < 1 and m.wanted <> invalid
            m.tries++
            m.beginAt = m.base
            m.asked.Mark()
            askAddress(true)
            return
        end if
        m.track = ""
        tell("stopped")
        m.status.text = "No sound: error " + m.audio.errorCode.ToStr()
        return
    end if
    showStatus()
end sub

' A file of the sound came to its end: the chapter's next one, or the next chapter.
sub soundOver()
    if m.n < 0 or m.clip < 0 then return
    had = m.had[m.n.ToStr()]
    if had = invalid then return
    said = had.said
    for clip = m.clip + 1 to said.begins.Count() - 1
        if said.trackOf[clip] <> said.trackOf[m.clip]
            page = pageOfClip(clip)
            if page >= 0 and page <> m.pageAt then showPage(page)
            lightClip(clip)
            playFrom(clip)
            return
        end if
    end for
    chapterOver()
end sub

' (sound.brs: a page's sound is one file)
sub soundItem()
end sub

' It said where it is (sound.brs).
sub soundPlaced()
    m.tries = 0
    ' (some seconds of it are had by now: the server is free for the next chapter)
    if m.asked.TotalMilliseconds() > 8000 then askNext()
end sub

' Words of the reader's: why nothing plays.
sub onWords()
    m.status.text = m.top.words
end sub

' The server is to be told, when it is news (LinkTask says it again every 30 s).
sub tell(state as string)
    if state = m.told then return
    if state = "stopped" and m.told = "" then return
    m.told = state
    m.top.heard = state
end sub

' ------------------------------------------------------------- the keys

' To a clip, by a key: lit at once, the sound sent when the keys rest.
sub toClip(clip as integer)
    page = pageOfClip(clip)
    if page < 0 then return
    m.sound = false
    if page <> m.pageAt then showPage(page)
    lightClip(clip)
    m.settle.control = "stop"
    m.settle.control = "start"
end sub

' The keys rest.
sub onSettle()
    if m.clip < 0 then return
    playFrom(m.clip)
    onKeep()
end sub

' A sentence or a paragraph on or back: `places` says which each clip is in.
sub move(places as object, by as integer)
    count = places.Count()
    at = m.clip
    if at < 0 then return
    here = places[at]
    if by > 0
        while at < count and places[at] = here
            at++
        end while
        if at >= count
            toChapter(m.n + 1, -1)
            return
        end if
    else
        first = at
        while first > 0 and places[first - 1] = here
            first--
        end while
        ' (a second and a half into it, back is its own beginning)
        said = m.had[m.n.ToStr()].said
        if said.begins[at] - said.begins[first] > 1500
            at = first
        else if first = 0
            if m.n > 0 then toChapter(m.n - 1, -2)
            return
        else
            at = first - 1
            while at > 0 and places[at - 1] = places[first - 1]
                at--
            end while
        end if
    end if
    toClip(at)
end sub

' A page on or back, in a chapter without sound.
sub turnPage(by as integer)
    had = m.had[m.n.ToStr()]
    at = m.pageAt + by
    if at < 0
        toChapter(m.n - 1, -2)
    else if at >= had.pages.Count()
        if had.last then toChapter(m.n + 1, -1)
    else
        showPage(at)
    end if
end sub

' The book is left.
sub onLeave()
    if not m.top.leave then return
    print "page: left in chapter "; m.n + 1; ", at "; clockWords(heardAt()); " of its sound"
    m.awake.disableScreenSaver = false
    m.tick.control = "stop"
    m.settle.control = "stop"
    m.top.findNode("keep").control = "stop"
    if not m.ended then onKeep()
    soundEnd()
    tell("stopped")
    if m.reader <> invalid
        m.reader.unobserveField("said")
        m.reader.control = "STOP"
    end if
end sub

' Play, or pause.
sub playOrPause()
    if m.playing
        m.playing = false
        m.audio.control = "pause"
    else if m.ended
        ' (after its end: the book from its beginning)
        m.playing = true
        m.ended = false
        toChapter(m.start, -1)
    else
        m.playing = true
        if m.audio.state = "paused"
            m.audio.control = "resume"
        else if m.clip >= 0
            playFrom(m.clip)
        end if
    end if
    showStatus()
end sub

' Another size: the chapter laid out anew, at the same words.
sub toSize(at as integer)
    if at < 0 or at >= m.sizes.Count() or at = m.sizeAt then return
    m.sizeAt = at
    m.top.sizeAt = at
    m.had = {}
    m.asking = {}
    toChapter(m.n, m.clip)
    if m.menu <> invalid then fillMenu()
end sub

' The menu opened, Play / Pause chosen.
sub openMenu()
    m.menu = m.top.createChild("MenuPanel")
    m.menu.title = m.title
    fillMenu()
end sub

' Its rows as they are now.
sub fillMenu()
    rows = []
    had = m.had[m.n.ToStr()]
    ' (while a chapter is read anew nobody knows yet: as it was)
    if had = invalid or had.said.why <> "" or had.said.begins.Count() > 0
        if m.playing
            rows.Push({ key: "play", text: "Pause" })
        else
            rows.Push({ key: "play", text: "Play" })
        end if
    end if
    rows.Push({ key: "size", text: "Text size", value: "<   " + (m.sizeAt + 1).ToStr() + " of " + m.sizes.Count().ToStr() + "   >" })
    if m.n > 0 then rows.Push({ key: "before", text: "Previous chapter", value: m.n.ToStr() })
    if m.n + 1 < m.chapters.Count() then rows.Push({ key: "after", text: "Next chapter", value: (m.n + 2).ToStr() })
    m.menu.rows = rows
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
    else if row = "size" and (key = "left" or key = "right" or key = "OK")
        at = m.sizeAt + 1
        if key = "left" then at = m.sizeAt - 1
        ' (OK goes round, the arrows have ends)
        if key = "OK" then at = at mod m.sizes.Count()
        toSize(at)
    else if key = "OK"
        closeMenu()
        if row = "play" then playOrPause()
        if row = "before" then toChapter(m.n - 1, -1)
        if row = "after" then toChapter(m.n + 1, -1)
    end if
end sub

' A key of the remote; Back is the screen's behind it, unless the menu is open.
function onKeyEvent(key as string, press as boolean) as boolean
    if m.menu <> invalid
        if press then menuKey(key)
        return true
    end if
    if key = "back" then return false
    if not press or m.n < 0 then return true
    if key = "OK"
        openMenu()
        return true
    end if
    if key = "fastforward"
        toChapter(m.n + 1, -1)
        return true
    else if key = "rewind"
        toChapter(m.n - 1, -1)
        return true
    end if
    had = m.had[m.n.ToStr()]
    if had = invalid or m.pageAt < 0 then return true
    said = had.said
    if said.begins.Count() = 0
        if key = "right" or key = "down" then turnPage(1)
        if key = "left" or key = "up" then turnPage(-1)
    else if key = "play"
        playOrPause()
    else if key = "left"
        move(said.sentence, -1)
    else if key = "right"
        move(said.sentence, 1)
    else if key = "up"
        move(said.paragraph, -1)
    else if key = "down"
        move(said.paragraph, 1)
    end if
    return true
end function
