' How long an .mp3 is, from its beginning: its Xing, Info or VBRI header's count of frames, else its
' size at the first frame's rate (ReaderTizen's Mp3.ts). With zip.brs (bookBytes), mp4.brs (peek) and
' id3.brs (seven). One call, two when a tag with a picture lies in front.

' A frame's head at a place of some bytes: { rate kbit/s, hertz, samples, size, side }, invalid: none.
function frameIn(b as object, p as integer) as object
    if p + 4 > b.Count() then return invalid
    if b[p] <> 255 or b[p + 1] < 224 then return invalid
    ' (layer III)
    if Int(b[p + 1] / 2) mod 4 <> 1 then return invalid
    version = Int(b[p + 1] / 8) mod 4
    if version = 1 then return invalid
    first = version = 3
    hertz = [44100, 48000, 32000, 0][Int(b[p + 2] / 4) mod 4]
    rates = [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160, 0]
    if first then rates = [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320, 0]
    rate = rates[Int(b[p + 2] / 16)]
    if hertz = 0 or rate = 0 then return invalid
    if version = 2 then hertz = hertz / 2
    if version = 0 then hertz = hertz / 4
    mono = Int(b[p + 3] / 64) = 3
    f = { rate: rate, hertz: hertz, samples: 576, size: 0, side: 17 }
    if first
        f.samples = 1152
        f.size = Int(144000 * rate / hertz)
        if not mono then f.side = 32
    else
        f.size = Int(72000 * rate / hertz)
        if mono then f.side = 9
    end if
    f.size += Int(b[p + 2] / 2) mod 2
    return f
end function

' Its length, s; 0: not found. m.zipWhy says why when the server is to blame.
function mp3Length(size as longinteger) as double
    peekBegin(size)
    if size < 512 then return 0
    zero& = 0
    h = peek(zero&, 10)
    if h = invalid then return 0
    from% = 0
    if h[0] = 73 and h[1] = 68 and h[2] = 51
        from% = 10 + seven(h, 6)
        if h[3] = 4 and Int(h[5] / 16) mod 2 = 1 then from% += 10
    end if
    if from% + 512 > size then return 0
    b = m.peekHas
    base% = from%
    p = from%
    if from% + 2048 > b.Count() and b.Count() < size
        some& = 4096
        if some& > size - from% then some& = size - from%
        at& = from%
        b = bookBytes(at&, some&)
        if b = invalid then return 0
        p = 0
    else
        base% = 0
    end if
    ' the first frame that another follows: two bytes alone are no proof
    f = invalid
    while p + 4 <= b.Count()
        if b[p] = 255
            f = frameIn(b, p)
            if f <> invalid
                if p + f.size + 4 > b.Count() then exit while
                if frameIn(b, p + f.size) <> invalid then exit while
                f = invalid
            end if
        end if
        p++
    end while
    if f = invalid then return 0
    count& = 0
    x = p + 4 + f.side
    if wordAt(b, x) = "Xing" or wordAt(b, x) = "Info"
        if b[x + 7] mod 2 = 1 then count& = u32high(b, x + 8)
    else if wordAt(b, p + 36) = "VBRI"
        count& = u32high(b, p + 50)
    end if
    ' (as a double: two whole numbers divided can lose what is behind the point)
    many# = count&
    if count& > 0 then return many# * f.samples / f.hertz
    many# = size - base% - p
    return many# / (f.rate * 125)
end function

' Four letters at a place; "" when they, or the numbers behind them, are not there.
function wordAt(b as object, at as integer) as string
    if at + 20 > b.Count() then return ""
    word = ""
    for i = at to at + 3
        if b[i] < 65 or b[i] > 122 then return ""
        word += Chr(b[i])
    end for
    return word
end function
