' An .epub is a ZIP: its directory read from its end, a file of it when it is wanted, by the
' link's /book (ReaderTizen's Zip.ts and Epub.ts; no ZIP64). For a task thread, with
' link.brs, pairs.brs and inflate.brs.
'
' UNPACKING IS ROKU'S OWN: a roUrlTransfer unpacks an answer that says it is gzip, and a file
' of a ZIP is the same "deflate" that gzip wraps. So this thread is a server for a moment,
' on 127.0.0.1: it gives the packed bytes with gzip's ten bytes before and eight behind
' (the check sum and the size, both in the ZIP's directory), and its own call gets them
' unpacked. Where that fails, inflate.brs does it, slowly.

' Two bytes, the lowest first.
function u16(b as object, at as integer) as integer
    return b[at] + b[at + 1] * 256
end function

' Four bytes, the lowest first.
function u32(b as object, at as integer) as longinteger
    n& = b[at + 3]
    n& = n& * 16777216
    n& = n& + b[at] + b[at + 1] * 256 + b[at + 2] * 65536
    return n&
end function

' Bytes of the book m.book: up to 512 KB a call. invalid: not had, m.zipWhy says why.
function bookBytes(offset as longinteger, length as longinteger) as object
    ' (true until all of it is here: a book not read to its end is not a book without a cover)
    m.unread = true
    pair = m.pairs[m.book.server.id]
    if pair = invalid
        m.zipWhy = "not paired"
        return invalid
    end if
    ' (a name of its own for each task: a cover may still be on its way as a book is opened)
    file = "tmp:/" + m.top.subtype() + "-part.bin"
    whole = "tmp:/" + m.top.subtype() + "-whole.bin"
    DeleteFile(whole)
    done& = 0
    while done& < length
        some& = length - done&
        if some& > 524288 then some& = 524288
        from& = offset + done&
        got = call(pair, "GET", "/book", [["library", m.book.library], ["path", m.book.path], ["offset", from&.ToStr().Trim()], ["length", some&.ToStr().Trim()]], 20000, file, true)
        if got.status <> 200
            m.zipWhy = failure(got)
            return invalid
        end if
        b = CreateObject("roByteArray")
        if not b.ReadFile(file) or b.Count() <> some&
            m.zipWhy = "the server gave " + b.Count().ToStr() + " bytes for " + some&.ToStr().Trim()
            return invalid
        end if
        m.zipRead += b.Count()
        if length <= 524288
            DeleteFile(file)
            m.unread = false
            return b
        end if
        kept = false
        if done& = 0
            kept = b.WriteFile(whole)
        else
            kept = b.AppendFile(whole)
        end if
        if not kept
            m.zipWhy = "no room for it on the Roku"
            return invalid
        end if
        done& += some&
    end while
    DeleteFile(file)
    b = CreateObject("roByteArray")
    b.ReadFile(whole)
    DeleteFile(whole)
    if b.Count() <> length
        m.zipWhy = b.Count().ToStr() + " bytes kept of " + length.ToStr().Trim()
        return invalid
    end if
    m.unread = false
    return b
end function

