' The calls to the servers, in a thread of their own, and the pairings (kept in the box's
' registry, section "link": the reader's id, and a line a server). Asked through the field
' `ask`, answered through `said`:
'   known                        -> { servers, size, stayOn }: those paired, the text's size kept (-1 none),
'                                   whether the screensaver stays away from an audiobook
'   pair { server }              -> { server, why }: "" = it shows a code now
'   confirm { server, code }     -> { server, why }: "" = paired
'   open { server }              -> { server, why, books }: its audiobooks and .epub books
'   slice { book, want }         -> { book, why, url, want }: where the player streams it from;
'                                   want: { offset, length, type, fresh }; a book of many files:
'                                   { from, type, fresh } -> urls, from that file to the last
'   playing { book, state, path } -> nothing: the server is told what is heard (path: which file)
'   forget { server }            -> { server }: the pairing dropped here
'   greet { server }             -> nothing: a paired one that was found is asked for its proof
'                                   while nothing else is asked, so that a silence passes unseen
'   place { book, place }        -> nothing: where the book is, kept; { over: true }: at its end
'   size { at }                  -> nothing: the text's size, kept
'   stayOn { on }                -> nothing: the screensaver's switch, kept

sub init()
    m.top.functionName = "work"
end sub

' Answers until the app ends.
sub work()
    port = CreateObject("roMessagePort")
    m.top.observeField("ask", port)
    m.tookPlaying = {}
    m.noPlaying = {}
    ' what is heard now, said again every 30 s FROM HERE: behind Roku's screensaver the
    ' screen's own thread stands still and this one goes on
    m.now = invalid
    m.beat = CreateObject("roTimespan")
    m.greets = []
    m.place = invalid
    m.placeClock = CreateObject("roTimespan")
    m.settings = CreateObject("roRegistrySection", "settings")
    pairsBegin(true)
    loadPlaces()
    wrong = linkTest()
    if wrong = "" then wrong = "passed their test"
    print "link: the hashes - "; wrong; "; "; m.pairs.Count(); " server(s) paired"
    m.top.said = { what: "ready" }
    while true
        msg = Wait(1000, port)
        if Type(msg) = "roSGNodeEvent" then doAsked(msg.GetData())
        if m.now <> invalid and m.beat.TotalMilliseconds() >= 30000
            goOnPlace()
            tellPlaying(m.now.book, m.now.state, m.now.path)
        end if
        if msg = invalid then greetOne()
    end while
end sub

' One thing asked.
sub doAsked(ask as object)
    what = ask.what
    if what = "known"
        list = []
        for each id in m.pairs
            p = m.pairs[id]
            list.Push({ id: p.id, name: p.name, nick: p.nick, host: p.host, port: p.port, link: 3, version: "" })
        end for
        sizeAt = -1
        if m.settings.Exists("size") then sizeAt = Val(m.settings.Read("size"), 10)
        m.top.said = { what: "known", servers: list, size: sizeAt, stayOn: m.settings.Read("stayOn") = "yes" }
    else if what = "pair"
        m.top.said = { what: "pair", server: ask.server, why: askPair(ask.server) }
    else if what = "confirm"
        m.top.said = { what: "confirm", server: ask.server, why: confirm(ask.server, ask.code) }
    else if what = "open"
        m.top.said = openServer(ask.server)
    else if what = "slice"
        m.top.said = slice(ask.book, ask.want)
    else if what = "playing"
        tellPlaying(ask.book, ask.state, textOf(ask.path))
    else if what = "greet"
        if m.pairs[ask.server.id] <> invalid then m.greets.Push({ server: ask.server, tries: 0 })
    else if what = "place"
        keepPlace(ask.book, ask.place)
    else if what = "size"
        m.settings.Write("size", ask.at.ToStr())
        m.settings.Flush()
    else if what = "stayOn"
        word = "no"
        if ask.on then word = "yes"
        m.settings.Write("stayOn", word)
        m.settings.Flush()
    else if what = "forget"
        m.pairs.Delete(ask.server.id)
        m.sessions.Delete(ask.server.id)
        keep()
        print "link: "; shownName(ask.server); " - the pairing forgotten here"
        m.top.said = { what: "forget", server: ask.server }
    end if
end sub

' One paired server asked for its proof, when nobody waits for anything: the first call to a
' PicoPanel is lost now and then (seen by both readers), and it is better lost here.
sub greetOne()
    if m.greets.Count() = 0 then return
    greet = m.greets.Shift()
    pair = m.pairs[greet.server.id]
    if pair = invalid or m.sessions[greet.server.id] <> invalid then return
    why = prove(pair, greet.server.host, greet.server.port, 2500)
    if why = "" then return
    greet.tries++
    print "link: "; shownName(greet.server); " greeted - "; why; ", "; greet.tries; " time(s)"
    if greet.tries < 4 and why.StartsWith("no answer") then m.greets.Push(greet)
end sub

' ------------------------------------------------------------- the places

' The most books whose place is kept: the registry is small.
function placesMost() as integer
    return 60
end function

