' "Deflate" unpacked in BrightScript (RFC 1951): only for when Roku's own way fails (zip.brs).
' Codes of up to 9 bits are found at once in a table, longer ones bit by bit.

' The bytes at from, length of them, unpacked to `size` bytes; invalid: they are wrong.
function inflate(b as object, from as integer, length as integer, size as integer) as object
    s = { b: b, at: from, last: from + length, hold: 0, bits: 0, bad: false }
    out = CreateObject("roByteArray")
    if size > 0 then out[size - 1] = 0
    n = 0
    fixedCodes = invalid
    final = 0
    while final = 0 and not s.bad
        final = takeBits(s, 1)
        kind = takeBits(s, 2)
        if kind = 0
            s.hold = 0
            s.bits = 0
            if s.at + 4 > s.last then return invalid
            count = b[s.at] + b[s.at + 1] * 256
            s.at += 4
            if s.at + count > s.last or n + count > size then return invalid
            for i = 1 to count
                out[n] = b[s.at]
                n++
                s.at++
            end for
        else if kind = 1 or kind = 2
            if kind = 1
                if fixedCodes = invalid
                    lengths = []
                    for i = 0 to 287
                        v = 8
                        if i > 143 and i < 256 then v = 9
                        if i > 255 and i < 280 then v = 7
                        lengths.Push(v)
                    end for
                    far = []
                    for i = 0 to 29
                        far.Push(5)
                    end for
                    fixedCodes = [makeCodes(lengths), makeCodes(far)]
                end if
                codes = fixedCodes
            else
                codes = readCodes(s)
                if codes = invalid then return invalid
            end if
            n = copyBlock(s, codes[0], codes[1], out, n, size)
            if n < 0 then return invalid
        else
            return invalid
        end if
    end while
    if s.bad or n <> size then return invalid
    return out
end function

' So many bits (16 at most).
function takeBits(s as object, count as integer) as integer
    while s.bits < count
        if s.at >= s.last
            s.bad = true
            return 0
        end if
        s.hold = s.hold or (s.b[s.at] << s.bits)
        s.at++
        s.bits += 8
    end while
    v = s.hold and ((1 << count) - 1)
    s.hold = s.hold >> count
    s.bits -= count
    return v
end function

' A code's table from its lengths: quick (9 bits -> length * 512 + symbol), counts and symbols.
function makeCodes(lengths as object) as object
    counts = []
    offsets = []
    for i = 0 to 15
        counts.Push(0)
        offsets.Push(0)
    end for
    for each l in lengths
        counts[l]++
    end for
    counts[0] = 0
    nextCode = [0]
    code = 0
    for i = 1 to 15
        code = (code + counts[i - 1]) << 1
        nextCode.Push(code)
        if i > 1 then offsets[i] = offsets[i - 1] + counts[i - 1]
    end for
    quick = []
    quick[511] = 0
    for i = 0 to 511
        quick[i] = 0
    end for
    symbols = []
    if lengths.Count() > 0 then symbols[lengths.Count() - 1] = 0
    for symbol = 0 to lengths.Count() - 1
        l = lengths[symbol]
        if l > 0
            symbols[offsets[l]] = symbol
            offsets[l]++
            if l <= 9
                ' (the code's bits come the highest first: turned round)
                c = nextCode[l]
                r = 0
                for k = 1 to l
                    r = (r << 1) or (c and 1)
                    c = c >> 1
                end for
                for at = r to 511 step 1 << l
                    quick[at] = l * 512 + symbol
                end for
            end if
            nextCode[l]++
        end if
    end for
    return { quick: quick, counts: counts, symbols: symbols }
end function

' A symbol the slow way, bit by bit.
function slowSymbol(s as object, codes as object) as integer
    code = 0
    first = 0
    index = 0
    for l = 1 to 15
        code = code or takeBits(s, 1)
        if s.bad then return -1
        count = codes.counts[l]
        if code - count < first then return codes.symbols[index + (code - first)]
        index += count
        first = (first + count) << 1
        code = code << 1
    end for
    return -1
