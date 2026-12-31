' What the page wants of an .epub (ReaderTizen's Epub.ts): its package, a chapter's text as
' words, a media overlay's clips. A text is cut at each "<" by Roku's own Split, and the
' pieces looked at one by one: no character is walked in BrightScript.

' The folder part of a path, with its "/".
function folderOf(path as string) as string
    parts = path.Split("/")
    parts.Pop()
    if parts.Count() = 0 then return ""
    return parts.Join("/") + "/"
end function

' An href against a folder: %XX decoded, "." and ".." taken out, the fragment dropped.
function resolvePath(href as string, folder as string) as string
    text = href.Split("#")[0]
    if Instr(1, text, "%") > 0 then text = text.DecodeUriComponent()
    parts = []
    for each part in (folder + text).Split("/")
        if part = ".."
            parts.Pop()
        else if part <> "" and part <> "."
            parts.Push(part)
        end if
    end for
    return parts.Join("/")
end function

' An attribute's value in a tag, "" when it has none.
function attr(tag as string, name as string) as string
    at = Instr(1, tag, " " + name + "=")
    if at = 0 then return ""
    at += Len(name) + 2
    quote = Mid(tag, at, 1)
    if quote <> Chr(34) and quote <> "'" then return ""
    till = Instr(at + 1, tag, quote)
    if till = 0 then return ""
    value = Mid(tag, at + 1, till - at - 1)
    if Instr(1, value, "&") > 0 then value = entities(value)
    return value
end function

' A tag's name: lower case, no "/", no prefix.
function tagName(tag as string) as string
    name = tag
    at = Instr(1, name, " ")
    if at > 0 then name = Left(name, at - 1)
    if Left(name, 1) = "/" then name = Mid(name, 2)
    if Right(name, 1) = "/" then name = Left(name, Len(name) - 1)
    at = Instr(1, name, ":")
    if at > 0 then name = Mid(name, at + 1)
    return LCase(name)
end function

' A markup text cut into { pieces }: each "tag>text after it". Comments go first.
function piecesOf(text as string) as object
    if Instr(1, text, "<!--") > 0
        kept = ""
        first = true
        for each part in text.Split("<!--")
            if first
                kept = part
                first = false
            else
                at = Instr(1, part, "-->")
                if at > 0 then kept += Mid(part, at + 3)
            end if
        end for
        text = kept
    end if
    ' (white space is a blank everywhere, in tags too)
    text = text.Replace(Chr(13), " ").Replace(Chr(10), " ").Replace(Chr(9), " ")
    return text.Split("<")
end function

' The entities of a text made characters.
function entities(text as string) as string
    if m.named = invalid
        m.named = { amp: 38, lt: 60, gt: 62, quot: 34, apos: 39, nbsp: 160, mdash: 8212, ndash: 8211, hellip: 8230, lsquo: 8216, rsquo: 8217, ldquo: 8220, rdquo: 8221, eacute: 233, egrave: 232, agrave: 224, ccedil: 231, ouml: 246, uuml: 252, auml: 228, copy: 169, shy: 173, deg: 176, frac12: 189, pound: 163, euro: 8364, middot: 183, bull: 8226 }
    end if
    parts = text.Split("&")
    out = parts[0]
    for i = 1 to parts.Count() - 1
        part = parts[i]
        at = Instr(1, part, ";")
        code = 0
        if at > 1 and at < 12
            name = Left(part, at - 1)
            if Left(name, 2) = "#x" or Left(name, 2) = "#X"
                code = Val(Mid(name, 3), 16)
            else if Left(name, 1) = "#"
                code = Val(Mid(name, 2), 10)
            else if m.named[name] <> invalid
                code = m.named[name]
            end if
        end if
        if code > 31 and code < 1114112
            out += Chr(code) + Mid(part, at + 1)
        else
            out += "&" + part
        end if
    end for
    return out
end function

