' ReaderRoku's start: what the box is, the sound copied where a player may prefer it,
' then the test's screen until it is closed.
sub Main()
    app = CreateObject("roAppInfo")
    info = CreateObject("roDeviceInfo")
    os = info.GetOSVersion()
    print "reader: ReaderRoku "; app.GetVersion(); " on "; info.GetModel(); ", Roku OS "; os.major; "."; os.minor; "."; os.revision; " build "; os.build
    print "reader: picture "; info.GetVideoMode(); ", graphics "; info.GetGraphicsPlatform(); ", memory "; info.GetGeneralMemoryLevel()

    text = ReadAsciiFile("pkg:/audio/words.json")
    clock = CreateObject("roTimespan")
    words = ParseJson(text)
    if words = invalid
        print "reader: NO WORDS - words.json was not read"
        return
    end if
    print "reader: "; words.Count(); " words read in "; clock.TotalMilliseconds(); " ms"

    clock.Mark()
    copied = CopyFile("pkg:/audio/words.m4a", "tmp:/words.m4a")
    print "reader: the sound copied to tmp: "; copied; ", "; clock.TotalMilliseconds(); " ms"

    ' the other way to know a word's width: the font registry, here for its time only
    clock.Mark()
    fonts = CreateObject("roFontRegistry")
    fonts.Register("pkg:/fonts/Gelasio-Regular.ttf")
    families = fonts.GetFamilies()
    if families.Count() > 0
        font = fonts.GetFont(families[0], 44, false, false)
        total = 0
        for each word in words
            total += font.GetOneLineWidth(word.w, 2000)
        end for
        print "reader: font registry - "; words.Count(); " words measured in "; clock.TotalMilliseconds(); " ms, "; total; " wide in all"
    else
        print "reader: font registry - the font was not taken"
    end if

    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.SetMessagePort(port)
    scene = screen.CreateScene("PageTest")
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
