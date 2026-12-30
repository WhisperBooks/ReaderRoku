' What an .mp3 says of itself, its ID3 tag of version 2.2 to 2.4 (ReaderTizen's AudioFile.ts): the
' title, the album, the author, where its cover is. With zip.brs (bookBytes) and mp4.brs (peek).

' A length written in seven bits a byte.
function seven(b as object, at as integer) as integer
    return b[at] * 2097152 + b[at + 1] * 16384 + b[at + 2] * 128 + b[at + 3]
end function

' A text frame's words: Latin, UTF-16 with or without its mark, or UTF-8.
function frameText(b as object) as string
    kind = b[0]
    text = ""
    if kind = 3
        some = CreateObject("roByteArray")
        for i = 1 to b.Count() - 1
            if b[i] = 0 then exit for
            some.Push(b[i])
        end for
        return tidy(some.ToAsciiString())
    end if
    if kind <> 1 and kind <> 2
        for i = 1 to b.Count() - 1
            if b[i] = 0 then exit for
            text += Chr(b[i])
        end for
        return tidy(text)
    end if
    low = 1
    high = 0
    from = 1
    if b.Count() > 2
        if b[1] = 255 and b[2] = 254
            low = 0
            high = 1
        end if
        if b[1] + b[2] = 509 then from = 3
    end if
    lead = 0
    for i = from to b.Count() - 2 step 2
        c = b[i + low] + b[i + high] * 256
        if c = 0 then exit for
        if c >= 55296 and c < 56320
            lead = c
        else if c >= 56320 and c < 57344
            if lead > 0 then text += Chr(65536 + (lead - 55296) * 1024 + c - 56320)
            lead = 0
        else
            text += Chr(c)
        end if
    end for
    return tidy(text)
end function

' The bytes of a tag, from the file, or from the tag put right (m.tagBytes) when it was packed.
function tagPeek(at as longinteger, length as integer) as object
    if m.tagBytes = invalid then return peek(at, length)
    out = CreateObject("roByteArray")
    if at + length > m.tagBytes.Count() then return invalid
    from% = at
    for i = 0 to length - 1
        out.Push(m.tagBytes[from% + i])
    end for
    return out
end function

' { title, album, author, cover: { offset, length } or invalid, bytes }: bytes, the cover itself, where
' it lies in no one piece of the file.
function mp3Tags(size as longinteger) as object
    facts = { title: "", album: "", author: "", cover: invalid, bytes: invalid }
    peekBegin(size)
    m.tagBytes = invalid
    if size < 21 then return facts
    zero& = 0
    h = peek(zero&, 10)
    if h = invalid then return facts
    if h[0] <> 73 or h[1] <> 68 or h[2] <> 51 then return facts
    version = h[3]
    ending& = 10 + seven(h, 6)
    if version < 2 or version > 4 or ending& > size or ending& > 16777216 then return facts
    at& = 10
    till& = ending&
    if h[5] >= 128 and version < 4
        ' (each FF of the whole tag is written FF 00: put right first; a large one is passed over)
        if ending& > 1572864 then return facts
        b = bookBytes(10, ending& - 10)
        if b = invalid then return facts
        m.tagBytes = CreateObject("roByteArray")
        was = 0
        for each v in b
            if v <> 0 or was <> 255 then m.tagBytes.Push(v)
            was = v
        end for
        at& = 0
        till& = m.tagBytes.Count()
    end if
    if version > 2 and Int(h[5] / 64) mod 2 = 1
        b = tagPeek(at&, 4)
        if b = invalid then return facts
        if version = 4
            at& = at& + seven(b, 0)
        else
            at& = at& + u32high(b, 0) + 4
        end if
    end if
    head = 10
    if version = 2 then head = 6
    front = false
    band = ""
    while at& + head <= till&
        h = tagPeek(at&, head)
        if h = invalid then exit while
        letters = 4
        if version = 2 then letters = 3
        id = ""
        for i = 0 to letters - 1
            if (h[i] >= 65 and h[i] <= 90) or (h[i] >= 48 and h[i] <= 57) then id += Chr(h[i])
        end for
        if Len(id) < letters then exit while
        if version = 2
            length& = h[3] * 65536 + h[4] * 256 + h[5]
        else if version = 3
            length& = u32high(h, 4)
        else
            length& = seven(h, 4)
            plain& = u32high(h, 4)
            if plain& > 127 and at& + head + length& + 4 <= till&
                ' (some programs write 2.4's lengths as 2.3's: told by what follows)
                after = tagPeek(at& + head + length&, 1)
                if after <> invalid
                    if after[0] <> 0 and (after[0] < 65 or after[0] > 90) then length& = plain&
                end if
            end if
        end if
        if length& <= 0 or at& + head + length& > till& then exit while
        ' (2.4: packed or locked - passed over; its own length first - stepped over)
        flags = 0
        if version = 4 then flags = h[9]
        body& = at& + head + (flags mod 2) * 4
        have& = length& - (flags mod 2) * 4
        at& = at& + head + length&
        if Int(flags / 4) mod 4 = 0 and have& >= 2
            if id = "APIC" or id = "PIC"
                if Int(flags / 2) mod 2 = 0
                    place = pictureIn(id, body&, have&)
                    if place <> invalid
                        if facts.cover = invalid or (place.kind = 3 and not front)
                            facts.cover = place
                            front = place.kind = 3
                        end if
                    end if
                end if
            else if have& <= 2000 and (id = "TIT2" or id = "TT2" or id = "TALB" or id = "TAL" or id = "TPE1" or id = "TP1" or id = "TPE2" or id = "TP2")
                b = tagPeek(body&, have&)
                if b <> invalid
                    text = frameText(b)
                    if id = "TIT2" or id = "TT2" then facts.title = text
                    if id = "TALB" or id = "TAL" then facts.album = text
                    if id = "TPE1" or id = "TP1" then facts.author = text
                    if id = "TPE2" or id = "TP2" then band = text
                end if
            end if
        end if
    end while
    if band <> "" and LCase(band) <> "various artists" then facts.author = band
    if facts.cover <> invalid and m.tagBytes <> invalid
        facts.bytes = CreateObject("roByteArray")
        from% = facts.cover.offset
        last% = facts.cover.length - 1
        for i = 0 to last%
            facts.bytes.Push(m.tagBytes[from% + i])
        end for
    end if
    m.tagBytes = invalid
    return facts
end function

' Where a picture's frame has the picture: { offset, length, kind }: 3 is the front cover.
function pictureIn(id as string, body as longinteger, length as longinteger) as object
    some = 1024
    if length < some then some = length
    b = tagPeek(body, some)
    if b = invalid then return invalid
    p = 1
    if id = "PIC"
        p = 4
    else
        while p < some
            p++
            if b[p - 1] = 0 then exit while
        end while
    end if
    if p + 2 >= some then return invalid
    kind = b[p]
    p++
    ' its description, ended by one zero, or two of a wide text
    wide = b[0] = 1 or b[0] = 2
    while p + 1 < some
        if wide
            p += 2
            if b[p - 2] = 0 and b[p - 1] = 0 then exit while
        else
            p++
            if b[p - 1] = 0 then exit while
        end if
    end while
    if p + 1 >= some then return invalid
    return { offset: body + p, length: length - p, kind: kind }
end function
