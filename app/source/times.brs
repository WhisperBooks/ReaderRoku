' A SMIL clock value in ms ("1:02:03.5", "3.5s", "3500ms", "1.5min", "0.05h", "3.5").
function smilMs(text as string) as integer
    if Instr(1, text, ":") > 0
        total# = 0
        for each part in text.Split(":")
            total# = total# * 60 + Val(part)
        end for
        return Int(total# * 1000 + 0.5)
    end if
    v# = Val(text)
    if Right(text, 2) = "ms" then return Int(v# + 0.5)
    if Right(text, 3) = "min" then return Int(v# * 60000 + 0.5)
    if Right(text, 1) = "h" then return Int(v# * 3600000 + 0.5)
    return Int(v# * 1000 + 0.5)
end function
