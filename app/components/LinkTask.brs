' The calls to the servers, in a thread of their own, and the pairings (kept in the box's
' registry, section "link": the reader's id, and a line a server). Asked through the field
' `ask`, answered through `said`:
'   known                        -> { servers }: those paired
'   pair { server }              -> { server, why }: "" = it shows a code now
'   confirm { server, code }     -> { server, why }: "" = paired
'   open { server }              -> { server, why, books }: its audiobooks
'   slice { book, fresh }        -> { book, why, url }: where the player streams it from
'   playing { book, state }      -> nothing: the server is told what is heard
'   forget { server }            -> { server }: the pairing dropped here

sub init()
    m.top.functionName = "work"
end sub

' Answers until the app ends.
sub work()
    port = CreateObject("roMessagePort")
    m.top.observeField("ask", port)
    m.name = CreateObject("roDeviceInfo").GetModelDisplayName()
    m.pairs = {}
    m.sessions = {}
    m.tookPlaying = {}
    m.noPlaying = {}
    m.kept = CreateObject("roRegistrySection", "link")
    load()
    wrong = linkTest()
    if wrong = "" then wrong = "passed their test"
    print "link: the hashes - "; wrong; "; "; m.pairs.Count(); " server(s) paired"
    m.top.said = { what: "ready" }
    while true
        msg = Wait(0, port)
        if Type(msg) = "roSGNodeEvent" then doAsked(msg.GetData())
    end while
end sub

' What was kept, read and checked; an id made for this reader the first time.
sub load()
    m.id = ""
    if m.kept.Exists("id") then m.id = m.kept.Read("id")
    if not isId(m.id)
        m.id = LCase(CreateObject("roDeviceInfo").GetRandomUUID())
        m.kept.Write("id", m.id)
        m.kept.Flush()
        print "link: a new id made for this reader"
    end if
    if m.kept.Exists("servers")
        list = ParseJson(m.kept.Read("servers"))
        if Type(list) = "roArray"
            for each s in list
                if Type(s) = "roAssociativeArray" and isId(s.id) and isHex(s.token, 16, 64)
                    m.pairs[s.id] = { id: s.id, token: s.token, host: textOf(s.host), port: Int(numberOf(s.port)), name: tidy(s.name), nick: tidy(s.nick) }
                end if
            end for
        end if
    end if
end sub

' The pairings written.
sub keep()
    list = []
    for each id in m.pairs
        list.Push(m.pairs[id])
    end for
    m.kept.Write("servers", FormatJson(list))
    if not m.kept.Flush() then print "link: the pairings could NOT be kept"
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
        m.top.said = { what: "known", servers: list }
    else if what = "pair"
        m.top.said = { what: "pair", server: ask.server, why: askPair(ask.server) }
    else if what = "confirm"
        m.top.said = { what: "confirm", server: ask.server, why: confirm(ask.server, ask.code) }
    else if what = "open"
        m.top.said = openServer(ask.server)
    else if what = "slice"
        m.top.said = slice(ask.book, ask.fresh)
    else if what = "playing"
        tellPlaying(ask.book, ask.state)
    else if what = "forget"
        m.pairs.Delete(ask.server.id)
        m.sessions.Delete(ask.server.id)
        keep()
        print "link: "; shownName(ask.server); " - the pairing forgotten here"
        m.top.said = { what: "forget", server: ask.server }
    end if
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

' 12a: the server proves our pairing at an address before anything else is sent there.
' "" = proved, and it gave a session.
function prove(pair as object, host as string, port as integer) as string
    nonce = newNonce()
    where = host + ":" + port.ToStr()
    m.sessions.Delete(pair.id)
    got = http("GET", "http://" + where + "/info?client=" + m.id + "&nonce=" + nonce, {}, 5000)
    if got.status <> 200 then return failure(got)
    info = infoOf(jsonOf(got))
    if info = invalid then return "no server of ours answers there"
    if info.id <> pair.id then return "another server answers there"
    if info.link < 3 then return "it needs updating (link " + info.link.ToStr() + ")"
    if not info.paired or info.proof = ""
        m.pairs.Delete(pair.id)
        keep()
        return "not paired - it ended our pairing"
    end if
    if info.proof <> hmacHex(pair.token, "link2 server " + info.id + " " + m.id + " " + nonce + " " + where) or info.session = "" then return "it did not prove our pairing"
    m.sessions[pair.id] = info.session
    if pair.host <> host or pair.port <> port or pair.name <> info.name or pair.nick <> info.nick
        pair.host = host
        pair.port = port
        pair.name = info.name
        pair.nick = info.nick
        keep()
    end if
    print "link: "; shownName(pair); " proved our pairing, "; info.version
    return ""
end function

