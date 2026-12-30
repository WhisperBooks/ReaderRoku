' A book on the shelf (BookCell.xml). The grid gives a cell to another book as it moves.

' The small text.
sub init()
    m.node = invalid
    m.cover = m.top.findNode("cover")
    m.name = m.top.findNode("name")
    for each id in ["name", "title", "line"]
        font = CreateObject("roSGNode", "Font")
        font.uri = "pkg:/fonts/Gelasio-Regular.ttf"
        font.size = 22
        if id = "name" then font.size = 28
        if id = "line" then font.size = 20
        m.top.findNode(id).font = font
    end for
    m.cover.observeField("loadStatus", "onLoaded")
end sub

' Another book.
sub onContent()
    if m.node <> invalid
        m.node.unobserveField("hdPosterUrl")
        m.node.unobserveField("title")
        m.node.unobserveField("shortDescriptionLine1")
    end if
    m.node = m.top.itemContent
    if m.node = invalid then return
    m.node.observeField("hdPosterUrl", "show")
    m.node.observeField("title", "show")
    m.node.observeField("shortDescriptionLine1", "show")
    show()
end sub

' Its words and its cover.
sub show()
    if m.node = invalid then return
    m.name.text = m.node.title
    m.top.findNode("title").text = m.node.title
    m.top.findNode("line").text = m.node.shortDescriptionLine1
    if m.cover.uri <> m.node.hdPosterUrl then m.cover.uri = m.node.hdPosterUrl
    onLoaded()
end sub

' The name on the plain cover stays until the picture is there, and when it cannot be shown.
sub onLoaded()
    there = m.cover.loadStatus = "ready" and m.cover.uri <> ""
    m.name.visible = not there
end sub
