' The link as a reader speaks it (Epubunum's notes/Link-protocol.md 6a and 12, and
' Link-libraries.md: link 3), as ReaderTizen's Link.ts. For task threads only: a
' roUrlTransfer is not to be had on the render thread.
'
' NEVER LOGGED: a token, a pairing's code, a /slice address (it holds a proof).

' A text made one line of at most 80 characters: what a server says of itself.
function tidy(text as dynamic) as string
    if text = invalid then return ""
    if GetInterface(text, "ifString") = invalid then return ""
    out = ""
    for each c in text.Split("")
        if Asc(c) < 32 or Asc(c) = 127 then c = " "
        out += c
        if Len(out) >= 80 then exit for
    end for
    return out.Trim()
end function

' Why something failed, without an address in it.
function safeWhy(text as dynamic) as string
    why = tidy(text)
    at = Instr(1, LCase(why), "http://")
    if at > 0 then why = Left(why, at - 1) + "(an address)"
    return why
end function

' Whether a text is an id as the link has them: a UUID, lower case.
function isId(text as dynamic) as boolean
    if text = invalid then return false
    if GetInterface(text, "ifString") = invalid then return false
    return CreateObject("roRegex", "^[0-9a-f]{8}(-[0-9a-f]{4}){3}-[0-9a-f]{12}$", "").IsMatch(text)
end function

' Whether a text is so many hex digits.
function isHex(text as dynamic, least as integer, most as integer) as boolean
    if text = invalid then return false
    if GetInterface(text, "ifString") = invalid then return false
    if Len(text) < least or Len(text) > most then return false
    return CreateObject("roRegex", "^[0-9a-fA-F]+$", "").IsMatch(text)
end function

' HMAC-SHA256 of a text (its UTF-8 bytes) under a key's characters, in hex.
function hmacHex(key as string, text as string) as string
    k = CreateObject("roByteArray")
    k.FromAsciiString(key)
    mac = CreateObject("roHMAC")
    if mac.Setup("sha256", k) <> 0 then return ""
    b = CreateObject("roByteArray")
    b.FromAsciiString(text)
    made = mac.Process(b)
    if made = invalid then return ""
    return LCase(made.ToHexString())
end function

' 32 hex digits nobody can guess.
function newNonce() as string
    return LCase(CreateObject("roDeviceInfo").GetRandomUUID().Replace("-", ""))
end function

' A value made safe for a query: letters, digits and -._~ kept, each other byte %XX.
function encode(text as string) as string
    b = CreateObject("roByteArray")
    b.FromAsciiString(text)
    out = ""
    one = CreateObject("roByteArray")
    for each v in b
        if (v >= 48 and v <= 57) or (v >= 65 and v <= 90) or (v >= 97 and v <= 122) or v = 45 or v = 46 or v = 95 or v = 126
            out += Chr(v)
        else
            one.Clear()
            one.Push(v)
            out += "%" + UCase(one.ToHexString())
        end if
    end for
    return out
end function

' What a /slice address's proof signs (Link-libraries 7).
function sliceText(session as string, library as string, path as string, offset as string, length as string) as string
    return "link3 slice " + session + " " + library + " " + path + " " + offset + " " + length
end function

' The hashes against Link-libraries 7's vector; "" = right.
function linkTest() as string
    made = hmacHex("0123456789abcdef0123456789abcdef", sliceText("00112233445566778899aabbccddeeff", "3f2a90c4-5d1e-4b7a-9c36-0a1b2c3d4e5f", "Harry Potter/Book 1.epub", "4096", "1000000"))
    if made = "a3760e77e88466e8910a6354e446d290abd9d4469d661a872055e77689d45d25" then return ""
    return "the link's /slice vector is not right"
end function

' One request, waited for. toFile: the body into that file (a long list of books); bytes: it
' stays there, and is no text.
' Gives { status (0 = no answer), text, why }.
function http(method as string, url as string, headers as object, timeoutMs as integer, toFile = "" as string, bytes = false as boolean) as object
    port = CreateObject("roMessagePort")
    t = CreateObject("roUrlTransfer")
    t.SetMessagePort(port)
    t.SetUrl(url)
    t.RetainBodyOnError(true)
    for each name in headers
        t.AddHeader(name, headers[name])
    end for
    if method = "POST"
        begun = t.AsyncPostFromString("")
    else if toFile <> ""
        DeleteFile(toFile)
        begun = t.AsyncGetToFile(toFile)
    else
        begun = t.AsyncGetToString()
    end if
    if not begun then return { status: 0, text: "", why: "it could not be asked" }
    msg = Wait(timeoutMs, port)
    if Type(msg) <> "roUrlEvent"
        t.AsyncCancel()
        return { status: 0, text: "", why: "no answer in " + Int(timeoutMs / 1000).ToStr() + " s" }
    end if
    status = msg.GetResponseCode()
    if status <= 0 then return { status: 0, text: "", why: safeWhy(msg.GetFailureReason()) }
    if bytes and status = 200 then return { status: status, text: "", why: "" }
    text = msg.GetString()
    ' (another status leaves no file: a 401 after ten minutes said "file open for read failed")
    if toFile <> "" and status = 200
        text = ReadAsciiFile(toFile)
        DeleteFile(toFile)
    end if
    if text = invalid then text = ""
    return { status: status, text: text, why: "" }
end function

' An answer's JSON object, an empty one when it is none.
function jsonOf(answer as object) as object
    if Left(answer.text.Trim(), 1) <> "{" then return {}
    o = ParseJson(answer.text)
    if Type(o) <> "roAssociativeArray" then return {}
    return o
end function

' Why a call did not work, in the server's words when it gave some.
function failure(answer as object) as string
    if answer.status = 0 then return "no answer (" + answer.why + ")"
    said = tidy(jsonOf(answer).error)
    if said <> "" then said += " "
    return said + "(HTTP " + answer.status.ToStr() + ")"
end function

' A number a server or an announcement gives, 0 when it is none.
function numberOf(value as dynamic) as longinteger
    if value = invalid then return 0
    if GetInterface(value, "ifInt") = invalid and GetInterface(value, "ifLongInt") = invalid and GetInterface(value, "ifFloat") = invalid and GetInterface(value, "ifDouble") = invalid then return 0
    n& = value
    return n&
end function

' A text a server gives, "" when it is none.
function textOf(value as dynamic) as string
    if value = invalid then return ""
    if GetInterface(value, "ifString") = invalid then return ""
    return value
end function

' An /info answer or an announcement, checked: a BookManager with an id, or invalid.
function infoOf(o as object) as object
    id = LCase(textOf(o.id))
    if textOf(o.app) <> "BookManager" or not isId(id) then return invalid
    link = numberOf(o.link)
    if link < 1 then link = 1
    info = { id: id, link: Int(link), name: tidy(o.name), nick: tidy(o.nick), version: Left(tidy(o.version), 20), proof: LCase(textOf(o.proof)), session: "", paired: false }
    if Type(o.paired) = "roBoolean" or Type(o.paired) = "Boolean" then info.paired = o.paired
    if isHex(o.session, 16, 64) then info.session = LCase(o.session)
    return info
end function

' A server's name as a reader shows it: its nick, else its name without "BookManager on ".
function shownName(server as object) as string
    if server.nick <> "" then return server.nick
    if server.name <> "" then return server.name.Replace("BookManager on ", "")
    return server.host
end function
