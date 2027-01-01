' The covers, in a thread of their own: one book at a time, those on the screen first, none
' while a book is open. A cover is taken out of its book by /book calls and KEPT in cachefs:
' (Roku's own place for what may be made again: it may throw it away), with the book's title and
' author as the book has them - a start shows them with no call.

sub init()
    m.top.functionName = "work"
end sub

' The most a picture may be, in the book and unpacked.
function coverMost() as integer
    return 12582912
end function

' Goes on until the app ends.
sub work()
    port = CreateObject("roMessagePort")
    m.top.observeField("books", port)
    m.top.observeField("measure", port)
    m.measuring = invalid
    pairsBegin()
    m.files = CreateObject("roFileSystem")
    if not m.files.Exists("cachefs:/covers") then CreateDirectory("cachefs:/covers")
    m.books = []
    m.done = []
    m.missed = []
    m.rounds = 0
    m.left_ = 0
    m.fails = {}
    if m.top.books <> invalid then begin(m.top.books)
    while true
        wait_ = 0
        if m.missed.Count() > 0 and m.rounds < 4 then wait_ = 15000
        if m.left_ > 0 then wait_ = 1
        if m.left_ > 0 and m.top.hold then wait_ = 500
        ' (the open book's lengths before any cover, a little apart: its sound comes from there too)
        if m.measuring <> invalid then wait_ = m.measuring.pause
        msg = Wait(wait_, port)
        if Type(msg) = "roSGNodeEvent"
            if msg.GetField() = "measure"
                measureBegin(msg.GetData())
            else
                begin(msg.GetData())
            end if
        else if m.measuring <> invalid
            measureOne()
        else if m.left_ > 0 and not m.top.hold
            nextBook()
        else if m.left_ = 0 and m.missed.Count() > 0 and not m.top.hold
            ' those whose server did not answer, once more
            for each i in m.missed
                m.done[i] = false
            end for
            m.left_ = m.missed.Count()
            m.missed = []
            m.fails = {}
            m.rounds++
        end if
    end while
end sub

' A new list.
sub begin(books as object)
    m.books = books
    m.list = m.top.list
    ' (a server may have been paired since: its covers came only at the next start, zip 09)
    pairsAgain()
    m.fails = {}
    m.rounds = 0
    m.done = []
    m.missed = []
    for i = 1 to books.Count()
        m.done.Push(false)
    end for
    m.left_ = books.Count()
    m.made = 0
    m.fromKept = 0
    m.clock = CreateObject("roTimespan")
end sub

' The next book: the first one not done from the screen's first on, then from the beginning.
sub nextBook()
    count = m.books.Count()
    near = m.top.near
    if near < 0 or near >= count then near = 0
    at = -1
    for k = 0 to count - 1
        i = (near + k) mod count
        if not m.done[i]
            at = i
            exit for
        end if
    end for
    if at < 0
        m.left_ = 0
        return
    end if
    m.done[at] = true
    m.left_--
    book = m.books[at]
    key = coverKey(book)
    facts = keptFacts(key)
    if facts <> invalid
        m.fromKept++
    else
        facts = coverOf(book, key)
        if facts = invalid
            m.missed.Push(at)
        else
            m.made++
        end if
    end if
    ' ("(Unabridged)" is no part of a name: Epubunum's ui-audio-only.md 6)
    if facts <> invalid and book.kind = "sound" then facts.title = plainTitle(facts.title)
    if facts <> invalid then m.top.said = { list: m.list, i: at, file: facts.file, title: facts.title, author: facts.author }
    if m.left_ = 0 then print "covers: "; count; " books - "; m.fromKept; " kept, "; m.made; " taken out of their books, "; m.missed.Count(); " whose server did not answer, in "; m.clock.TotalMilliseconds(); " ms"
end sub

' An audiobook's name without "(Unabridged)" and its like.
function plainTitle(title as string) as string
    return tidy(CreateObject("roRegex", "\s*([(\[](un)?abridged[)\]]|[-:] unabridged)", "i").ReplaceAll(title, ""))
end function

' A book's key: another size is another book, and a file of many one that has another name.
function coverKey(book as object) as string
    b = CreateObject("roByteArray")
    how = ""
    if book.alone = true then how = "/alone"
    if book.parts <> invalid then how = "/parts"
    b.FromAsciiString(book.library + "/" + book.path + "/" + book.size.ToStr().Trim() + how)
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return digest.Process(b)
end function

' What was kept of a book: { file, title, author }; invalid: nothing.
function keptFacts(key as string) as object
    name = "cachefs:/covers/" + key + ".json"
    if not m.files.Exists(name) then return invalid
    facts = ParseJson(ReadAsciiFile(name))
    if Type(facts) <> "roAssociativeArray" then return invalid
    file = textOf(facts.file)
    ' (the picture thrown away and its words not: made again)
    if file <> "" and not m.files.Exists(file) then return invalid
    return { file: file, title: tidy(facts.title), author: tidy(facts.author) }
end function

