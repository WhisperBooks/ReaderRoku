' Finding the servers (Link-protocol 3 and 4.5): the announcements they send to UDP 47820
' every 2 s, and a look - every address of this network asked for /info on 47821, 32 at
' a time, with nothing of ours in the question.

sub init()
    m.top.functionName = "work"
end sub

' Hears and looks until the app ends.
sub work()
    m.port = CreateObject("roMessagePort")
    m.top.observeField("look", m.port)
    m.heard = {}
    m.asking = {}
    m.waiting = []
    m.total = 0
    m.looking = false
    m.hearing = false
    openEar()
    if m.top.look > 0 then beginLook()
    while true
        msg = Wait(100, m.port)
        kind = Type(msg)
        if kind = "roSGNodeEvent"
            beginLook()
        else if kind = "roUrlEvent"
            answered(msg)
        end if
        ' (looked at every turn: an event may say that something came, or not)
        if m.hearing then hear()
        if m.looking then goOn()
    end while
end sub

' The announcements' port taken.
sub openEar()
    m.ear = CreateObject("roDatagramSocket")
    if m.ear = invalid
        print "find: no UDP here"
        return
    end if
    m.ear.SetMessagePort(m.port)
    m.ear.SetReuseAddr(true)
    addr = CreateObject("roSocketAddress")
    addr.SetPort(47820)
    if m.ear.SetAddress(addr)
        m.ear.NotifyReadable(true)
        m.hearing = true
        print "find: listening for announcements"
    else
        print "find: the announcements' port could not be taken, status "; m.ear.Status()
    end if
end sub

' An announcement: whose, and where from (the datagram's word, not its own).
sub hear()
    for i = 1 to 20
        text = m.ear.ReceiveStr(1024)
        if text = invalid or text = "" then exit for
        from = m.ear.GetReceivedFromAddress()
        if Left(text, 1) = "{" and from <> invalid
            o = ParseJson(text)
            if Type(o) = "roAssociativeArray"
                info = infoOf(o)
                port = numberOf(o.port)
                if info <> invalid
                    host = from.GetAddress().Split(":")[0]
                    if port > 0 and port < 65536
                        say(info, host, Int(port), "heard")
                    else if o.bye <> invalid and m.heard[info.id] <> invalid and m.heard[info.id].StartsWith(host + ":")
                        print "find: "; shownName({ nick: info.nick, name: info.name, host: host }); " said goodbye"
                        m.heard.Delete(info.id)
                        m.top.found = { id: info.id, how: "bye" }
                    end if
                end if
            end if
        end if
    end for
end sub

' A server told of, once an address.
sub say(info as object, host as string, port as integer, how as string)
    where = host + ":" + port.ToStr()
    if how = "heard"
        if m.heard[info.id] <> invalid then return
        m.heard[info.id] = where
    end if
    server = { id: info.id, name: info.name, nick: info.nick, link: info.link, version: info.version, host: host, port: port, how: how }
    print "find: "; how; " - "; shownName(server); " at "; where; ", link "; info.link; " "; info.version
    m.top.found = server
end sub

' The addresses of this network put in line.
sub beginLook()
    if m.looking then return
    m.clock = CreateObject("roTimespan")
    m.waiting = []
    addrs = CreateObject("roDeviceInfo").GetIPAddrs()
    for each key in addrs
        ip = addrs[key]
        parts = ip.Split(".")
        if parts.Count() = 4 and parts[0] <> "127" and not ip.StartsWith("169.254.")
            net = parts[0] + "." + parts[1] + "." + parts[2] + "."
            for i = 1 to 254
                if net + i.ToStr() <> ip then m.waiting.Push(net + i.ToStr())
            end for
        end if
    end for
    m.total = m.waiting.Count()
    m.looking = true
    print "find: a look at "; m.total; " addresses"
end sub

' The look goes on: those too late given up, the next ones asked.
sub goOn()
    late = []
    for each key in m.asking
        if m.asking[key].clock.TotalMilliseconds() > 1500 then late.Push(key)
    end for
    for each key in late
        m.asking[key].t.AsyncCancel()
        m.asking.Delete(key)
    end for
    changed = late.Count() > 0
    while m.asking.Count() < 32 and m.waiting.Count() > 0
        host = m.waiting.Shift()
        t = CreateObject("roUrlTransfer")
        t.SetMessagePort(m.port)
        t.SetUrl("http://" + host + ":47821/info")
        if t.AsyncGetToString() then m.asking[t.GetIdentity().ToStr()] = { t: t, host: host, clock: CreateObject("roTimespan") }
        changed = true
    end while
    over = m.asking.Count() = 0 and m.waiting.Count() = 0
    if changed or over then m.top.progress = { done: m.total - m.waiting.Count() - m.asking.Count(), total: m.total, over: over }
    if over
        m.looking = false
        print "find: the look is over after "; m.clock.TotalMilliseconds(); " ms"
    end if
end sub

' An address answered, or refused.
sub answered(msg as object)
    key = msg.GetSourceIdentity().ToStr()
    asked = m.asking[key]
    if asked = invalid then return
    m.asking.Delete(key)
    if msg.GetResponseCode() <> 200 then return
    info = infoOf(jsonOf({ text: textOf(msg.GetString()) }))
    if info <> invalid then say(info, asked.host, 47821, "looked")
end sub