' The pairing proved where the server was found, else where it was last.
function proveAnywhere(server as object) as string
    pair = m.pairs[server.id]
    if pair = invalid then return "not paired"
    why = "no address of it is known"
    if server.host <> invalid and server.host <> "" then why = prove(pair, server.host, server.port)
    if why <> "" and m.pairs[server.id] <> invalid and pair.host <> "" and pair.host <> server.host then why = prove(pair, pair.host, pair.port)
    return why
end function

' A signed call (12b); "session gone" proves again and calls once more.
function call(pair as object, method as string, path as string, query as object, timeoutMs as integer, toFile = "" as string) as object
    raw = path
    sent = path
    mark = "?"
    for each part in query
        raw += mark + part[0] + "=" + part[1]
        sent += mark + part[0] + "=" + encode(part[1])
        mark = "&"
    end for
    for attempt = 1 to 2
        session = m.sessions[pair.id]
        if session = invalid
            why = prove(pair, pair.host, pair.port)
            if why <> "" then return { status: 0, text: "", why: why }
            session = m.sessions[pair.id]
        end if
        nonce = newNonce()
        got = http(method, "http://" + pair.host + ":" + pair.port.ToStr() + sent, {
            "X-Link-Id": m.id
            "X-Link-Session": session
            "X-Link-Nonce": nonce
            "X-Link-Proof": hmacHex(pair.token, "link2 call " + session + " " + nonce + " " + method + " " + raw)
            "X-Link-Client": encode(m.name)
        }, timeoutMs, toFile)
        if got.status <> 401 then return got
        m.sessions.Delete(pair.id)
    end for
    return got
end function

' A server's audiobooks: proved, its libraries asked for, each one's list.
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
                print "link: "; shownName(server); " - "; tidy(l.name); " "; o.books.Count(); " files listed, "; Len(got.text); " characters"
                for each b in o.books
                    size& = 0
                    path = ""
                    if Type(b) = "roAssociativeArray"
                        path = textOf(b.path)
                        size& = numberOf(b.size)
                    end if
                    low = LCase(path)
                    if (low.EndsWith(".m4b") or low.EndsWith(".m4a")) and size& > 0
                        said.books.Push({ server: { id: server.id, name: pair.name, nick: pair.nick, host: pair.host, port: pair.port }, library: id, libraryName: tidy(l.name), path: path, title: bookWords(path), size: size& })
                    else
                        others++
                    end if
                end for
            end if
        end if
    end for
    said.books.SortBy("title", "i")
    said.libraries = libraries
    if said.books.Count() > 0 then said.why = ""
    print "link: "; shownName(server); " - "; libraries; " libraries, "; said.books.Count(); " audiobooks (.m4b, .m4a), "; others; " other files, in "; clock.TotalMilliseconds(); " ms"
    return said
end function

' A book's name from its path: the file's without its ending, a "_" a blank.
function bookWords(path as string) as string
    parts = path.Split("/")
    name = parts[parts.Count() - 1]
    dot = 0
    for i = Len(name) to 2 step -1
        if Mid(name, i, 1) = "."
            dot = i
            exit for
        end if
    end for
    if dot > 0 then name = Left(name, dot - 1)
    return tidy(name.Replace("_", " "))
end function

' Where the player streams a book from: /slice of all of it, signed in the address.
' fresh: the session is not trusted any more (the player was refused).
function slice(book as object, fresh as dynamic) as object
    said = { what: "slice", book: book, why: "", url: "" }
    pair = m.pairs[book.server.id]
    if pair = invalid
        said.why = "not paired"
        return said
    end if
    if fresh = true or m.sessions[pair.id] = invalid then said.why = proveAnywhere(book.server)
    if said.why <> "" then return said
    session = m.sessions[pair.id]
    size = book.size.ToStr().Trim()
    said.url = "http://" + pair.host + ":" + pair.port.ToStr() + "/slice?library=" + encode(book.library) + "&path=" + encode(book.path) + "&offset=0&length=" + size + "&type=" + encode("audio/mp4") + "&id=" + m.id + "&session=" + session + "&proof=" + hmacHex(pair.token, sliceText(session, book.library, book.path, "0", size))
    return said
end function

' POST /playing: what is heard. Nothing waits for it; a server that does not know the
' call is not told again in this run.
sub tellPlaying(book as object, state as string)
    pair = m.pairs[book.server.id]
    if pair = invalid or m.noPlaying[book.server.id] <> invalid then return
    got = call(pair, "POST", "/playing", [["library", book.library], ["path", book.path], ["state", state]], 4000)
    if got.status = 200
        if m.tookPlaying[pair.id] = invalid then print "link: "; shownName(pair); " is told what is heard"
        m.tookPlaying[pair.id] = true
    else
        print "link: "; shownName(pair); " did not take "; state; " - "; failure(got)
        if got.status = 404 and tidy(jsonOf(got).error).Instr("no such book") < 0 then m.noPlaying[pair.id] = true
    end if
end sub