' The package: { title, author, cover (its picture's path, "" none), chapters: [{ path, overlay }] };
' invalid: m.zipWhy says why.
function readPackage(entries as object) as object
    if entries["META-INF/rights.xml"] <> invalid
        m.zipWhy = "copy-protected: it cannot be read here"
        return invalid
    end if
    if entries["META-INF/encryption.xml"] <> invalid
        text = zipText(entries, "META-INF/encryption.xml", 4194304)
        if text = invalid then return invalid
        for each piece in piecesOf(text)
            if tagName(piece.Split(">")[0]) = "encryptionmethod"
                way = attr(piece.Split(">")[0], "Algorithm")
                ' (fonts may be: any other is copy protection)
                if way <> "" and way <> "http://www.idpf.org/2008/embedding" and way <> "http://ns.adobe.com/pdf/enc#RC"
                    m.zipWhy = "copy-protected: it cannot be read here"
                    return invalid
                end if
            end if
        end for
    end if
    text = zipText(entries, "META-INF/container.xml", 1048576)
    if text = invalid then return invalid
    opf = ""
    for each piece in piecesOf(text)
        tag = piece.Split(">")[0]
        if opf = "" and tagName(tag) = "rootfile" then opf = attr(tag, "full-path")
    end for
    if opf = ""
        m.zipWhy = "its container names no package"
        return invalid
    end if
    text = zipText(entries, opf, 16777216)
    if text = invalid then return invalid
    folder = folderOf(opf)
    items = CreateObject("roAssociativeArray")
    items.SetModeCaseSensitive()
    spine = []
    title = ""
    author = ""
    ' the cover: the item marked so (EPUB 3), the one the meta "cover" names (EPUB 2), or a picture
    ' that is called so
    marked = ""
    coverId = ""
    called = ""
    for each piece in piecesOf(text)
        at = Instr(1, piece, ">")
        if at > 1
            tag = Left(piece, at - 1)
            name = tagName(tag)
            if Left(tag, 1) = "/"
                ' (an end)
            else if name = "item"
                id = attr(tag, "id")
                href = attr(tag, "href")
                if id <> "" and href <> ""
                    item = { path: resolvePath(href, folder), kind: attr(tag, "media-type"), overlay: attr(tag, "media-overlay") }
                    items[id] = item
                    if item.kind.StartsWith("image/")
                        if Instr(1, " " + attr(tag, "properties") + " ", " cover-image ") > 0 then marked = item.path
                        if called = "" and (Instr(1, LCase(id), "cover") > 0 or Instr(1, LCase(item.path), "cover") > 0) then called = item.path
                    end if
                end if
            else if name = "meta"
                if attr(tag, "name") = "cover" then coverId = attr(tag, "content")
            else if name = "creator" and author = ""
                author = tidy(entities(Mid(piece, at + 1)))
            else if name = "itemref"
                id = attr(tag, "idref")
                if id <> "" then spine.Push(id)
            else if name = "title" and title = ""
                title = tidy(entities(Mid(piece, at + 1)))
            end if
        end if
    end for
    chapters = []
    for each id in spine
        item = items[id]
        if item <> invalid and Instr(1, item.kind, "html") > 0
            overlay = ""
            if item.overlay <> "" and items[item.overlay] <> invalid then overlay = items[item.overlay].path
            chapters.Push({ path: item.path, overlay: overlay })
        end if
    end for
    cover = marked
    if cover = "" and coverId <> "" and items[coverId] <> invalid
        if items[coverId].kind.StartsWith("image/") then cover = items[coverId].path
    end if
    if cover = "" then cover = called
    if cover <> "" and entries[cover] = invalid then cover = ""
    if chapters.Count() = 0
        m.zipWhy = "it has no chapter that can be read"
        return invalid
    end if
    return { title: title, author: author, cover: cover, chapters: chapters }
end function

