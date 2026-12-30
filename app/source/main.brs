' ReaderRoku's start: what the box is, then the reader's screen until it is closed.
sub Main()
    app = CreateObject("roAppInfo")
    info = CreateObject("roDeviceInfo")
    os = info.GetOSVersion()
    print "reader: ReaderRoku "; app.GetVersion(); " on "; info.GetModel(); ", Roku OS "; os.major; "."; os.minor; "."; os.revision; " build "; os.build
    print "reader: picture "; info.GetVideoMode(); ", graphics "; info.GetGraphicsPlatform(); ", memory "; info.GetGeneralMemoryLevel()

    text = ReadAsciiFile("pkg:/audio/words.json")
    words = ParseJson(text)
    if words = invalid
        print "reader: NO WORDS - words.json was not read"
        return
    end if

    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    scene = screen.CreateScene("Reader")
    screen.Show()
    scene.version = app.GetVersion()
    scene.words = words
    while true
        msg = Wait(0, port)
        if Type(msg) = "roSGScreenEvent" and msg.IsScreenClosed()
            print "reader: closed"
            return
        end if
    end while
end sub
