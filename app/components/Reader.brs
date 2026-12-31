' The reader's screen: which servers there are, pairing with one, its books, one of
' them open. What the servers are asked is LinkTask's, who they are FindTask's.

' The tasks begun; the servers paired are asked for when LinkTask is ready.
sub init()
    m.title = m.top.findNode("title")
    m.note = m.top.findNode("note")
    m.serverList = m.top.findNode("servers")
    m.bookList = m.top.findNode("books")
    m.foot = m.top.findNode("foot")
    ' the servers by id: { id, name, nick, host, port, link, version, paired, here }
    m.servers = {}
    m.rows = []
    m.books = []
    ' where the reader is: servers or books; over it a box, the player or the text test
    m.place = "servers"
    m.box = invalid
    m.player = invalid
    m.test = invalid
    m.boxServer = invalid
    m.busy = ""
    m.looking = ""
    m.forgetAt = ""
    ' the text's size in a book, as it was left
    m.sizeAt = -1
    ' the screensaver stays away while an audiobook plays, as it was left
    m.stayOn = false

    m.serverList.observeField("itemSelected", "onServer")
    m.bookList.observeField("itemSelected", "onBook")
    m.bookList.observeField("itemFocused", "onNear")
    m.covers = CreateObject("roSGNode", "CoverTask")
    m.covers.observeField("said", "onCover")
    m.covers.observeField("lengths", "onLengths")
    m.link = CreateObject("roSGNode", "LinkTask")
    m.link.observeField("said", "onSaid")
    m.link.control = "RUN"
    m.find = CreateObject("roSGNode", "FindTask")
    m.find.observeField("found", "onFound")
    m.find.observeField("progress", "onProgress")
    m.find.control = "RUN"
    showServers()
    m.serverList.setFocus(true)
end sub

' The version, in the foot.
sub onVersion()
    showServers()
end sub

' ------------------------------------------------------------- the servers

' The servers' rows: the paired ones first, then the others, then what can be done.
sub showServers()
    if m.place <> "servers" then return
    m.title.text = "Private libraries"
    said = m.busy
    if said = "" then said = m.looking
    if said = "" then said = "Choose a server. One not paired yet shows a code to set here."
    m.note.text = said
    m.foot.text = "ReaderRoku " + m.top.version + "     OK open or pair     * forget a pairing     Back leaves"
    rows = []
    titles = []
    for each wanted in [true, false]
        part = []
        for each id in m.servers
            if m.servers[id].paired = wanted then part.Push(m.servers[id])
        end for
        for each s in part
            s.sorted = LCase(shownName(s))
        end for
        part.SortBy("sorted")
        for each s in part
            state = "not paired"
            if s.link < 3
                state = "needs updating"
            else if s.paired
                state = "paired"
                if not s.here then state = "paired, not heard yet"
            end if
            rows.Push({ key: s.id, server: s })
            titles.Push(shownName(s) + "   -   " + state)
        end for
    end for
    rows.Push({ key: "look" })
    titles.Push("Look on this network")
    rows.Push({ key: "test" })
    titles.Push("The text test of zip 01")

    ' the row chosen stays the row chosen, wherever it goes
    was = ""
    at = m.serverList.itemFocused
    if at >= 0 and at < m.rows.Count() then was = m.rows[at].key
    ' (the first server found is chosen, while nothing else was)
    if was = "look" and m.rows[0].key = "look" and rows[0].server <> invalid then was = rows[0].key
    same = rows.Count() = m.rows.Count() and m.serverList.content <> invalid
    m.rows = rows
    if same
        for i = 0 to titles.Count() - 1
            m.serverList.content.getChild(i).title = titles[i]
        end for
    else
        fill(m.serverList, titles)
        for i = 0 to rows.Count() - 1
            if rows[i].key = was then m.serverList.jumpToItem = i
        end for
    end if
end sub