' A book opened for its cover; kept, unless its server did not answer (invalid).
function coverOf(book as object, key as string) as object
    clock = CreateObject("roTimespan")
    pair = m.pairs[book.server.id]
    if pair = invalid then return invalid
    if m.sessions[pair.id] = invalid
        ' (a server that does not answer now is not asked for each of its books)
        if m.fails[pair.id] <> invalid then return invalid
        if proveAnywhere(book.server) <> ""
            m.fails[pair.id] = true
            return invalid
        end if
    end if
    m.book = book
    m.zipWhy = ""
    facts = { file: "", title: "", author: "" }
    part = "tmp:/cover.bin"
    DeleteFile(part)
    had = false
    if book.kind = "epub"
        entries = zipOpen(book.size)
        if entries <> invalid
            m.quiet = true
            package = readPackage(entries)
            if package <> invalid
                facts.title = package.title
                facts.author = package.author
                if package.cover <> "" then had = zipFile(entries, package.cover, coverMost(), part)
            end if
            m.quiet = false
        end if
    else if LCase(book.path).EndsWith(".mp3")
        size& = book.size
        tags = mp3Tags(size&)
        ' (the album is the book; a file by itself among others goes by its own title, and one of many
        ' with no album by its folder's name)
        facts.title = tags.album
        if book.parts = invalid and (tags.album = "" or book.alone = true) then facts.title = tags.title
        facts.author = tags.author
        if tags.bytes <> invalid
            had = tags.bytes.WriteFile(part)
        else if tags.cover <> invalid
            if tags.cover.length <= coverMost()
                b = bookBytes(tags.cover.offset, tags.cover.length)
                if b <> invalid then had = b.WriteFile(part)
            end if
        end if
    else
        size& = book.size
        tags = soundTags(size&)
        facts.title = tags.title
        facts.author = tags.author
        if tags.cover <> invalid
            if tags.cover.length <= coverMost()
                b = bookBytes(tags.cover.offset, tags.cover.length)
                if b <> invalid then had = b.WriteFile(part)
            end if
        end if
    end if
    kind = ""
    if had then kind = pictureKind(part)
    size = 0
    if kind <> ""
        facts.file = "cachefs:/covers/" + key + kind
        stat = m.files.Stat(part)
        if stat.size <> invalid then size = stat.size
        if not keepFile(part, facts.file, {})
            print "covers: no room to keep one"
            facts.file = ""
        end if
    end if
    DeleteFile(part)
    ' (a call that failed is no answer to keep: it is asked again at the next start)
    if m.unread <> true then WriteAsciiFile("cachefs:/covers/" + key + ".json", FormatJson(facts))
    print "covers: "; book.title; " - "; Int(size / 1024); " KB "; kind; " after "; m.zipRead; " bytes read, "; clock.TotalMilliseconds(); " ms "; m.zipWhy
    return facts
end function

' The lengths of an open book's files are wanted: those kept are said at once.
sub measureBegin(ask as object)
    m.measuring = invalid
    book = ask.book
    if book = invalid or book.parts = invalid then return
    file = "cachefs:/covers/" + coverKey(book) + ".len"
    count = book.parts.Count()
    s = []
    if m.files.Exists(file)
        kept = ParseJson(ReadAsciiFile(file))
        if Type(kept) = "roAssociativeArray"
            if Type(kept.s) = "roArray" and numberOf(kept.total) = book.total and kept.s.Count() = count then s = kept.s
        end if
    end if
    if s.Count() = count
        m.top.lengths = { path: book.path, s: s }
        return
    end if
    for i = 1 to count
        s.Push(0)
    end for
    pairsAgain()
    ' the one that is heard, the next, the one before, then the others on and round
    order = [ask.from, (ask.from + 1) mod count]
    if ask.from > 0 and count > 2 then order.Push(ask.from - 1)
    for i = 2 to count - 1
        n = (ask.from + i) mod count
        if n <> ask.from - 1 or ask.from = 0 then order.Push(n)
    end for
    ' (the sound's own start first: it is not to wait for this)
    m.measuring = { book: book, file: file, s: s, order: order, at: 0, bad: 0, pause: 5000, clock: CreateObject("roTimespan") }
end sub

' One file's length read.
sub measureOne()
    w = m.measuring
    w.pause = 100
    if m.sessions[w.book.server.id] = invalid
        if proveAnywhere(w.book.server) <> ""
            w.bad++
            w.pause = 5000
            if w.bad > 5 then m.measuring = invalid
            return
        end if
    end if
    n = w.order[w.at]
    part = w.book.parts[n]
    size& = part.size
    m.book = { server: w.book.server, library: w.book.library, path: part.path }
    m.unread = false
    long = mp3Length(size&)
    if m.unread = true
        w.bad++
        w.pause = 3000
        if w.bad > 5 then m.measuring = invalid
        return
    end if
    w.s[n] = long
    w.at++
    if w.at = 1 or w.at mod 4 = 0 or w.at = w.order.Count() then m.top.lengths = { path: w.book.path, s: w.s }
    if w.at < w.order.Count() then return
    WriteAsciiFile(w.file, FormatJson({ total: w.book.total, s: w.s }))
    sum = 0
    unknown = 0
    for each one in w.s
        sum += one
        if one <= 0 then unknown++
    end for
    print "lengths: "; w.s.Count(); " files, "; clockWords(sum); " in all, "; unknown; " not found, in "; w.clock.TotalMilliseconds() - 5000; " ms"
    m.measuring = invalid
end sub
