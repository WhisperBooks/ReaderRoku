' An audiobook of many .mp3 files, put together by their names alone: ReaderTizen's Folders.ts,
' its rules word for word. Those of one folder that begin with a number ("01 - Arrakis.mp3"),
' else those alike but for their numbers ("Dune 01.mp3"), else those that begin alike up to a
' number written as a chapter's is ("Clown Town [01] - Opening Credits.mp3"), unless one of them is as
' long as a book. In the library's own folder, above all others, only the second.
' The book is its first file, known by that file's path, with all of them in `parts`.

' What the names are looked at with.
function folderRules() as object
    return {
        disc: CreateObject("roRegex", "^(dis[ck]|cd|part)?[ ._-]*\d+$|^(mp3|audio)$", "i")
        leading: CreateObject("roRegex", "^(\d{1,3}(?!\d)|0\d+)", "")
        numbered: CreateObject("roRegex", "^(\D*[^\d\s\[(])[ _.-]*([\[(]\d+[\])]|0\d+)", "")
        digits: CreateObject("roRegex", "\d+", "")
        digit: CreateObject("roRegex", "^\d", "")
        tail: CreateObject("roRegex", "[\s\d.-]+$", "")
    }
end function

' The last name of a path.
function fileOf(path as string) as string
    parts = path.Split("/")
    return parts[parts.Count() - 1]
end function

' A book's name from its path: the file's without its ending, a "_" a blank.
function bookWords(path as string) as string
    parts = path.Split("/")
    name = parts[parts.Count() - 1]
    dot = 0
    for i = Len(name) to 2 step -1
        if Mid(name, i, 1) = "."
            dot = i
            exit for
        end if
    end for
    if dot > 0 then name = Left(name, dot - 1)
    return tidy(name.Replace("_", " "))
end function

' A name to put in order by: small letters, each number written with twelve digits (2 before 10).
function orderOf(name as string) as string
    out = ""
    number = ""
    low = LCase(name)
    for i = 1 to Len(low) + 1
        c = Mid(low, i, 1)
        if c >= "0" and c <= "9" and c <> ""
            number += c
        else
            if number <> "" then out += Right("000000000000" + number, 12)
            number = ""
            out += c
        end if
    end for
    return out
end function

' The .mp3 files of one library as books: { path, size, total, title, parts, alone }. parts: [{ path,
' size }] in their order, invalid for one that is a book by itself; alone: it lies beside others
' that are not one book with it, and goes by its own title.
function joinParts(files as object) as object
    rule = folderRules()
    begins = {}
    beside = {}
    for each file in files
        file.name = fileOf(file.path)
        file.folder = LCase(Left(file.path, Len(file.path) - Len(file.name)))
        file.inside = file.folder.Replace("/", "") <> ""
        if beside[file.folder] = invalid then beside[file.folder] = 0
        beside[file.folder]++
        file.front = ""
        if file.inside and not rule.digit.IsMatch(file.name)
            found = rule.numbered.Match(file.name)
            if found.Count() > 1
                file.front = file.folder + "|" + LCase(found[1])
                if begins[file.front] = invalid then begins[file.front] = true
                ' (larger than any chapter: over an hour at 128 kbit/s)
                if file.size > 83886080 then begins[file.front] = false
            end if
        end if
    end for
    groups = {}
    for each file in files
        bare = LCase(file.name)
        alike = rule.digits.ReplaceAll(Left(bare, Len(bare) - 4).Replace(" ", ""), "#")
        file.group = ""
        if file.front <> "" and begins[file.front] = true
            file.group = file.front + "|[#"
        else if file.inside and rule.leading.IsMatch(file.name)
            file.group = file.folder + "|#"
        else if Instr(1, alike, "#") > 0 and alike <> "#"
            file.group = file.folder + "|" + alike
        end if
        if file.group <> ""
            if groups[file.group] = invalid then groups[file.group] = []
            groups[file.group].Push(file)
        end if
    end for
    books = []
    for each file in files
        many = invalid
        if file.group <> "" then many = groups[file.group]
        if many = invalid
            books.Push(oneFile(file, beside))
        else if many.Count() < 2
            books.Push(oneFile(file, beside))
        else if many[0].path = file.path
            books.Push(manyFiles(many, rule))
        end if
    end for
    return books
end function

' A file that is a book by itself.
function oneFile(file as object, beside as object) as object
    return { path: file.path, size: file.size, total: file.size, title: bookWords(file.path), parts: invalid, alone: file.inside and beside[file.folder] > 1 }
end function

' The files that are one book.
function manyFiles(many as object, rule as object) as object
    sorted = []
    for each file in many
        sorted.Push({ by: orderOf(file.name), path: file.path, size: file.size })
    end for
    sorted.SortBy("by")
    parts = []
    total& = 0
    for each file in sorted
        parts.Push({ path: file.path, size: file.size })
        total& = total& + file.size
    end for
    first = parts[0]
    ' its folder's name; the one above a "Disc 1"
    folders = []
    for each name in first.path.Split("/")
        if name <> "" then folders.Push(name)
    end for
    folders.Pop()
    while folders.Count() > 1
        if not rule.disc.IsMatch(folders[folders.Count() - 1]) then exit while
        folders.Pop()
    end while
    title = bookWords(first.path)
    if folders.Count() > 0
        title = tidy(folders[folders.Count() - 1].Replace("_", " "))
    else
        short = rule.tail.Replace(title, "")
        if short <> "" then title = short
    end if
    return { path: first.path, size: first.size, total: total&, title: title, parts: parts, alone: false }
end function

' The parts' own names, without the number in front, the words all begin with, and what all have
' in front of a " - "; "" for each where they say no more than a number.
function partNames(parts as object) as object
    front = CreateObject("roRegex", "^\D*", "")
    number = CreateObject("roRegex", "^[\d .)\]-]+", "")
    blank = CreateObject("roRegex", "[\d\s]+", "")
    names = []
    for each part in parts
        names.Push(bookWords(part.path))
    end for
    same = front.Match(names[0])[0]
    if same <> ""
        for each name in names
            if Len(name) <= Len(same) or front.Match(name)[0] <> same then same = ""
        end for
    end if
    alike = true
    first = invalid
    for i = 0 to names.Count() - 1
        names[i] = number.Replace(Mid(names[i], Len(same) + 1), "").Trim()
        plain = blank.ReplaceAll(LCase(names[i]), "")
        if first = invalid then first = plain
        if plain <> first then alike = false
    end for
    if alike
        for i = 0 to names.Count() - 1
            names[i] = ""
        end for
        return names
    end if
    while true
        at = Instr(1, names[0], " - ")
        if at < 2 then return names
        same = Left(names[0], at + 2)
        for each name in names
            if Len(name) <= Len(same) or Left(name, Len(same)) <> same then return names
        end for
        for i = 0 to names.Count() - 1
            names[i] = Mid(names[i], Len(same) + 1).Trim()
        end for
    end while
    return names
end function