' A list's rows.
sub fill(list as object, titles as object)
    content = CreateObject("roSGNode", "ContentNode")
    nodes = []
    for each title in titles
        node = CreateObject("roSGNode", "ContentNode")
        node.title = title
        nodes.Push(node)
    end for
    content.appendChildren(nodes)
    list.content = content
end sub

' FindTask found a server, or heard its goodbye.
sub onFound()
    found = m.find.found
    was = m.servers[found.id]
    if found.how = "bye"
        if was <> invalid then was.here = false
        showServers()
        return
    end if
    ' (a server at two addresses keeps the first that was found)
    if was <> invalid and was.here then return
    paired = false
    if was <> invalid then paired = was.paired
    found.paired = paired
    found.here = true
    m.servers[found.id] = found
    if found.link >= 3 then m.link.ask = { what: "greet", server: found }
    showServers()
end sub

' How the look goes.
sub onProgress()
    p = m.find.progress
    if p.over
        m.looking = ""
    else
        m.looking = "Looking on this network: " + p.done.ToStr() + " of " + p.total.ToStr()
    end if
    showServers()
end sub

' A row of the servers was pressed.
sub onServer()
    if m.busy <> "" then return
    row = m.rows[m.serverList.itemSelected]
    if row = invalid then return
    if row.key = "look"
        m.looking = "Looking on this network"
        m.find.look = m.find.look + 1
    else if row.key = "test"
        openTest()
        return
    else if row.server.link < 3
        m.busy = ""
        m.looking = shownName(row.server) + " needs updating before this reader can use it."
    else if row.server.paired
        openServer(row.server)
    else
        m.busy = "Asking " + shownName(row.server) + " for a code"
        m.link.ask = { what: "pair", server: row.server }
    end if
    showServers()
end sub

' A paired server's books asked for.
sub openServer(server as object)
    m.busy = "Asking " + shownName(server) + " for its books"
    m.link.ask = { what: "open", server: server }
    showServers()
end sub

' ------------------------------------------------------------- the answers

' LinkTask answered.
sub onSaid()
    said = m.link.said
    what = said.what
    if what = "ready"
        m.link.ask = { what: "known" }
    else if what = "known"
        for each s in said.servers
            was = m.servers[s.id]
            if was = invalid
                s.paired = true
                s.here = false
                m.servers[s.id] = s
            else
                was.paired = true
            end if
        end for
        m.sizeAt = said.size
        m.stayOn = said.stayOn
        if said.servers.Count() = 0 then m.find.look = m.find.look + 1
        showServers()
    else if what = "pair"
        m.busy = ""
        if said.why = ""
            openBox(said.server)
        else
            m.looking = shownName(said.server) + ": " + said.why
        end if
        showServers()
    else if what = "confirm"
        if said.why = ""
            if m.servers[said.server.id] <> invalid then m.servers[said.server.id].paired = true
            closeBox()
            openServer(said.server)
        else if m.box <> invalid
            m.box.hint = ""
            m.box.hint = "Not paired: " + said.why
        end if
    else if what = "open"
        opened(said)
    else if what = "slice"
        ' (an answer to a book left meanwhile is nobody's)
        if m.player <> invalid and said.book.path = m.player.book.path
            if said.why = "" and said.urls.Count() > 0
                m.player.urls = said.urls
            else if said.why = ""
                m.player.url = said.url
            else
                m.player.words = "No sound: " + said.why
            end if
        end if
    else if what = "waiting"
        if m.busy <> ""
            m.busy = shownName(said.server) + " does not answer yet - asking again"
            showServers()
        end if
    else if what = "forget"
        if m.servers[said.server.id] <> invalid then m.servers[said.server.id].paired = false
        showServers()
    end if
end sub

