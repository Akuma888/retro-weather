sub init()
    print "[Screensaver] scene init"
    m.top.backgroundColor = "0x0A1450FF"
    m.top.backgroundUri = ""
    weather = m.top.createChild("WeatherScreen")
    weather.quiet = true
    print "[Screensaver] weather screen created"
end sub
