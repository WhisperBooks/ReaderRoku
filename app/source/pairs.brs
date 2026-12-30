' The pairings and the signed calls (Link-protocol 12), for whichever task thread has this
' file: LinkTask, and BookTask, which reads a book's bytes. Each has its own session.
' Kept in the box's registry, section "link": the reader's id, and the servers.

' What the calls need, made ready. ONE THREAD WRITES THE PAIRINGS, LinkTask (writes): another has
' them as they were when it read them, and would write a pairing made since away.
sub pairsBegin(writes = false as boolean)
    m.writes = writes
    m.name = CreateObject("roDeviceInfo").GetModelDisplayName()
    m.pairs = {}
    m.sessions = {}
    m.kept = CreateObject("roRegistrySection", "link")
    load()
end sub

' The pairings read anew, for a thread that lives on while LinkTask makes and drops some; the
' sessions stay with those that are as they were.
sub pairsAgain()
    before = m.pairs
    m.pairs = {}
    m.kept = CreateObject("roRegistrySection", "link")
    load()
    for each id in before
        same = false
        if m.pairs[id] <> invalid then same = m.pairs[id].token = before[id].token
        if not same then m.sessions.Delete(id)
    end for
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

' The pairings written (LinkTask's alone).
sub keep()
    if not m.writes then return
    list = []
    for each id in m.pairs
        list.Push(m.pairs[id])
    end for
    m.kept.Write("servers", FormatJson(list))
    if not m.kept.Flush() then print "link: the pairings could NOT be kept"
end sub

' 12a: the server proves our pairing at an address before anything else is sent there.
' "" = proved, and it gave a session.
function prove(pair as object, host as string, port as integer, timeoutMs = 5000 as integer) as string
    nonce = newNonce()
    where = host + ":" + port.ToStr()
    m.sessions.Delete(pair.id)
    got = http("GET", "http://" + where + "/info?client=" + m.id + "&nonce=" + nonce, {}, timeoutMs)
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
    ' (a PicoPanel is silent for some seconds now and then, and comes back by itself - seen by
    ' ReaderTizen, and here 2026-12-30 17:31: asked three times before it is given up)
    for tries = 1 to 3
        ' (2.5 s, 4 s, 5.5 s: one that is there answers in a tenth of a second)
        patience = 1000 + 1500 * tries
        if server.host <> invalid and server.host <> "" then why = prove(pair, server.host, server.port, patience)
        if why <> "" and m.pairs[server.id] <> invalid and pair.host <> "" and pair.host <> server.host then why = prove(pair, pair.host, pair.port, patience)
        if not why.StartsWith("no answer") then return why
        print "link: "; shownName(pair); " - "; why; ", asked "; tries; " time(s)"
        if tries < 3
            m.top.said = { what: "waiting", server: server }
            Sleep(1000)
        end if
    end for
    return why
end function

' A signed call (12b); "session gone" proves again and calls once more.
' toFile, bytes: as http's.
function call(pair as object, method as string, path as string, query as object, timeoutMs as integer, toFile = "" as string, bytes = false as boolean) as object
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
        }, timeoutMs, toFile, bytes)
        if got.status <> 401 then return got
        m.sessions.Delete(pair.id)
    end for
    return got
end function