end function

' A symbol.
function takeSymbol(s as object, codes as object) as integer
    while s.bits < 9 and s.at < s.last
        s.hold = s.hold or (s.b[s.at] << s.bits)
        s.at++
        s.bits += 8
    end while
    v = codes.quick[s.hold and 511]
    l = v >> 9
    if l > 0 and l <= s.bits
        s.hold = s.hold >> l
        s.bits -= l
        return v and 511
    end if
    return slowSymbol(s, codes)
end function

' A block's own codes.
function readCodes(s as object) as object
    literals = takeBits(s, 5) + 257
    fars = takeBits(s, 5) + 1
    given = takeBits(s, 4) + 4
    order = [16, 17, 18, 0, 8, 7, 9, 6, 10, 5, 11, 4, 12, 3, 13, 2, 14, 1, 15]
    lengths = []
    for i = 0 to 18
        lengths.Push(0)
    end for
    for i = 0 to given - 1
        lengths[order[i]] = takeBits(s, 3)
    end for
    codes = makeCodes(lengths)
    all = []
    while all.Count() < literals + fars
        symbol = takeSymbol(s, codes)
        if symbol < 0 or s.bad then return invalid
        if symbol < 16
            all.Push(symbol)
        else
            v = 0
            if symbol = 16
                if all.Count() = 0 then return invalid
                v = all[all.Count() - 1]
                times = 3 + takeBits(s, 2)
            else if symbol = 17
                times = 3 + takeBits(s, 3)
            else
                times = 11 + takeBits(s, 7)
            end if
            for i = 1 to times
                all.Push(v)
            end for
        end if
    end while
    if all.Count() > literals + fars then return invalid
    one = []
    two = []
    for i = 0 to literals - 1
        one.Push(all[i])
    end for
    for i = literals to literals + fars - 1
        two.Push(all[i])
    end for
    return [makeCodes(one), makeCodes(two)]
end function

' A block's bytes put into out from n; gives the new n, -1 = wrong.
function copyBlock(s as object, codes as object, farCodes as object, out as object, n as integer, size as integer) as integer
    base = [3, 4, 5, 6, 7, 8, 9, 10, 11, 13, 15, 17, 19, 23, 27, 31, 35, 43, 51, 59, 67, 83, 99, 115, 131, 163, 195, 227, 258]
    more = [0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 4, 4, 5, 5, 5, 5, 0]
    farBase = [1, 2, 3, 4, 5, 7, 9, 13, 17, 25, 33, 49, 65, 97, 129, 193, 257, 385, 513, 769, 1025, 1537, 2049, 3073, 4097, 6145, 8193, 12289, 16385, 24577]
    farMore = [0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 4, 4, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11, 11, 12, 12, 13, 13]
    b = s.b
    quick = codes.quick
    while true
        ' (the quick way of takeSymbol, written out here: this is where the time goes)
        while s.bits < 9 and s.at < s.last
            s.hold = s.hold or (b[s.at] << s.bits)
            s.at++
            s.bits += 8
        end while
        v = quick[s.hold and 511]
        l = v >> 9
        if l > 0 and l <= s.bits
            s.hold = s.hold >> l
            s.bits -= l
            symbol = v and 511
        else
            symbol = slowSymbol(s, codes)
        end if
        if symbol < 0 or s.bad then return -1
        if symbol < 256
            if n >= size then return -1
            out[n] = symbol
            n++
        else if symbol = 256
            return n
        else
            symbol -= 257
            if symbol > 28 then return -1
            count = base[symbol] + takeBits(s, more[symbol])
            symbol = takeSymbol(s, farCodes)
            if symbol < 0 or symbol > 29 then return -1
            back = farBase[symbol] + takeBits(s, farMore[symbol])
            if s.bad or back > n or n + count > size then return -1
            for i = 1 to count
                out[n] = out[n - back]
                n++
            end for
        end if
    end while
    return -1
end function
