' What an .m4b says of itself: its title, its author, where its cover is (ReaderTizen's
' AudioFile.ts). Its boxes are gone through by their heads: the index of a long one is 6 MB, and its
' tags are at the end of it. With zip.brs (bookBytes).

' A file looked at here and there: 4 KB are read at a time, for its small boxes lie together
' (16 bytes a call was 5.7 s for one book, zip 09).
sub peekBegin(size as longinteger)
    m.zipRead = 0
    m.zipWhy = ""
    m.zipSize = size
    m.peekHas = invalid
    m.peekAt = 0
end sub

' A few bytes of it, as an array of their own; invalid: not had.
function peek(at as longinteger, length as integer) as object
    if at < 0 or at + length > m.zipSize then return invalid
    had = false
    if m.peekHas <> invalid then had = at >= m.peekAt and at + length <= m.peekAt + m.peekHas.Count()
    if not had
        some& = 4096
        if length > some& then some& = length
        if some& > m.zipSize - at then some& = m.zipSize - at
        m.peekHas = bookBytes(at, some&)
        m.peekAt = at
        if m.peekHas = invalid then return invalid
    end if
    out = CreateObject("roByteArray")
    ' (counted in plain integers: the simulator's FOR goes wrong with long ones)
    from% = at - m.peekAt
    for i = 0 to length - 1
        out.Push(m.peekHas[from% + i])
    end for
    return out
end function

' Four bytes, the highest first.
function u32high(b as object, at as integer) as longinteger
    n& = b[at]
    n& = n& * 16777216
    n& = n& + b[at + 1] * 65536 + b[at + 2] * 256 + b[at + 3]
    return n&
end function

' The boxes from one place to another: an array of { t type, at its head, body, to its end };
' until: stops at that type. The byte 169 of a type is "@".
function boxesOf(from as longinteger, till as longinteger, until as string) as object
    boxes = []
    at& = from
    while at& + 8 <= till and boxes.Count() < 200
        want = 16
        if till - at& < 16 then want = till - at&
        b = peek(at&, want)
        if b = invalid then return boxes
        length& = u32high(b, 0)
        body& = at& + 8
        if length& = 1 and b.Count() >= 16
            length& = u32high(b, 8) * 4294967296 + u32high(b, 12)
            body& = at& + 16
        end if
        if length& = 0 then length& = till - at&
        if length& < 8 or length& > till - at& then return boxes
        kind = ""
        for i = 4 to 7
            v = b[i]
            if v = 169 then v = 64
            if v < 32 or v > 126 then v = 63
            kind += Chr(v)
        end for
        boxes.Push({ t: kind, at: at&, body: body&, to: at& + length& })
        if kind = until then return boxes
        at& = at& + length&
    end while
    return boxes
end function

' The box of a type among some, invalid when there is none.
function boxOf(boxes as object, kind as string) as object
    for each one in boxes
        if one.t = kind then return one
    end for
    return invalid
end function

' { title, author, cover: { offset, length } or invalid }.
function soundTags(size as longinteger) as object
    facts = { title: "", author: "", cover: invalid }
    peekBegin(size)
    zero& = 0
    moov = boxOf(boxesOf(zero&, size, "moov"), "moov")
    if moov = invalid then return facts
    udta = boxOf(boxesOf(moov.body, moov.to, "udta"), "udta")
    if udta = invalid then return facts
    meta = boxOf(boxesOf(udta.body, udta.to, "meta"), "meta")
    if meta = invalid then return facts
    ' (four bytes of its own before its boxes)
    ilst = boxOf(boxesOf(meta.body + 4, meta.to, "ilst"), "ilst")
    if ilst = invalid then return facts
    for each tag in boxesOf(ilst.body, ilst.to, "")
        if tag.t = "@nam" or tag.t = "@alb" or tag.t = "@ART" or tag.t = "aART" or tag.t = "covr"
            data = boxOf(boxesOf(tag.body, tag.to, "data"), "data")
            if data <> invalid and data.to - data.body > 8
                from& = data.body + 8
                length& = data.to - from&
                if tag.t = "covr"
                    facts.cover = { offset: from&, length: length& }
                else if length& <= 1000
                    b = peek(from&, length&)
                    if b <> invalid
                        text = tidy(b.ToAsciiString())
                        ' (the album is the book's name where the title is a chapter's)
                        if tag.t = "@alb" or (tag.t = "@nam" and facts.title = "") then facts.title = text
                        if tag.t = "aART" or (tag.t = "@ART" and facts.author = "") then facts.author = text
                    end if
                end if
            end if
        end if
    end for
    return facts
end function
