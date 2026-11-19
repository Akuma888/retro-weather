# Wraps the jazz loops in small MP4 videos (black picture + AAC audio) using the
# video encoder built into Windows. Retro Weather plays these in a hidden video player:
# Roku never starts the screensaver while video is playing.
#   music1-5.mp4 : the songs, for the Roku (RetroWeather\video)
#   music1-5.m4a : the same songs as plain audio, for the Shield and phone apps (shield\assets)
#   silence.mp4  : silent black video, used when the music is off
param(
    [string]$SoundDir = (Join-Path $PSScriptRoot '..\RetroWeather\sounds'),
    [string]$OutDir = (Join-Path $PSScriptRoot '..\RetroWeather\video'),
    [int]$Loops = 2
)

Add-Type -AssemblyName System.Runtime.WindowsRuntime
Add-Type -AssemblyName System.Drawing
$null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Storage.StorageFolder, Windows.Storage, ContentType = WindowsRuntime]
$null = [Windows.Media.Editing.MediaComposition, Windows.Media.Editing, ContentType = WindowsRuntime]
$null = [Windows.Media.MediaProperties.MediaEncodingProfile, Windows.Media.MediaProperties, ContentType = WindowsRuntime]

$asTask = [System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object { $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 }
function Await($op, [Type]$result) {
    $m = $asTask | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' }
    $t = $m.MakeGenericMethod($result).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result
}
function AwaitProgress($op, [Type]$result, [Type]$progress) {
    $m = $asTask | Where-Object { $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperationWithProgress`2' }
    $t = $m.MakeGenericMethod($result, $progress).Invoke($null, @($op)); $t.Wait(-1) | Out-Null; $t.Result
}

$OutDir = [IO.Path]::GetFullPath($OutDir); $SoundDir = [IO.Path]::GetFullPath($SoundDir)
New-Item -ItemType Directory -Force $OutDir | Out-Null
$folder = Await ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($OutDir)) ([Windows.Storage.StorageFolder])

# A black frame for the picture track
$blackPath = Join-Path $env:TEMP 'rw_black.png'
$bmp = New-Object System.Drawing.Bitmap 320, 180; $g = [System.Drawing.Graphics]::FromImage($bmp); $g.Clear([System.Drawing.Color]::Black); $g.Dispose()
$bmp.Save($blackPath, [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
$black = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($blackPath)) ([Windows.Storage.StorageFile])

function Profile() {
    # The picture is only there so the Roku treats it as video (and never starts the screensaver):
    # a tiny black frame, once a second, at the lowest bitrate. The audio is 80 kbps mono AAC.
    $p = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateMp4([Windows.Media.MediaProperties.VideoEncodingQuality]::Qvga)
    $p.Video.Width = 64; $p.Video.Height = 48; $p.Video.Bitrate = 8000
    $p.Video.FrameRate.Numerator = 1; $p.Video.FrameRate.Denominator = 1
    $p.Audio = [Windows.Media.MediaProperties.AudioEncodingProperties]::CreateAac(44100, 1, 80000)
    $p
}

# Audio only, for the Android apps (they keep the screen on by themselves)
function AudioProfile() {
    $p = [Windows.Media.MediaProperties.MediaEncodingProfile]::CreateM4a([Windows.Media.MediaProperties.AudioEncodingQuality]::Medium)
    $p.Audio = [Windows.Media.MediaProperties.AudioEncodingProperties]::CreateAac(44100, 1, 80000)
    $p
}

function Render($name, [TimeSpan]$length, $audioFile, [int]$repeats, $outFolder = $folder, $profileFn = 'Profile') {
    $comp = New-Object Windows.Media.Editing.MediaComposition
    $clip = Await ([Windows.Media.Editing.MediaClip]::CreateFromImageFileAsync($black, $length)) ([Windows.Media.Editing.MediaClip])
    # WinRT lists only expose Add through the .NET collection interface in PowerShell 5.1
    [System.Collections.Generic.ICollection[Windows.Media.Editing.MediaClip]].GetMethod('Add').Invoke($comp.Clips, @($clip)) | Out-Null
    if ($audioFile) {
        for ($i = 0; $i -lt $repeats; $i++) {
            $track = Await ([Windows.Media.Editing.BackgroundAudioTrack]::CreateFromFileAsync($audioFile)) ([Windows.Media.Editing.BackgroundAudioTrack])
            $track.Delay = [TimeSpan]::FromTicks($track.OriginalDuration.Ticks * $i)
            [System.Collections.Generic.ICollection[Windows.Media.Editing.BackgroundAudioTrack]].GetMethod('Add').Invoke($comp.BackgroundAudioTracks, @($track)) | Out-Null
        }
    }
    $out = Await ($outFolder.CreateFileAsync($name, [Windows.Storage.CreationCollisionOption]::ReplaceExisting)) ([Windows.Storage.StorageFile])
    $r = AwaitProgress ($comp.RenderToFileAsync($out, [Windows.Media.Editing.MediaTrimmingPreference]::Precise, (& $profileFn))) ([Windows.Media.Transcoding.TranscodeFailureReason]) ([double])
    "{0}: {1}, {2:N1} min, {3:N0} KB" -f $name, $r, $length.TotalMinutes, ((Get-Item $out.Path).Length / 1KB)
}

# All songs are the owner's full-length tracks, played once per turn.
# (The three generated jazz loops were retired in Launcher 2.6.1; their files are in sounds\retired.
#  To use a short loop again, add it here with loops = $Loops.)
$songs = @(
    @{ src = 'song1-overnight-forecast-1996.m4a'; out = 'music1.mp4'; loops = 1 },
    @{ src = 'song2-slight-showers-1994.m4a'; out = 'music2.mp4'; loops = 1 },
    @{ src = 'song3-radar-room.m4a'; out = 'music3.mp4'; loops = 1 },
    @{ src = 'song4-the-room-behind-the-radar-room.m4a'; out = 'music4.mp4'; loops = 1 },
    # Arcade Mode's chiptune (tools/make_arcade.ps1), a 55-second loop played twice
    @{ src = 'chip5-pixel-pressure.wav'; out = 'music5.mp4'; loops = 2 }
)
$AndroidDir = [IO.Path]::GetFullPath((Join-Path $PSScriptRoot '..\shield\assets'))
$androidFolder = Await ([Windows.Storage.StorageFolder]::GetFolderFromPathAsync($AndroidDir)) ([Windows.Storage.StorageFolder])
foreach ($s in $songs) {
    $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync((Join-Path $SoundDir $s.src))) ([Windows.Storage.StorageFile])
    $probe = Await ([Windows.Media.Editing.BackgroundAudioTrack]::CreateFromFileAsync($file)) ([Windows.Media.Editing.BackgroundAudioTrack])
    $len = [TimeSpan]::FromTicks($probe.OriginalDuration.Ticks * $s.loops)
    # Roku: video wrapper; Shield and phone: plain audio (musicN.m4a in shield\assets)
    Render $s.out $len $file $s.loops
    Render ($s.out -replace '\.mp4$', '.m4a') $len $file $s.loops $androidFolder 'AudioProfile'
}
Render 'silence.mp4' ([TimeSpan]::FromSeconds(20)) $null 0
