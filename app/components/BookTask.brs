' A book opened and its chapters made pages, in a thread of its own. Asked through `ask`,
' answered through `said`:
'   open { book }        -> book { why, title, chapters: [has it sound], start }
'   chapter { n, size }  -> chapter { n, size, why, tracks: [{ offset, length, kind, path }], begins,
'                           ends (as the book writes them), trackOf, sentence, paragraph }, then
'                           pages { n, size, pages, last }: ten at a time.
' A page: { words: [{ w, x, y, d its width, s, c, z its sentence }], c0, c1 its first and last clip (-1: none) }.
' A picture is a word with no text: { pic its file, h its height, clear } besides.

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
    ' the book's pictures looked at, by their paths in it
    m.pics = CreateObject("roAssociativeArray")
    m.pics.SetModeCaseSensitive()
    m.files = CreateObject("roFileSystem")
    if not m.files.Exists("cachefs:/pictures") then CreateDirectory("cachefs:/pictures")
    ' their files; and those for which there was no room there: the last book's go
    m.mine = CreateObject("roAssociativeArray")
    m.mine.SetModeCaseSensitive()
    m.loose = 0
    for each one in m.files.GetDirectoryListing("tmp:/")
        if Left(one, 6) = "loose-" then DeleteFile("tmp:/" + one)
    end for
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
    if c.why = "" then layOut(c.text, n, size, clock, c.clips.begins.Count() > 0)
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
    c.text = readWords(text, c.clips, folderOf(chapter.path))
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

' A picture of the book, KEPT in cachefs: as the covers are: { file, w, h, clear }; file "": it cannot
' be shown.
function pictureOf(path as string) as object
    pic = m.pics[path]
    ' (Roku may throw away what lies in cachefs:)
    if pic <> invalid
        if pic.file = "" or m.files.Exists(pic.file) then return pic
        m.pics.Delete(path)
    end if
    pic = { file: "", w: 0, h: 0, clear: false }
    b = CreateObject("roByteArray")
    b.FromAsciiString(m.book.library + "/" + m.book.path + "/" + m.book.size.ToStr().Trim() + "/" + path)
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    name = "cachefs:/pictures/" + digest.Process(b)
    kind = ""
    for each one in [".jpg", ".png", ".gif", ".webp"]
        if kind = "" and m.files.Exists(name + one) then kind = one
    end for
    if kind = ""
        part = "tmp:/picture.bin"
        if zipFile(m.entries, path, 12582912, part)
            kind = pictureKind(part)
            if kind = ""
                print "book: "; path; " - no picture that Roku shows"
            else if not keepFile(part, name + kind, m.mine)
                ' (in memory, until another book is opened)
                m.loose++
                name = "tmp:/loose-" + m.loose.ToStr()
                if not CopyFile(part, name + kind)
                    print "book: no room for a picture"
                    kind = ""
                end if
            end if
        else
            print "book: a picture - "; m.zipWhy
            ' (a server that did not answer: asked again when the chapter is laid out anew)
            if m.unread = true and m.entries[path] <> invalid then return pic
        end if
        DeleteFile(part)
    end if
    if kind <> ""
        size = pictureSize(name + kind, kind)
        if size.w > 0 and size.h > 0
            pic = { file: name + kind, w: size.w, h: size.h, clear: size.clear }
            m.mine[pic.file] = true
        else
            print "book: "; path; " - its size was not found"
        end if
    end if
    m.pics[path] = pic
    return pic
end function

' How many pictures follow each other from here, with no word between them.
function picturesFrom(words as object, at as integer) as integer
    till = at
    while till < words.Count()
        if words[till].img = invalid then exit while
        till++
    end while
    return till - at
end function

' Whether a page has words already; `sound`: words that are heard.
function hasWords(page as object, sound as boolean) as boolean
    for each word in page
        if word.pic = invalid and (word.c >= 0 or not sound) then return true
    end for
    return false
end function

