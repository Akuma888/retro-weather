sub Main()
    showScene("WeatherApp")
end sub

' Lets Retro Weather be picked as the TV's screensaver (silent)
sub RunScreenSaver()
    showScene("ScreensaverScene")
end sub

sub showScene(sceneName as string)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    screen.CreateScene(sceneName)
    screen.show()
    while true
        msg = wait(0, port)
        if type(msg) = "roSGScreenEvent"
            if msg.isScreenClosed() then return
        end if
    end while
end sub
