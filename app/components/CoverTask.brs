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
    pairsBegin()
    m.files = CreateObject("roFileSystem")
    CreateDirectory("cachefs:/covers")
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
        msg = Wait(wait_, port)
        if Type(msg) = "roSGNodeEvent"
            begin(msg.GetData())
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
        if not CopyFile(part, facts.file)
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

' What a file's first bytes say it is: ".jpg", ".png", ".webp", ".gif"; "": no picture.
function pictureKind(file as string) as string
    b = CreateObject("roByteArray")
    if not b.ReadFile(file, 0, 12) then return ""
    if b.Count() < 12 then return ""
    if b[0] = 255 and b[1] = 216 and b[2] = 255 then return ".jpg"
    if b[0] = 137 and b[1] = 80 and b[2] = 78 and b[3] = 71 then return ".png"
    if b[0] = 82 and b[1] = 73 and b[2] = 70 and b[3] = 70 and b[8] = 87 and b[9] = 69 then return ".webp"
    if b[0] = 71 and b[1] = 73 and b[2] = 70 then return ".gif"
    return ""
end function