' The book's directory: its files by name, { m (0 stored, 8 packed), f, c (size in the ZIP),
' s (its own size), o (its header), crc (4 bytes, hex) }. invalid: not read.
function zipOpen(size as longinteger) as object
    m.zipRead = 0
    m.zipWhy = ""
    m.zipSize = size
    tailSize& = size
    if tailSize& > 65557 then tailSize& = 65557
    tail = bookBytes(size - tailSize&, tailSize&)
    if tail = invalid then return invalid
    at = tail.Count() - 22
    while at >= 0
        if tail[at] = 80 and tail[at + 1] = 75 and tail[at + 2] = 5 and tail[at + 3] = 6 then exit while
        at--
    end while
    if at < 0
        m.zipWhy = "not a ZIP, or a cut one"
        return invalid
    end if
    count = u16(tail, at + 10)
    dirSize& = u32(tail, at + 12)
    dirAt& = u32(tail, at + 16)
    if dirAt& >= 4294967295 or count = 65535
        m.zipWhy = "a ZIP64 book is not read here"
        return invalid
    end if
    if dirSize& > size or dirAt& > size - dirSize& or dirSize& > 16777216
        m.zipWhy = "its directory does not lie within it"
        return invalid
    end if
    if dirAt& >= size - tailSize&
        b = tail
        i = Int(dirAt& - (size - tailSize&))
    else
        b = bookBytes(dirAt&, dirSize&)
        if b = invalid then return invalid
        i = 0
    end if
    entries = CreateObject("roAssociativeArray")
    entries.SetModeCaseSensitive()
    limit = i + Int(dirSize&)
    nameBytes = CreateObject("roByteArray")
    for n = 1 to count
        if i + 46 > limit then exit for
        if b[i] <> 80 or b[i + 1] <> 75 or b[i + 2] <> 1 or b[i + 3] <> 2 then exit for
        nameLength = u16(b, i + 28)
        nameBytes.Clear()
        for k = i + 46 to i + 45 + nameLength
            nameBytes.Push(b[k])
        end for
        crc = CreateObject("roByteArray")
        for k = 16 to 19
            crc.Push(b[i + k])
        end for
        entry = { m: u16(b, i + 10), f: u16(b, i + 8), c: u32(b, i + 20), s: u32(b, i + 24), o: u32(b, i + 42), crc: crc.ToHexString() }
        if entry.o < size and entry.c <= size then entries[nameBytes.ToAsciiString()] = entry
        i += 46 + nameLength + u16(b, i + 30) + u16(b, i + 32)
    end for
    return entries
end function

' Where a file's own bytes begin in the book, from its header's first 30; 0: it cannot be.
function dataStart(entry as object, b as object) as longinteger
    if b = invalid then return 0
    if b.Count() < 30 then return 0
    if b[0] <> 80 or b[1] <> 75 or b[2] <> 3 or b[3] <> 4 then return 0
    start& = entry.o + 30 + u16(b, 26) + u16(b, 28)
    if start& > m.zipSize or entry.c > m.zipSize - start& then return 0
    return start&
end function

' A stored file's place in the book, for the player: { offset, length }; invalid: none.
function storedPlace(entries as object, name as string) as object
    entry = entries[name]
    if entry = invalid
        m.zipWhy = name + " is not in the book"
        return invalid
    end if
    if entry.m <> 0 or (entry.f and 1) = 1
        m.zipWhy = "the sound is packed or encrypted"
        return invalid
    end if
    start& = dataStart(entry, bookBytes(entry.o, 30))
    if start& = 0
        if m.zipWhy = "" then m.zipWhy = name + " has no header"
        return invalid
    end if
    return { offset: start&, length: entry.c }
end function

' A file of the book as text; invalid: not had. `most`: refused when it is larger.
function zipText(entries as object, name as string, most as integer) as dynamic
    out = "tmp:/" + m.top.subtype() + "-out.txt"
    if not zipFile(entries, name, most, out) then return invalid
    text = ReadAsciiFile(out)
    DeleteFile(out)
    ' (a mark some files begin with)
    if Len(text) > 0 and Asc(Left(text, 1)) = 65279 then text = Mid(text, 2)
    return text
end function

' A file of the book, unpacked, into the file `out`. False: not had, m.zipWhy says why.
function zipFile(entries as object, name as string, most as integer, out as string) as boolean
    m.zipWhy = ""
    entry = entries[name]
    if entry = invalid
        m.zipWhy = name + " is not in the book"
        return false
    end if
    if (entry.f and 1) = 1 or (entry.m <> 0 and entry.m <> 8)
        m.zipWhy = name + " is encrypted, or packed in a way not read here"
        return false
    end if
    if entry.c > most or entry.s > most
        m.zipWhy = name + " is too large to be what it is named"
        return false
    end if
    clock = CreateObject("roTimespan")
    want& = 30 + Len(name) * 2 + 128 + entry.c
    if want& > m.zipSize - entry.o then want& = m.zipSize - entry.o
    b = bookBytes(entry.o, want&)
    start& = dataStart(entry, b)
    if start& = 0
        if m.zipWhy = "" then m.zipWhy = name + " has no header"
        return false
    end if
    from = Int(start& - entry.o)
    length = Int(entry.c)
    if from + length > b.Count()
        b = bookBytes(start&, entry.c)
        if b = invalid then return false
        from = 0
    end if
    readTook = clock.TotalMilliseconds()
    clock.Mark()
    DeleteFile(out)
    how = "stored"
    if entry.m = 0
        b.WriteFile(out, from, length)
    else
        how = "by Roku"
        ' (its answer into a file, else as a text: one of them may leave it packed)
        if m.rokuWay = invalid then m.rokuWay = 1
        while m.rokuWay < 3
            if unpackByRoku(b, from, length, entry, out) then exit while
            m.rokuWay++
        end while
        if m.rokuWay > 2
            how = "by BrightScript"
            made = inflate(b, from, length, Int(entry.s))
            if made = invalid
                m.zipWhy = name + " could not be unpacked"
                return false
            end if
            made.WriteFile(out)
        end if
    end if
    unpackTook = clock.TotalMilliseconds()
    if m.quiet <> true then print "book: "; name; " - "; length; " bytes read in "; readTook; " ms, unpacked "; how; " to "; Int(entry.s); " in "; unpackTook; " ms"
    return true
end function

' The packed bytes given to ourselves as a gzip answer, and got back unpacked. False: it did
' not work this way (m.rokuWay: 1 into a file, 2 as a text).
function unpackByRoku(b as object, from as integer, length as integer, entry as object, out as string) as boolean
    port = CreateObject("roMessagePort")
    ear = CreateObject("roStreamSocket")
    if ear = invalid then return false
    ear.SetMessagePort(port)
    ear.SetReuseAddr(true)
    if m.unpackTurn = invalid then m.unpackTurn = 0
    ' (the covers' ports are not the open book's)
    first = 47900
    if m.top.subtype() = "CoverTask" then first = 48000
    ready = false
    for tries = 1 to 5
        m.unpackTurn = (m.unpackTurn + 1) mod 90
        where = "127.0.0.1:" + (first + m.unpackTurn).ToStr()
        addr = CreateObject("roSocketAddress")
        addr.SetAddress(where)
        if ear.SetAddress(addr)
            ear.NotifyReadable(true)
            if ear.Listen(2)
                ready = true
                exit for
            end if
        end if
    end for
    if not ready
        print "book: no server of our own - status "; ear.Status()
        return false
    end if
    ' gzip's own beginning and end
    head = CreateObject("roByteArray")
    head.FromHexString("1f8b0800000000000003")
    tail = CreateObject("roByteArray")
    tail.FromHexString(entry.crc)
    left_ = Int(entry.s)
    for k = 1 to 4
        tail.Push(left_ mod 256)
        left_ = Int(left_ / 256)
    end for
    words = "HTTP/1.1 200 OK" + Chr(13) + Chr(10) + "Content-Type: text/plain" + Chr(13) + Chr(10) + "Content-Encoding: gzip" + Chr(13) + Chr(10) + "Content-Length: " + (length + 18).ToStr() + Chr(13) + Chr(10) + "Connection: close" + Chr(13) + Chr(10) + Chr(13) + Chr(10)
    first = CreateObject("roByteArray")
    first.FromAsciiString(words)
    for each v in head
        first.Push(v)
    end for
    parts = [{ b: first, at: 0, to: first.Count() }, { b: b, at: from, to: from + length }, { b: tail, at: 0, to: 8 }]
    part = 0

    t = CreateObject("roUrlTransfer")
    t.SetMessagePort(port)
    t.SetUrl("http://" + where + "/")
    t.EnableEncodings(true)
    if m.rokuWay = 1
        if not t.AsyncGetToFile(out) then return false
    else
        if not t.AsyncGetToString() then return false
    end if
    caller = invalid
    asked = ""
    begun = false
    code = 0
    why = "nothing came of it in 20 s"
    clock = CreateObject("roTimespan")
    buffer = CreateObject("roByteArray")
    buffer[2047] = 0
    while clock.TotalMilliseconds() < 20000
        msg = Wait(5, port)
        if Type(msg) = "roUrlEvent"
            code = msg.GetResponseCode()
            why = "code " + code.ToStr() + " " + safeWhy(msg.GetFailureReason())
            if code = 200 and m.rokuWay = 2 then WriteAsciiFile(out, msg.GetString())
            exit while
        end if
        if caller = invalid
            if ear.IsReadable() then caller = ear.Accept()
            if caller <> invalid
                caller.SetMessagePort(port)
                caller.NotifyReadable(true)
            end if
        else if not begun
            got = caller.Receive(buffer, 0, 2048)
            if got > 0
                for k = 0 to got - 1
                    asked += Chr(buffer[k])
                end for
                begun = Instr(1, asked, Chr(13) + Chr(10) + Chr(13) + Chr(10)) > 0
            end if
        end if
        ' as much as the socket takes at a time
        while begun and part < 3
            p = parts[part]
            some = p.to - p.at
            if some > 65536 then some = 65536
            sent = 0
            if some > 0 then sent = caller.Send(p.b, p.at, some)
            if sent > 0 then p.at += sent
            if p.at >= p.to
                part++
            else if sent <= 0
                exit while
            end if
        end while
    end while
    if caller <> invalid then caller.Close()
    ear.Close()
    if code = 200
        stat = CreateObject("roFileSystem").Stat(out)
        if stat.size <> invalid and stat.size = entry.s then return true
        why = "it gave another size: "
        if stat.size <> invalid then why += stat.size.ToStr() + " for " + entry.s.ToStr().Trim() + ", " + (length + 18).ToStr() + " packed"
    end if
    print "book: unpacking by Roku's own, way "; m.rokuWay; ", did not work - "; why
    return false
end function