' A media overlay's clips: { ids (a text's id -> its clip), begins (ms), ends (as written: few
' are ever looked at), trackOf, tracks }. PIECE BY PIECE, NOT BY MatchAll: on the box that took
' 9.1 s for 2576 clips in 519 KB (zip 03) - it seems to go through the whole text for each one.
function readClips(text as string, folder as string) as object
    ids = CreateObject("roAssociativeArray")
    ids.SetModeCaseSensitive()
    begins = []
    ends = []
    trackOf = []
    tracks = []
    paths = CreateObject("roAssociativeArray")
    paths.SetModeCaseSensitive()
    id = ""
    lastSrc = ""
    track = 0
    for each piece in piecesOf(text)
        five = Left(piece, 5)
        if five <> "text " and five <> "audio" and Instr(1, piece, ":") > 0
            ' (a prefix: "smil:text")
            at = Instr(1, piece, ":")
            if at < 9
                piece = Mid(piece, at + 1)
                five = Left(piece, 5)
            end if
        end if
        if five = "text "
            parts = attr(piece, "src").Split("#")
            id = ""
            if parts.Count() > 1 then id = parts[1]
        else if five = "audio" and id <> ""
            src = attr(piece, "src")
            if src <> ""
                if src <> lastSrc
                    lastSrc = src
                    track = paths[src]
                    if track = invalid
                        track = tracks.Count()
                        paths[src] = track
                        tracks.Push(resolvePath(src, folder))
                    end if
                end if
                ids[id] = begins.Count()
                begins.Push(smilMs(attr(piece, "clipBegin")))
                ends.Push(attr(piece, "clipEnd"))
                trackOf.Push(track)
            end if
            id = ""
        end if
    end for
    return { ids: ids, begins: begins, ends: ends, trackOf: trackOf, tracks: tracks }
end function

' Whether a word goes on right after a tag: letters, with no blank and no new paragraph before them.
function wordFollows(pieces as object, from as integer) as boolean
    for i = from to from + 5
        if i >= pieces.Count() then return false
        at = Instr(1, pieces[i], ">")
        if at < 2 then return false
        if i > from
            name = tagName(Left(pieces[i], at - 1))
            if m.blockNames[name] <> invalid or m.emptyNames[name] <> invalid then return false
        end if
        letter = Mid(pieces[i], at + 1, 1)
        if letter <> "" then return LCase(letter) <> UCase(letter)
    end for
    return false
end function

' A chapter's text: { words, blocks }. A word: { w the text, c its clip (-1 none), s 0 plain,
' 1 italic, 2 bold; g joined to the one before; n a new line before it; b its block }. A block:
' "p", "h" (a heading), "n" (a note), "i" (a picture: ONE WORD WITH NO TEXT, { img its path in the
' book, alt the words for it }, on a line of its own as in EpubReader). `folder`: the chapter's.
function readWords(text as string, clips as object, folder as string) as object
    if m.blockNames = invalid
        m.blockNames = { p: 1, h1: 2, h2: 2, h3: 2, h4: 2, h5: 2, h6: 2, li: 1, blockquote: 1, div: 1, pre: 1, dd: 1, dt: 1, figcaption: 1, td: 1, th: 1, section: 1, aside: 3, header: 1, footer: 1, article: 1, tr: 1, caption: 1, table: 1, body: 1 }
        m.skipNames = { head: 1, script: 1, style: 1, title: 1 }
        m.emptyNames = { br: 1, hr: 1, img: 1, meta: 1, link: 1, input: 1, col: 1, wbr: 1 }
        m.italicNames = { i: 1, em: 1, cite: 1, dfn: 1 }
        m.boldNames = { b: 1, strong: 1 }
    end if
    ids = clips.ids
    blockNames = m.blockNames
    skipNames = m.skipNames
    emptyNames = m.emptyNames
    spanId = "span id=" + Chr(34)
    words = []
    blocks = []
    stack = []
    here = { name: "", c: -1, i: false, b: false, k: "p" }
    skipping = 0
    fresh = true
    newLine = false
    ' whether a word that comes now goes on with the last one
    joined = false
    soft = Chr(173)
    first = true
    pieces = piecesOf(text)
    turn = -1
    for each piece in pieces
        turn++
        at = Instr(1, piece, ">")
        if first
            first = false
            at = 0
        end if
        if at > 1
            ' (the two tags a word-by-word book has around each word, the short way)
            if Left(piece, 9) = spanId and Instr(10, piece, Chr(34)) = at - 1
                c = ids[Mid(piece, 10, at - 11)]
                if c = invalid then c = here.c
                stack.Push({ name: "span", before: here })
                here = { c: c, i: here.i, b: here.b, k: here.k }
            else if at = 6 and Left(piece, 5) = "/span" and stack.Count() > 0 and stack.Peek().name = "span"
                here = stack.Pop().before
            else
                tag = Left(piece, at - 1)
                name = tagName(tag)
                mark = Left(tag, 1)
                block = blockNames[name]
                if mark = "!" or mark = "?"
                    ' (nothing of the text)
                else if mark = "/"
                    if skipNames[name] <> invalid and skipping > 0 then skipping--
                    if block <> invalid then fresh = true
                    ' the element closed, and any left open inside it
                    for k = stack.Count() - 1 to 0 step -1
                        if stack[k].name = name
                            here = stack[k].before
                            while stack.Count() > k
                                stack.Pop()
                            end while
                            exit for
                        end if
                    end for
                else
                    if name = "br"
                        newLine = true
                        joined = false
                    end if
                    if skipping = 0 and (name = "img" or name = "image")
                        c = here.c
                        id = attr(tag, "id")
                        if id <> "" and ids[id] <> invalid then c = ids[id]
                        alt = tidy(attr(tag, "alt"))
                        src = attr(tag, "src")
                        if name = "image"
                            src = attr(tag, "xlink:href")
                            if src = "" then src = attr(tag, "href")
                        end if
                        if Len(alt) = 1 and LCase(alt) <> UCase(alt) and wordFollows(pieces, turn)
                            ' (a chapter's first letter, drawn: the letter, joined to the rest of its word)
                            if fresh
                                blocks.Push(here.k)
                                fresh = false
                                newLine = false
                                joined = false
                            end if
                            words.Push({ w: alt, c: c, s: 0, g: joined, n: newLine, b: blocks.Count() - 1 })
                            newLine = false
                            joined = true
                        else if src <> "" and Left(src, 5) <> "data:" and Instr(1, src, "://") = 0
                            blocks.Push("i")
                            words.Push({ w: "", c: c, s: 0, g: false, n: false, b: blocks.Count() - 1, img: resolvePath(src, folder), alt: alt })
                            fresh = true
                            newLine = false
                            joined = false
                        end if
                    end if
                    if block <> invalid then fresh = true
                    if Right(tag, 1) <> "/" and emptyNames[name] = invalid
                        c = here.c
                        id = attr(tag, "id")
                        if id <> "" and ids[id] <> invalid then c = ids[id]
                        kind = here.k
                        if block = 2 then kind = "h"
                        if block = 3 then kind = "n"
                        stack.Push({ name: name, before: here })
                        here = { c: c, i: here.i or m.italicNames[name] <> invalid, b: here.b or m.boldNames[name] <> invalid, k: kind }
                        if skipNames[name] <> invalid then skipping++
                    end if
                end if
            end if
            after = Mid(piece, at + 1)
            if after = " "
                joined = false
            else if skipping = 0 and after <> ""
                if Instr(1, after, "&") > 0 then after = entities(after)
                if Instr(1, after, soft) > 0 then after = after.Replace(soft, "")
                style = 0
                if here.i then style = 1
                if here.b then style = 2
                if Left(after, 1) = " " then joined = false
                if Instr(1, after, " ") = 0
                    parts = [after]
                else
                    parts = after.Split(" ")
                end if
                for each w in parts
                    if w <> ""
                        if fresh
                            blocks.Push(here.k)
                            fresh = false
                            newLine = false
                            joined = false
                        end if
                        words.Push({ w: w, c: here.c, s: style, g: joined, n: newLine, b: blocks.Count() - 1 })
                        newLine = false
                        joined = false
                    end if
                end for
                joined = Right(after, 1) <> " " and words.Count() > 0
            end if
        end if
    end for
    return { words: words, blocks: blocks }
end function

' Whether a word ends its sentence, with the word after it ("" = none): THE READERS' ONE RULE
' (Epubunum's notes/sentence-ends.md, ReaderTizen's Sentence.ts). Closing quotes and brackets
' are passed over; ".", "!" or "?" ends one, but not after an abbreviation or an initial, nor
' a full stop with a lower-case word after it ("to I.F. to American").
function endsSentence(word as string, after as string) as boolean
    if m.shortWords = invalid
        m.shortWords = { "mr.": 1, "mrs.": 1, "ms.": 1, "dr.": 1, "st.": 1, "jr.": 1, "sr.": 1, "mt.": 1, "vs.": 1, "prof.": 1, "rev.": 1, "capt.": 1, "col.": 1, "gen.": 1 }
        ' " ' ) ] } * and the curly and pointed ones that close; " ' ( [ and those that open
        m.closing = { "34": 1, "39": 1, "41": 1, "93": 1, "125": 1, "42": 1, "8217": 1, "8221": 1, "187": 1 }
        m.opening = { "34": 1, "39": 1, "40": 1, "91": 1, "8216": 1, "8220": 1, "171": 1 }
    end if
    w = word
    last = Asc(Right(w, 1))
    while Len(w) > 1 and m.closing[last.ToStr()] <> invalid
        w = Left(w, Len(w) - 1)
        last = Asc(Right(w, 1))
    end while
    if last = 33 or last = 63 then return true
    if last <> 46 then return false
    w = LCase(bareStart(w))
    if m.shortWords[w] <> invalid then return false
    if Len(w) = 2 and w >= "a" and w < "{" then return false
    next_ = Left(bareStart(after), 1)
    return next_ = "" or not (next_ = LCase(next_) and next_ <> UCase(next_))