' A server's books are here, or why not.
sub opened(said as object)
    m.busy = ""
    if said.why = "" and m.servers[said.server.id] <> invalid then m.servers[said.server.id].here = true
    if said.why <> "" or said.books.Count() = 0
        why = said.why
        if why = "" then why = "it has no .epub, .m4b, .m4a or .mp3 book"
        if why.StartsWith("not paired") and m.servers[said.server.id] <> invalid then m.servers[said.server.id].paired = false
        m.looking = shownName(said.server) + ": " + why
        showServers()
        return
    end if
    m.books = said.books
    m.manyLibraries = said.libraries > 1
    for each b in m.books
        b.where = shownName(said.server)
        if b.libraryName <> "" then b.where += " - " + b.libraryName
    end for
    m.place = "books"
    m.title.text = shownName(said.server)
    m.note.text = m.books.Count().ToStr() + " books"
    m.foot.text = "OK opens     Back the servers"
    content = CreateObject("roSGNode", "ContentNode")
    nodes = []
    for each b in m.books
        node = CreateObject("roSGNode", "ContentNode")
        node.title = b.title
        node.shortDescriptionLine1 = bookLine(b)
        nodes.Push(node)
    end for
    content.appendChildren(nodes)
    m.bookList.content = content
    m.covers.near = 0
    m.covers.list = m.covers.list + 1
    m.covers.books = m.books
    if m.covers.state <> "run" then m.covers.control = "RUN"
    m.serverList.visible = false
    heading(80, 48, 116, 986)
    m.bookList.visible = true
    m.bookList.setFocus(true)
end sub

' Where the three lines stand: from the left, and each from the top (the shelf needs the room).
sub heading(left as integer, title as integer, note as integer, foot as integer)
    m.title.translation = [left, title]
    m.note.translation = [left, note]
    m.foot.translation = [left, foot]
end sub

' The line under a book's title: where it was left, else what it is.
function bookLine(b as object) as string
    if b.place <> invalid
        if b.kind = "epub" then return "Chapter " + (b.place.n + 1).ToStr()
        if b.parts <> invalid then return "Part " + (b.place.n + 1).ToStr() + " at " + clockWords(b.place.t)
        return "At " + clockWords(b.place.t)
    end if
    if b.kind = "epub" then return "Book"
    return "Audiobook"
end function

' The book chosen, in words, over the shelf; the covers of its row and the next go first.
sub onNear()
    at = m.bookList.itemFocused
    if at < 0 or at >= m.books.Count() then return
    m.covers.near = Int(at / 8) * 8
    b = m.books[at]
    line = b.title
    if textOf(b.author) <> "" then line += "  -  " + b.author
    if m.manyLibraries and b.libraryName <> "" then line += "  -  " + b.libraryName
    m.note.text = line + "  -  " + Int(b.total / 1048576).ToStr() + " MB  -  " + (at + 1).ToStr() + " of " + m.books.Count().ToStr()
end sub

' A cover, and the book's own title and author.
sub onCover()
    said = m.covers.said
    if said.list <> m.covers.list or said.i >= m.books.Count() then return
    b = m.books[said.i]
    if said.title <> "" then b.title = said.title
    b.author = said.author
    node = m.bookList.content.getChild(said.i)
    if node.title <> b.title then node.title = b.title
    if said.file <> "" then node.hdPosterUrl = said.file
    if m.bookList.itemFocused = said.i then onNear()
end sub

' ------------------------------------------------- the box, the player, the test

' The code's box over the servers.
sub openBox(server as object)
    m.boxServer = server
    m.box = CreateObject("roSGNode", "CodeBox")
    m.box.name = shownName(server)
    m.box.observeField("code", "onCode")
    m.top.appendChild(m.box)
    m.box.setFocus(true)
end sub

' Six numbers were set.
sub onCode()
    m.link.ask = { what: "confirm", server: m.boxServer, code: m.box.code }
end sub

' The box closed.
sub closeBox()
    if m.box = invalid then return
    m.top.removeChild(m.box)
    m.box = invalid
    m.serverList.setFocus(true)
end sub

