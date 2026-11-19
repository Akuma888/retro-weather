sub init()
    m.top.functionName = "speak"
end sub

' Uses roTextToSpeech when the TV provides it, otherwise the Audio Guide voice
' (which only speaks if Audio Guide is turned on in the TV's accessibility settings).
' Neither tells us reliably when it is done, so we wait about as long as the text takes to say.
sub speak()
    text = m.top.text
    tts = CreateObject("roTextToSpeech")
    if tts <> invalid
        m.top.engine = "roTextToSpeech"
        tts.Say(text)
    else
        guide = CreateObject("roAudioGuide")
        if guide <> invalid
            m.top.engine = "roAudioGuide"
            guide.Say(text, true, false)
        else
            m.top.engine = "none"
        end if
    end if
    ' About 12 characters a second, plus a moment at the end
    if m.top.engine <> "none" then sleep(Len(text) * 85 + 1000)
    m.top.done = true
end sub
