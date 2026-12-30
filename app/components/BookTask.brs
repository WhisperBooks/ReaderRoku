' A book opened and its chapters made pages, in a thread of its own. Asked through `ask`,
' answered through `said`:
'   open { book }        -> book { why, title, chapters: [has it sound], start }
'   chapter { n, size }  -> chapter { n, size, why, tracks: [{ offset, length, kind, path }], begins,
'                           ends (as the book writes them), trackOf, sentence, paragraph }, then
'                           pages { n, size, pages, last }: ten at a time.
' A page: { words: [{ w, x, y, d its width, s, c }], c0, c1 its first and last clip (-1: none) }.

sub init()
    m.top.functionName = "work"
end sub

' Answers until the book is left.
sub work()
    port = CreateObject("roMessagePort")
    m.top.observeField("ask", port)
    pairsBegin()
    m.fonts = []
    for each file in ["Regular", "Italic", "Bold"]
        registry = CreateObject("roFontRegistry")
        took = registry.Register("pkg:/fonts/Gelasio-" + file + ".ttf")
        ' (by its own name: whether a registry knows only its own files is nowhere said)
        m.fonts.Push({ registry: registry, family: "Gelasio Reader " + file })
        if not took or registry.GetFont("Gelasio Reader " + file, 44, false, false) = invalid then print "book: the font "; file; " was NOT taken"
    end for
    m.widths = {}
    m.read = {}
    first = m.top.ask
    if first <> invalid then doAsked(first)
    while true
        msg = Wait(0, port)
        if Type(msg) = "roSGNodeEvent"
            ask = msg.GetData()
            ' (the first may come both ways)
            if ask.what <> "open" or m.book = invalid then doAsked(ask)
        end if
    end while
end sub

' One thing asked.
sub doAsked(ask as object)
    if ask.what = "open"
        openBook(ask.book)
    else if ask.what = "chapter"
        openChapter(ask.n, ask.size)
    end if
end sub