' A book was pressed.
sub onBook()
    book = m.books[m.bookList.itemSelected]
    if book = invalid then return
    m.covers.hold = true
    ' (an audiobook's player, or an .epub's page: they have the same fields)
    name = "Player"
    if book.kind = "epub" then name = "BookPage"
    m.player = CreateObject("roSGNode", name)
    m.player.observeField("heard", "onHeard")
    m.player.observeField("want", "onWant")
    m.player.observeField("place", "onPlace")
    if book.kind = "epub"
        if m.sizeAt >= 0 then m.player.sizeAt = m.sizeAt
        m.player.observeField("sizeAt", "onSize")
    else
        m.player.stayOn = m.stayOn
        m.player.observeField("stayOn", "onStayOn")
    end if
    if book.parts <> invalid then m.covers.measure = { book: book, from: placeFile(book) }
    m.top.appendChild(m.player)
    m.player.setFocus(true)
    m.player.book = book
end sub

' Which of its files a book is in.
function placeFile(book as object) as integer
    if book.place = invalid then return 0
    if book.place.n < 0 or book.place.n >= book.parts.Count() then return 0
    return book.place.n
end function

' The lengths of the open book's files.
sub onLengths()
    said = m.covers.lengths
    if m.player = invalid then return
    if m.player.book.path = said.path and m.player.hasField("lengths") then m.player.lengths = said.s
end sub

' It wants an address to stream from.
sub onWant()
    if m.player <> invalid then m.link.ask = { what: "slice", book: m.player.book, want: m.player.want }
end sub

' The server is told what is heard.
sub onHeard()
    path = ""
    if m.player.book.kind = "sound" then path = m.player.path
    m.link.ask = { what: "playing", book: m.player.book, state: m.player.heard, path: path }
end sub

' Where the book is: kept, and shown in its row.
sub onPlace()
    place = m.player.place
    m.link.ask = { what: "place", book: m.player.book, place: place }
    for i = 0 to m.books.Count() - 1
        b = m.books[i]
        if b.path = m.player.book.path and b.library = m.player.book.library
            if place.over = true
                b.place = invalid
            else
                b.place = place
            end if
            m.bookList.content.getChild(i).shortDescriptionLine1 = bookLine(b)
        end if
    end for
end sub

' The text's size was changed: kept.
sub onSize()
    m.sizeAt = m.player.sizeAt
    m.link.ask = { what: "size", at: m.sizeAt }
end sub

' The screensaver's switch was turned: kept.
sub onStayOn()
    m.stayOn = m.player.stayOn
    m.link.ask = { what: "stayOn", on: m.stayOn }
end sub

' The player left.
sub closePlayer()
    m.player.leave = true
    m.top.removeChild(m.player)
    m.player = invalid
    m.covers.measure = {}
    m.covers.hold = false
    m.bookList.setFocus(true)
end sub

' Zip 01's test.
sub openTest()
    m.test = CreateObject("roSGNode", "PageTest")
    m.top.appendChild(m.test)
    m.test.version = m.top.version
    m.test.words = m.top.words
    m.test.setFocus(true)
end sub

' A key nobody under the focus took.
function onKeyEvent(key as string, press as boolean) as boolean
    if not press then return false
    if key = "back"
        if m.box <> invalid
            closeBox()
            showServers()
        else if m.player <> invalid
            closePlayer()
        else if m.test <> invalid
            m.test.leave = true
            m.top.removeChild(m.test)
            m.test = invalid
            m.serverList.setFocus(true)
        else if m.place = "books"
            m.place = "servers"
            m.looking = ""
            m.bookList.visible = false
            heading(160, 90, 166, 980)
            m.serverList.visible = true
            m.serverList.setFocus(true)
            showServers()
        else
            return false
        end if
        return true
    end if
    if key = "options" and m.place = "servers" and m.box = invalid and m.test = invalid
        row = m.rows[m.serverList.itemFocused]
        if row = invalid or row.server = invalid then return true
        if not row.server.paired then return true
        if m.forgetAt = row.key
            m.forgetAt = ""
            m.looking = ""
            m.link.ask = { what: "forget", server: row.server }
        else
            m.forgetAt = row.key
            m.looking = "* once more forgets the pairing with " + shownName(row.server)
            showServers()
        end if
        return true
    end if
    return false
end function