' The places read: by the book's key, { n chapter, c clip, t seconds, w when }.
sub loadPlaces()
    m.placeKept = CreateObject("roRegistrySection", "places")
    m.places = {}
    for each key in m.placeKept.GetKeyList()
        p = ParseJson(m.placeKept.Read(key))
        if Type(p) = "roAssociativeArray" then m.places[key] = { n: Int(numberOf(p.n)), c: Int(numberOf(p.c)), t: Int(numberOf(p.t)), w: Int(numberOf(p.w)) }
    end for
    print "link: the place kept in "; m.places.Count(); " book(s)"
end sub

' A book's key: its library and its path, whichever server has the library now.
function placeKey(library as string, path as string) as string
    b = CreateObject("roByteArray")
    b.FromAsciiString(library + "/" + path)
    digest = CreateObject("roEVPDigest")
    digest.Setup("md5")
    return Left(digest.Process(b), 20)
end function

' Where a book is, kept; at its end it has no place.
sub keepPlace(book as object, place as object)
    key = placeKey(book.library, book.path)
    if place.over = true
        m.place = invalid
        if m.places[key] <> invalid
            m.places.Delete(key)
            m.placeKept.Delete(key)
            m.placeKept.Flush()
        end if
        return
    end if
    m.place = { book: book, place: place }
    m.placeClock.Mark()
    writePlace(key, place)
end sub

' A place written; the oldest goes when there are too many.
sub writePlace(key as string, place as object)
    p = { n: Int(numberOf(place.n)), c: Int(numberOf(place.c)), t: Int(numberOf(place.t)), w: CreateObject("roDateTime").AsSeconds() }
    m.places[key] = p
    if m.places.Count() > placesMost()
        oldest = key
        for each k in m.places
            if m.places[k].w < m.places[oldest].w then oldest = k
        end for
        m.places.Delete(oldest)
        m.placeKept.Delete(oldest)
    end if
    m.placeKept.Write(key, FormatJson(p))
    if not m.placeKept.Flush() then print "link: the place could NOT be kept"
end sub

' Behind the screensaver an audiobook goes on and its screen says nothing: its place is reckoned
' from the last one said.
sub goOnPlace()
    if m.now = invalid or m.place = invalid then return
    if m.now.state <> "playing" or m.place.book.kind <> "sound" then return
    if m.place.book.path <> m.now.book.path or m.placeClock.TotalMilliseconds() < 90000 then return
    t = numberOf(m.place.place.t) + m.placeClock.TotalSeconds()
    parts = m.place.book.parts
    if parts <> invalid
        ' (file after file; one whose length is not known: the place stays where it was last seen)
        long = m.place.place.lengths
        if long = invalid or long.Count() <> parts.Count() then return
        n = Int(numberOf(m.place.place.n))
        while n < parts.Count() - 1
            if long[n] <= 0 then return
            if t < long[n] then exit while
            t = t - long[n]
            n++
        end while
        if t >= long[n] - 5 then return
        m.now.path = parts[n].path
        writePlace(placeKey(m.place.book.library, m.place.book.path), { n: n, t: t })
        return
    end if
    if t < numberOf(m.place.place.length) - 5 then writePlace(placeKey(m.place.book.library, m.place.book.path), { t: t })
end sub

' POST /pair: the server shows a code.
function askPair(server as object) as string
    got = http("POST", "http://" + server.host + ":" + server.port.ToStr() + "/pair?client=" + encode(m.name) + "&id=" + m.id, { "X-Link-Client": encode(m.name) }, 8000)
    why = ""
    if got.status <> 200 then why = failure(got)
    if why = ""
        print "link: "; shownName(server); " shows a code"
    else
        print "link: "; shownName(server); " shows no code - "; why
    end if
    return why
end function

' POST /pair/confirm: the code for the token.
function confirm(server as object, code as string) as string
    got = http("POST", "http://" + server.host + ":" + server.port.ToStr() + "/pair/confirm?client=" + encode(m.name) + "&id=" + m.id + "&code=" + encode(code), { "X-Link-Client": encode(m.name) }, 8000)
    token = jsonOf(got).token
    if got.status = 200 and isHex(token, 16, 64)
        m.pairs[server.id] = { id: server.id, token: LCase(token), host: server.host, port: server.port, name: server.name, nick: server.nick }
        m.sessions.Delete(server.id)
        keep()
        print "link: paired with "; shownName(server)
        return ""
    end if
    why = failure(got)
    print "link: not paired with "; shownName(server); " - "; why
    return why
end function

