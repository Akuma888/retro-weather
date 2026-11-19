sub Main()
    showScene("Launcher")
end sub

' Picking this app as the TV's screensaver shows Retro Weather directly, without music
sub RunScreenSaver()
    print "[Screensaver] RunScreenSaver started"
    showScene("ScreensaverScene")
end sub

sub showScene(sceneName as string)
    screen = CreateObject("roSGScreen")
    port = CreateObject("roMessagePort")
    screen.setMessagePort(port)
    screen.CreateScene(sceneName)
    screen.show()
    print "[Main] showing "; sceneName
    while true
        msg = wait(0, port)
        if type(msg) = "roSGScreenEvent"
            if msg.isScreenClosed() then return
        end if
    end while
end sub