' The book's directory and package.
sub openBook(book as object)
    m.book = book
    clock = CreateObject("roTimespan")
    said = { what: "book", why: "", title: "", chapters: [], start: 0 }
    why = proveAnywhere(book.server)
    if why = ""
        m.entries = zipOpen(book.size)
        why = m.zipWhy
        if m.entries <> invalid
            print "book: """; book.title; """ - "; m.entries.Count(); " files in it, its directory in "; clock.TotalMilliseconds(); " ms"
            m.package = readPackage(m.entries)
            why = m.zipWhy
            if m.package <> invalid
                why = ""
                said.title = m.package.title
                withSound = 0
                for i = 0 to m.package.chapters.Count() - 1
                    has = m.package.chapters[i].overlay <> ""
                    if has
                        if withSound = 0 then said.start = i
                        withSound++
                    end if
                    said.chapters.Push(has)
                end for
                print "book: opened in "; clock.TotalMilliseconds(); " ms - "; said.chapters.Count(); " chapters, "; withSound; " with sound"
            end if
        end if
    end if
    said.why = why
    if why <> "" then print "book: not opened - "; why
    m.top.said = said
end sub

' A chapter: read once, laid out for each size of the text it is asked in.
sub openChapter(n as integer, size as integer)
    clock = CreateObject("roTimespan")
    key = n.ToStr()
    c = m.read[key]
    if c = invalid
        c = readChapter(n)
        ' this one and the one before are kept
        for each old in m.read.Keys()
            if Abs(Val(old, 10) - n) > 1 then m.read.Delete(old)
        end for
        if c.why = "" then m.read[key] = c
    end if
    said = { what: "chapter", n: n, size: size, why: c.why }
    if c.why = ""
        said.tracks = c.tracks
        said.begins = c.clips.begins
        said.ends = c.clips.ends
        said.trackOf = c.clips.trackOf
        said.sentence = c.places.sentence
        said.paragraph = c.places.paragraph
    end if
    m.top.said = said
    if c.why = "" then layOut(c.text, n, size, clock)
end sub

' A chapter's words and clips.
function readChapter(n as integer) as object
    chapter = m.package.chapters[n]
    clock = CreateObject("roTimespan")
    c = { why: "", tracks: [] }
    text = zipText(m.entries, chapter.path, 33554432)
    if text = invalid
        c.why = m.zipWhy
        print "book: chapter "; n + 1; " - "; c.why
        return c
    end if
    c.clips = { ids: {}, begins: [], ends: [], trackOf: [], tracks: [] }
    if chapter.overlay <> ""
        smil = zipText(m.entries, chapter.overlay, 67108864)
        if smil = invalid
            print "book: chapter "; n + 1; " - its sound's times: "; m.zipWhy
        else
            clock.Mark()
            c.clips = readClips(smil, folderOf(chapter.overlay))
            print "book: "; c.clips.begins.Count(); " clips in "; clock.TotalMilliseconds(); " ms"
            for each path in c.clips.tracks
                place = storedPlace(m.entries, path)
                if place = invalid
                    print "book: the sound - "; m.zipWhy
                    c.clips = { ids: {}, begins: [], ends: [], trackOf: [], tracks: [] }
                    c.tracks = []
                    exit for
                end if
                place.path = path
                place.kind = "audio/mp4"
                if LCase(Right(path, 4)) = ".mp3" then place.kind = "audio/mpeg"
                c.tracks.Push(place)
            end for
        end if
    end if
    clock.Mark()
    c.text = readWords(text, c.clips)
    wordsTook = clock.TotalMilliseconds()
    clock.Mark()
    c.places = placesOf(c.text, c.clips.begins.Count())
    print "book: chapter "; n + 1; " - "; c.text.words.Count(); " words in "; c.text.blocks.Count(); " paragraphs in "; wordsTook; " ms, their sentences in "; clock.TotalMilliseconds(); " ms"
    return c
end function

' A word's width in a style and a size: measured once.
function widthOf(word as string, style as integer, size as integer) as integer
    key = style.ToStr() + "/" + size.ToStr()
    known = m.widths[key]
    if known = invalid
        known = { cache: CreateObject("roAssociativeArray"), font: m.fonts[style].registry.GetFont(m.fonts[style].family, size, false, false) }
        known.cache.SetModeCaseSensitive()
        m.widths[key] = known
    end if
    width = known.cache[word]
    if width = invalid
        width = known.font.GetOneLineWidth(word, 4000)
        known.cache[word] = width
    end if
    return width
end function

' The pages: lines filled to both edges, headings in the middle, larger and bold.
sub layOut(text as object, n as integer, size as integer, clock as object)
    left_ = 160
    right_ = 1760
    top_ = 90
    bottom = 930
    words = text.words
    blocks = text.blocks
    sent = 0
    batch = []
    page = []
    y = top_
    line = []
    x = left_
    block = -1
    kind = "p"
    pointSize = size
    height = Int(size * 1.45)
    blank = 0
    count = words.Count()
    for i = 0 to count
        word = invalid
        newBlock = false
        if i < count
            word = words[i]
            newBlock = word.b <> block
        end if
        if word = invalid or newBlock or word.n
            ' the line before ends here as it is
            if line.Count() > 0
                putLine(page, line, false, kind = "h", left_, right_)
                line = []
                y += height
            end if
            if word = invalid then exit for
            x = left_
            if newBlock
                before = kind
                block = word.b
                kind = blocks[block]
                pointSize = size
                if kind = "h" then pointSize = Int(size * 1.3)
                if kind = "n" then pointSize = Int(size * 0.85)
                height = Int(pointSize * 1.45)
                if kind = "h" and page.Count() > 0
                    y += Int(size * 1.2)
                    ' (no heading at a page's foot)
                    if y + height * 3 > bottom then y = bottom
                else if before = "h" and page.Count() > 0
                    y += Int(size * 0.6)
                else if kind = "p" and block > 0
                    x = left_ + size
                end if
                blank = widthOf("n n", 0, pointSize) - widthOf("nn", 0, pointSize)
            end if
        end if
        style = word.s
        if kind = "h" then style = 2
        width = widthOf(word.w, style, pointSize)
        if word.g and line.Count() > 0
            x = line[line.Count() - 1].x + line[line.Count() - 1].d
        else if x + width > right_ and line.Count() > 0
            putLine(page, line, kind <> "h", kind = "h", left_, right_)
            line = []
            y += height
            x = left_
        end if
        if line.Count() = 0 and y + height > bottom
            batch.Push(pageOf(page))
            page = []
            y = top_
            if batch.Count() = 1 and sent = 0 then print "book: the first page laid out "; clock.TotalMilliseconds(); " ms after its chapter was asked for"
            if batch.Count() >= 10 or sent = 0
                sent += batch.Count()
                m.top.said = { what: "pages", n: n, size: size, pages: batch, last: false }
                batch = []
            end if
        end if
        line.Push({ w: word.w, x: x, y: y, d: width, s: style, c: word.c, p: pointSize, g: word.g })
        x += width + blank
    end for
    if page.Count() > 0 or sent + batch.Count() = 0 then batch.Push(pageOf(page))
    sent += batch.Count()
    m.top.said = { what: "pages", n: n, size: size, pages: batch, last: true }
    print "book: chapter "; n + 1; " at size "; size; " - "; sent; " pages, all in "; clock.TotalMilliseconds(); " ms"
end sub

' A line's words given to the page: filled to the right edge, or in the middle, or as they are.
sub putLine(page as object, line as object, filled as boolean, middle as boolean, left_ as integer, right_ as integer)
    count = line.Count()
    last = line[count - 1]
    room = right_ - last.x - last.d
    if middle
        for each word in line
            word.x += Int(room / 2)
            page.Push(word)
        end for
        return
    end if
    gaps = 0
    if filled
        for i = 1 to count - 1
            if not line[i].g then gaps++
        end for
    end if
    more = 0.0
    if gaps > 0 and room > 0 then more = room / gaps
    gap = 0
    for i = 0 to count - 1
        if i > 0 and not line[i].g then gap++
        line[i].x += more * gap
        page.Push(line[i])
    end for
end sub

' A page of words, with its first and last clip.
function pageOf(words as object) as object
    first = -1
    last = -1
    for each word in words
        if word.c >= 0
            if first < 0 or word.c < first then first = word.c
            if word.c > last then last = word.c
        end if
    end for
    return { words: words, c0: first, c1: last }
end function