' A server's books: proved, its libraries asked for, each one's list.
function openServer(server as object) as object
    said = { what: "open", server: server, why: "", books: [] }
    clock = CreateObject("roTimespan")
    said.why = proveAnywhere(server)
    if said.why <> ""
        print "link: "; shownName(server); " - "; said.why
        return said
    end if
    pair = m.pairs[server.id]
    got = call(pair, "GET", "/libraries", [], 20000)
    list = jsonOf(got).libraries
    if got.status <> 200 or Type(list) <> "roArray"
        said.why = failure(got)
        print "link: "; shownName(server); " - its libraries: "; said.why
        return said
    end if
    others = 0
    libraries = 0
    for each l in list
        id = ""
        if Type(l) = "roAssociativeArray" then id = LCase(textOf(l.id))
        if isId(id) and libraries < 64
            libraries++
            got = call(pair, "GET", "/books", [["library", id]], 20000, "tmp:/books.json")
            o = jsonOf(got)
            if got.status <> 200 or Type(o.books) <> "roArray" or LCase(textOf(o.library)) <> id
                said.why = failure(got)
                print "link: "; shownName(server); " - a library's books: "; said.why
            else
                files = []
                print "link: "; shownName(server); " - "; tidy(l.name); " "; o.books.Count(); " files listed, "; Len(got.text); " characters"
                for each b in o.books
                    size& = 0
                    path = ""
                    if Type(b) = "roAssociativeArray"
                        path = textOf(b.path)
                        size& = numberOf(b.size)
                    end if
                    low = LCase(path)
                    kind = ""
                    if low.EndsWith(".m4b") or low.EndsWith(".m4a") then kind = "sound"
                    if low.EndsWith(".epub") then kind = "epub"
                    if low.EndsWith(".mp3") and size& > 0
                        files.Push({ path: path, size: size& })
                    else if kind <> "" and size& > 0
                        said.books.Push(listed(pair, id, tidy(l.name), { kind: kind, path: path, title: bookWords(path), size: size&, total: size& }))
                    else
                        others++
                    end if
                end for
                if files.Count() > 0
                    joined = joinParts(files)
                    for each b in joined
                        b.kind = "sound"
                        said.books.Push(listed(pair, id, tidy(l.name), b))
                    end for
                    print "link: "; files.Count(); " .mp3 files are "; joined.Count(); " books"
                end if
            end if
        end if
    end for
    said.books.SortBy("title", "i")
    said.libraries = libraries
    if said.books.Count() > 0 then said.why = ""
    print "link: "; shownName(server); " - "; libraries; " libraries, "; said.books.Count(); " books (.epub, .m4b, .m4a, .mp3), "; others; " other files, in "; clock.TotalMilliseconds(); " ms"
    return said
end function

' A book with what every one has: its server, its library, its place.
function listed(pair as object, library as string, libraryName as string, book as object) as object
    book.server = { id: pair.id, name: pair.name, nick: pair.nick, host: pair.host, port: pair.port }
    book.library = library
    book.libraryName = libraryName
    book.place = m.places[placeKey(library, book.path)]
    return book
end function

' Where the player streams a part of a book from: /slice, signed in the address. want.fresh:
' the session is not trusted any more (the player was refused).
function slice(book as object, want as object) as object
    said = { what: "slice", book: book, want: want, why: "", url: "", urls: [] }
    pair = m.pairs[book.server.id]
    if pair = invalid
        said.why = "not paired"
        return said
    end if
    if want.fresh = true or m.sessions[pair.id] = invalid then said.why = proveAnywhere(book.server)
    if said.why <> "" then return said
    if want.from <> invalid and book.parts <> invalid
        zero& = 0
        for i = want.from to book.parts.Count() - 1
            size& = book.parts[i].size
            said.urls.Push(sliceAddress(pair, book.library, book.parts[i].path, zero&, size&, want.type))
        end for
        return said
    end if
    offset& = want.offset
    length& = want.length
    said.url = sliceAddress(pair, book.library, book.path, offset&, length&, want.type)
    return said
end function

' One address, good for that part of that file while the session lasts.
function sliceAddress(pair as object, library as string, path as string, from as longinteger, length as longinteger, kind as string) as string
    session = m.sessions[pair.id]
    offset = from.ToStr().Trim()
    size = length.ToStr().Trim()
    return "http://" + pair.host + ":" + pair.port.ToStr() + "/slice?library=" + encode(library) + "&path=" + encode(path) + "&offset=" + offset + "&length=" + size + "&type=" + encode(kind) + "&id=" + m.id + "&session=" + session + "&proof=" + hmacHex(pair.token, sliceText(session, library, path, offset, size))
end function

' POST /playing: what is heard. Nothing waits for it; a server that does not know the
' call is not told again in this run.
sub tellPlaying(book as object, state as string, path as string)
    m.beat.Mark()
    m.now = invalid
    if path = "" then path = book.path
    if state <> "stopped" then m.now = { book: book, state: state, path: path }
    pair = m.pairs[book.server.id]
    if pair = invalid or m.noPlaying[book.server.id] <> invalid then return
    got = call(pair, "POST", "/playing", [["library", book.library], ["path", path], ["state", state]], 4000)
    if got.status = 200
        if m.tookPlaying[pair.id] = invalid then print "link: "; shownName(pair); " is told what is heard"
        m.tookPlaying[pair.id] = true
    else
        print "link: "; shownName(pair); " did not take "; state; " - "; failure(got)
        if got.status = 404 and tidy(jsonOf(got).error).Instr("no such book") < 0 then m.noPlaying[pair.id] = true
    end if
end sub