' How high the text from a word on is, until the next picture: a third of a page at most.
function textAfter(words as object, blocks as object, from as integer, size as integer, wide as integer) as integer
    high = 0
    x = 0
    block = -1
    line = 0
    style = 0
    pointSize = size
    for i = from to words.Count() - 1
        word = words[i]
        if word.img <> invalid then exit for
        if word.b <> block or word.n
            if word.b <> block
                ' (the space before it, as in layOut)
                if blocks[word.b] = "h" then high += Int(size * 1.2)
                if block >= 0 and blocks[word.b] <> "h" and blocks[block] = "h" then high += Int(size * 0.6)
            end if
            block = word.b
            pointSize = size
            style = 0
            if blocks[block] = "h"
                pointSize = Int(size * 1.3)
                style = 2
            end if
            line = Int(pointSize * 1.45)
            high += line
            x = 0
            if blocks[block] = "p" then x = size
        end if
        width = widthOf(word.w, style, pointSize)
        if x + width > wide
            high += line
            x = 0
        end if
        x += width + Int(pointSize / 4)
        if high > 280 then return 280
    end for
    return high
end function

' The pictures of one row from here on: up to three side by side, none that cannot be shown.
function pictureRow(words as object, at as integer) as object
    row = []
    for i = at to at + 2
        if i >= words.Count() then exit for
        if words[i].img = invalid then exit for
        pic = pictureOf(words[i].img)
        if pic.file = "" then exit for
        row.Push(pic)
    end for
    return row
end function

' A picture's height in a row of this height: MADE FOR A PAGE HELD IN THE HAND, up to three times its size here.
function highOf(pic as object, high as integer) as integer
    if pic.h * 3 < high then return pic.h * 3
    return high
end function

' How high a row can be: it fits the width, and no picture is more than three times its size.
function rowHeight(row as object, wide as integer, most as integer) as integer
    ' (what the small ones take is theirs, the others share the rest)
    wide = wide - 40 * (row.Count() - 1)
    high = 0
    for each pic in row
        if highOf(pic, most) > high then high = highOf(pic, most)
    end for
    for tries = 1 to 4
        sum = 0.0
        for each pic in row
            sum += pic.w * highOf(pic, high) / pic.h
        end for
        if sum <= wide then exit for
        high = Int(high * wide / sum)
    end for
    if high < 1 then high = 1
    return high
end function

' A row of pictures given to the page, in its middle.
sub putRow(page as object, row as object, words as object, at as integer, high as integer, y as integer, left_ as integer, right_ as integer)
    widths = []
    sum = 40 * (row.Count() - 1)
    for each pic in row
        width = Int(pic.w * highOf(pic, high) / pic.h)
        if width < 1 then width = 1
        widths.Push(width)
        sum += width
    end for
    x = left_ + Int((right_ - left_ - sum) / 2)
    for i = 0 to row.Count() - 1
        word = words[at + i]
        own = highOf(row[i], high)
        page.Push({ w: "", x: x, y: y + Int((high - own) / 2), d: widths[i], h: own, pic: row[i].file, clear: row[i].clear, s: 0, c: word.c, p: Int(own / 1.3), g: false, z: word.z })
        x += widths[i] + 40
    end for
end sub

' A page is full: it goes to those that are to be told, ten at a time, the first at once.
sub pageDone(o as object, page as object)
    o.batch.Push(pageOf(page))
    if o.batch.Count() = 1 and o.sent = 0 then print "book: the first page laid out "; o.clock.TotalMilliseconds(); " ms after its chapter was asked for"
    ' (pictures take their time: what is ready is told each second)
    if o.batch.Count() >= 10 or o.sent = 0 or o.told.TotalMilliseconds() > 1000
        o.told.Mark()
        o.sent += o.batch.Count()
        m.top.said = { what: "pages", n: o.n, size: o.size, pages: o.batch, last: false }
        o.batch = []
    end if
end sub