end function

' A word without the quotes and brackets that open before it.
function bareStart(word as string) as string
    w = word
    while Len(w) > 1 and m.opening[Asc(Left(w, 1)).ToStr()] <> invalid
        w = Mid(w, 2)
    end while
    return w
end function

' Each word given its sentence's number (z), and for each clip which sentence and which
' paragraph it is in: { sentence, paragraph }.
function placesOf(chapter as object, count as integer) as object
    sentence = []
    paragraph = []
    for i = 0 to count - 1
        sentence.Push(-1)
        paragraph.Push(-1)
    end for
    now_ = 0
    block = -1
    ended = false
    ' a word in two pieces ("word</span>.") is one word here
    whole = ""
    words = chapter.words
    last = words.Count() - 1
    for i = 0 to last
        word = words[i]
        if word.b <> block or ended
            now_++
            block = word.b
            ended = false
        end if
        word.z = now_
        if word.c >= 0
            if sentence[word.c] < 0
                sentence[word.c] = now_
                paragraph[word.c] = block
            end if
        end if
        if word.g
            whole += word.w
        else
            whole = word.w
        end if
        ' (a letter or a comma ends no sentence: only the few others are looked at)
        code = Asc(Right(whole, 1))
        if not ((code >= 97 and code <= 122) or code = 44)
            after = ""
            goesOn = false
            if i < last
                if words[i + 1].b = block
                    after = words[i + 1].w
                    goesOn = words[i + 1].g
                end if
            end if
            if not goesOn then ended = endsSentence(whole, after)
        end if
    end for
    return { sentence: sentence, paragraph: paragraph }
end function
