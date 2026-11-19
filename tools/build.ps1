# Builds both Roku packages from RetroWeather\ and copies them to Downloads:
#   Launcher.zip      - launcher with Retro Weather built in
#   RetroWeather.zip  - Retro Weather on its own (files in standalone\ replace or add to the shared ones)
# Only one of them can be installed on the TV at a time.
$base = Split-Path $PSScriptRoot
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem

function Build-Zip($zipPath, $files) {
    $fs = [System.IO.File]::Open($zipPath, 'Create')
    $archive = New-Object System.IO.Compression.ZipArchive($fs, [System.IO.Compression.ZipArchiveMode]::Create)
    foreach ($name in ($files.Keys | Sort-Object)) {
        [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, $files[$name], $name) | Out-Null
    }
    $archive.Dispose(); $fs.Dispose()
    Copy-Item $zipPath (Join-Path $env:USERPROFILE ('Downloads\' + (Split-Path $zipPath -Leaf))) -Force
    "{0}: {1} files, {2:N1} MB" -f (Split-Path $zipPath -Leaf), $files.Count, ((Get-Item $zipPath).Length / 1MB)
}

function Collect($root) {
    $map = @{}
    Get-ChildItem $root -Recurse -File | ForEach-Object { $map[$_.FullName.Substring($root.Length + 1).Replace('\', '/')] = $_.FullName }
    # The WAV masters stay out of the packages; the app plays video/*.mp4 (tools/make_videos.ps1)
    foreach ($k in @($map.Keys)) { if ($k -like 'sounds/*') { $map.Remove($k) } }
    $map
}

$shared = Join-Path $base 'RetroWeather'
Build-Zip (Join-Path $base 'Launcher.zip') (Collect $shared)

$weather = Collect $shared
foreach ($k in @($weather.Keys)) { if ($k -match '^components/Launcher|^images/(launcher_|app_)') { $weather.Remove($k) } }
$overlay = Collect (Join-Path $base 'standalone')
foreach ($k in $overlay.Keys) { $weather[$k] = $overlay[$k] }
Build-Zip (Join-Path $base 'RetroWeather.zip') $weather
