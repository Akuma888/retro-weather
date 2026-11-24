sub init()
    m.top.functionName = "resolve"
end sub

' The first File1= line of the playlist, or "" if it can't be read
sub resolve()
    xfer = CreateObject("roUrlTransfer")
    port = CreateObject("roMessagePort")
    xfer.SetMessagePort(port)
    xfer.SetUrl(m.top.pls)
    xfer.AddHeader("User-Agent", "RetroWeatherRoku/1.1 (personal TV app)")
    if LCase(Left(m.top.pls, 5)) = "https"
        xfer.SetCertificatesFile("common:/certs/ca-bundle.crt")
        xfer.InitClientCertificates()
    end if
    stream = ""
    if xfer.AsyncGetToString()
        msg = wait(15000, port)
        if type(msg) = "roUrlEvent" and msg.GetResponseCode() = 200
            for each line in msg.GetString().Split(Chr(10))
                line = line.Trim()
                if stream = "" and LCase(Left(line, 6)) = "file1=" then stream = Mid(line, 7)
            end for
        else if type(msg) <> "roUrlEvent"
            xfer.AsyncCancel()
        end if
    end if
    m.top.stream = stream
end sub