' The pages: lines filled to both edges, headings in the middle, larger and bold; a picture in the
' middle of a line of its own. THE SOUND TURNS TO PAGES THAT HAVE WORDS: a picture under words has what
' is left of their page, one that begins a page leaves room for the words after it.
sub layOut(text as object, n as integer, size as integer, clock as object, sound as boolean)
    left_ = 160
    right_ = 1760
    top_ = 90
    bottom = 930
    words = text.words
    blocks = text.blocks
    o = { batch: [], sent: 0, n: n, size: size, clock: clock, told: CreateObject("roTimespan") }
    page = []
    placed = 0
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
                putLine(page, line, false, kind = "h", right_)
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
                    ' (no heading at a page's foot; under a picture it is a line of the picture's)
                    if y + height * 3 > bottom and hasWords(page, false) then y = bottom
                else if before = "h" and page.Count() > 0
                    y += Int(size * 0.6)
                else if kind = "p" and block > 0
                    x = left_ + size
                end if
                blank = widthOf("n n", 0, pointSize) - widthOf("nn", 0, pointSize)
            end if
        end if
        if newBlock and kind = "i"
            ' (placed with the one before it, side by side)
            if i >= placed
                gap = Int(size * 0.4)
                above = 0
                if page.Count() > 0 then above = gap
                row = pictureRow(words, i)
                if row.Count() = 0
                    placed = i + 1
                    ' (what it shows, in words, when the book has them)
                    alt = shortened(word.alt, Int(size * 0.85), right_ - left_)
                    if alt <> ""
                        pointSize = Int(size * 0.85)
                        if y + above + Int(pointSize * 1.45) > bottom
                            pageDone(o, page)
                            page = []
                            y = top_
                            above = 0
                        end if
                        putLine(page, [{ w: alt, x: left_, y: y + above, d: widthOf(alt, 1, pointSize), s: 1, c: word.c, p: pointSize, g: false, z: word.z }], false, true, right_)
                        y += above + Int(pointSize * 1.45) + gap
                    end if
                else
                    placed = i + row.Count()
                    ' (the rows still to come, this one among them, share the page)
                    run_ = picturesFrom(words, i)
                    rows = Int((run_ + 2) / 3)
                    wide = right_ - left_
                    whole = bottom - top_
                    if count > run_ then whole = whole - textAfter(words, blocks, i + run_, size, wide) - gap
                    best = rowHeight(row, wide, Int((whole - gap * (rows - 1)) / rows))
                    room = Int((bottom - y - above - gap * (rows - 1)) / rows)
                    ' (A PAGE THAT HAS ITS WORDS: all that is left of it is the pictures')
                    if not hasWords(page, sound)
                        if page.Count() > 0 and count > run_ then room = room - textAfter(words, blocks, i + run_, size, wide) - gap
                    end if
                    high = rowHeight(row, wide, best)
                    if page.Count() = 0
                        room = best
                    else if room < best
                        ' (the chapter's last: no words come after it to bring its page)
                        if (room >= 260 and room >= best * 0.6) or (sound and i + run_ = count and room >= 150 and hasWords(page, sound))
                            high = rowHeight(row, wide, room)
                        else
                            pageDone(o, page)
                            page = []
                            y = top_
                            above = 0
                        end if
                    else
                        high = rowHeight(row, wide, room)
                    end if
                    if count = 1 then above = Int((bottom - top_ - high) / 2)
                    putRow(page, row, words, i, high, y + above, left_, right_)
                    y += above + high + gap
                end if
            end if
        else
            style = word.s
            if kind = "h" then style = 2
            width = widthOf(word.w, style, pointSize)
            if word.g and line.Count() > 0
                x = line[line.Count() - 1].x + line[line.Count() - 1].d
            else if x + width > right_ and line.Count() > 0
                putLine(page, line, kind <> "h", kind = "h", right_)
                line = []
                y += height
                x = left_
            end if
            if line.Count() = 0 and y + height > bottom
                pageDone(o, page)
                page = []
                y = top_
            end if
            line.Push({ w: word.w, x: x, y: y, d: width, s: style, c: word.c, p: pointSize, g: word.g, z: word.z })
            x += width + blank
        end if
    end for
    if page.Count() > 0 or o.sent + o.batch.Count() = 0 then o.batch.Push(pageOf(page))
    o.sent += o.batch.Count()
    m.top.said = { what: "pages", n: n, size: size, pages: o.batch, last: true }
    print "book: chapter "; n + 1; " at size "; size; " - "; o.sent; " pages, all in "; clock.TotalMilliseconds(); " ms"
end sub

' Words for a picture that cannot be shown, on one line: "" none.
function shortened(text as string, size as integer, room as integer) as string
    if text = "" then return ""
    if widthOf("[" + text + "]", 1, size) <= room then return "[" + text + "]"
    kept = ""
    for each word in text.Split(" ")
        if widthOf("[" + kept + " " + word + " ...]", 1, size) > room then exit for
        if kept <> "" then kept += " "
        kept += word
    end for
    if kept = "" then return ""
    return "[" + kept + " ...]"
end function

' A line's words given to the page: filled to the right edge, or in the middle, or as they are.
sub putLine(page as object, line as object, filled as boolean, middle as boolean, right_ as integer)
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
