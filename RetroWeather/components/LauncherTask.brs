' Opens another installed app through the system app manager. (The TV's
' remote-control service refuses requests from apps on the TV itself.)
sub launchApp()
    ok = CreateObject("roAppManager").LaunchApp(m.top.appId, "", {})
    if ok = true then m.top.status = "ok" else m.top.status = "failed"
    if ok <> true then print "[Launcher] could not open app "; m.top.appId
end sub
