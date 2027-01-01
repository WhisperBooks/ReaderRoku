' What a picture's file says of itself: its kind and its size. The few bytes that are wanted are
' read, never the whole.

' What a file's first bytes say it is: ".jpg", ".png", ".webp", ".gif"; "": no picture.
function pictureKind(file as string) as string
    b = CreateObject("roByteArray")
    if not b.ReadFile(file, 0, 12) then return ""
    if b.Count() < 12 then return ""
    if b[0] = 255 and b[1] = 216 and b[2] = 255 then return ".jpg"
    if b[0] = 137 and b[1] = 80 and b[2] = 78 and b[3] = 71 then return ".png"
    if b[0] = 82 and b[1] = 73 and b[2] = 70 and b[3] = 70 and b[8] = 87 and b[9] = 69 then return ".webp"
    if b[0] = 71 and b[1] = 73 and b[2] = 70 then return ".gif"
    return ""
end function

' Bytes of a file; fewer at its end, none past it.
function fileBytes(file as string, at as integer, count as integer) as object
    b = CreateObject("roByteArray")
    b.ReadFile(file, at, count)
    return b
end function

' A picture's size, and whether what is behind it shows through: { w, h, clear }; w 0: not told.
function pictureSize(file as string, kind as string) as object
    size = { w: 0, h: 0, clear: false }
    if kind = ".jpg"
        jpegSize(file, size)
    else if kind = ".png"
        pngSize(file, size)
    else if kind = ".gif"
        b = fileBytes(file, 0, 1024)
        if b.Count() < 14 then return size
        size.w = b[6] + b[7] * 256
        size.h = b[8] + b[9] * 256
        ' (its first picture's note: a colour that is none)
        for i = 13 to b.Count() - 4
            if b[i] = 33 and b[i + 1] = 249 and b[i + 2] = 4
                size.clear = (b[i + 3] and 1) = 1
                exit for
            end if
        end for
    else if kind = ".webp"
        b = fileBytes(file, 0, 30)
        if b.Count() < 30 then return size
        if b[15] = 88
            size.clear = (b[20] and 16) = 16
            size.w = b[24] + b[25] * 256 + b[26] * 65536 + 1
            size.h = b[27] + b[28] * 256 + b[29] * 65536 + 1
        else if b[15] = 76
            size.w = b[21] + (b[22] and 63) * 256 + 1
            size.h = Int(b[22] / 64) + b[23] * 4 + (b[24] and 15) * 1024 + 1
            size.clear = (b[24] and 16) = 16
        else
            size.w = b[26] + (b[27] and 63) * 256
            size.h = b[28] + (b[29] and 63) * 256
        end if
    end if
    return size
end function

' A .jpg's size: from mark to mark until the frame's.
sub jpegSize(file as string, size as object)
    at = 2
    for marks = 1 to 200
        b = fileBytes(file, at, 9)
        if b.Count() < 9 then return
        if b[0] <> 255 then return
        mark = b[1]
        if mark = 255
            at++
        else if mark >= 192 and mark <= 207 and mark <> 196 and mark <> 200 and mark <> 204
            size.h = b[5] * 256 + b[6]
            size.w = b[7] * 256 + b[8]
            return
        else if mark = 218 or mark = 217
            return
        else
            at += 2 + b[2] * 256 + b[3]
        end if
    end for
end sub

' A .png's size; it is clear when its colours say so, or a chunk before its picture does.
sub pngSize(file as string, size as object)
    b = fileBytes(file, 0, 33)
    if b.Count() < 33 then return
    if b[16] <> 0 or b[20] <> 0 then return
    size.w = b[17] * 65536 + b[18] * 256 + b[19]
    size.h = b[21] * 65536 + b[22] * 256 + b[23]
    size.clear = b[25] = 4 or b[25] = 6
    at = 33
    for chunks = 1 to 60
        if size.clear then return
        b = fileBytes(file, at, 8)
        if b.Count() < 8 then return
        if b[0] <> 0 then return
        ' (IDAT: the picture; tRNS: colours that are none)
        if b[4] = 73 and b[5] = 68 then return
        if b[4] = 116 and b[5] = 82 then size.clear = true
        at += 12 + b[1] * 65536 + b[2] * 256 + b[3]
    end for
end sub

' A file put into cachefs:. IT CAN BE FULL: then the pictures
' kept of other books go, all but those in `mine` (by their whole names).
function keepFile(from as string, name as string, mine as object) as boolean
    if CopyFile(from, name) then return true
    DeleteFile(name)
    folder = "cachefs:/pictures"
    gone = 0
    for each one in CreateObject("roFileSystem").GetDirectoryListing(folder)
        if mine[folder + "/" + one] = invalid
            if DeleteFile(folder + "/" + one) then gone++
        end if
    end for
    print "pictures: no room - "; gone; " of other books thrown away"
    if gone = 0 then return false
    if CopyFile(from, name) then return true
    DeleteFile(name)
    return false
end function
