# Builds Retro Weather for Android without Android Studio and installs it over ADB.
#   powershell -ExecutionPolicy Bypass -File tools\build_shield.ps1 [-Variant shield|phone] [-NoInstall]
#   shield: Android TV app for the NVIDIA Shield, fixed to Milton, FL (shield\AndroidManifest.xml)
#   phone:  phone app that follows the device's location (phone\AndroidManifest.xml)
# Both use the same Java (shield\src), resources (shield\res) and web app (shield\assets).
# Needs, in the parent folder's tools-android\: jdk-17*, sdk\build-tools\34.0.0, sdk\platforms\android-34
# Output: shield\build\RetroWeather-Shield.apk or phone\build\RetroWeather-Phone.apk (also copied to Downloads)
# Signing: signing.local.ps1 in the parent folder (not in git) sets $KeystorePath and $KeystorePass.
param(
    [ValidateSet('shield', 'phone')] [string]$Variant = 'shield',
    [switch]$NoInstall,
    [string]$Device = ''
)
$ErrorActionPreference = 'Stop'
$base = Split-Path $PSScriptRoot
$app = Join-Path $base 'shield'
$toolchain = if ($env:PS_TOOLCHAIN) { $env:PS_TOOLCHAIN } else { Split-Path $base }   # folder with tools-android\, platform-tools\, signing.local.ps1
$signing = Join-Path $toolchain 'signing.local.ps1'
if (-not (Test-Path $signing)) { throw ('Missing ' + $signing + ' (it sets $KeystorePath and $KeystorePass; see README.md)') }
. $signing
$variants = @{
    shield = @{ Manifest = "$app\AndroidManifest.xml"; Out = "$app\build"; Apk = 'RetroWeather-Shield.apk'; MinSdk = '21'; TargetSdk = '30'; Device = '192.168.1.148:5555' }
    phone  = @{ Manifest = "$base\phone\AndroidManifest.xml"; Out = "$base\phone\build"; Apk = 'RetroWeather-Phone.apk'; MinSdk = '23'; TargetSdk = '34'; Device = '' }
}
$v = $variants[$Variant]
$out = $v.Out
$jdk = (Get-ChildItem (Join-Path $toolchain 'tools-android') -Directory | Where-Object { $_.Name -like 'jdk-17*' } | Select-Object -First 1).FullName
$bt = Join-Path $toolchain 'tools-android\sdk\build-tools\34.0.0'
$androidJar = Join-Path $toolchain 'tools-android\sdk\platforms\android-34\android.jar'
$adb = Join-Path $toolchain 'platform-tools\adb.exe'
$env:JAVA_HOME = $jdk
$env:PATH = "$jdk\bin;$env:PATH"

# Arguments go in as a plain list: splatting $args can glue "-flag" and its value together
function Run([string]$exe, [string[]]$argList) {
    & $exe $argList
    if ($LASTEXITCODE -ne 0) { throw "$([IO.Path]::GetFileName($exe)) failed ($LASTEXITCODE)" }
}

if (Test-Path $out) { Remove-Item $out -Recurse -Force -Confirm:$false }
New-Item -ItemType Directory -Force "$out\classes" | Out-Null

# 1. Resources (banner, icon) and manifest, with the web app as assets; media stays uncompressed
Run "$bt\aapt2.exe" @('compile', '--dir', "$app\res", '-o', "$out\res.zip")
Run "$bt\aapt2.exe" @('link', '-o', "$out\base.apk", '-I', $androidJar, '--manifest', $v.Manifest, '-A', "$app\assets",
    '--min-sdk-version', $v.MinSdk, '--target-sdk-version', $v.TargetSdk, '-0', 'mp4', '-0', 'm4a', '-0', 'wav', '-0', 'png', "$out\res.zip")

# 2. Java -> bytecode -> dex
$sources = @(Get-ChildItem "$app\src" -Recurse -Filter *.java | ForEach-Object { $_.FullName })
Run "$jdk\bin\javac.exe" (@('-encoding', 'UTF-8', '-source', '1.8', '-target', '1.8', '-bootclasspath', $androidJar, '-nowarn', '-d', "$out\classes") + $sources)
$classes = @(Get-ChildItem "$out\classes" -Recurse -Filter *.class | ForEach-Object { $_.FullName })
Run "$bt\d8.bat" (@('--lib', $androidJar, '--min-api', $v.MinSdk, '--output', $out) + $classes)

# 3. Add the dex to the package, align, sign
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
$zip = [System.IO.Compression.ZipFile]::Open("$out\base.apk", 'Update')
[System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, "$out\classes.dex", 'classes.dex') | Out-Null
$zip.Dispose()
Run "$bt\zipalign.exe" @('-p', '-f', '4', "$out\base.apk", "$out\aligned.apk")
$apk = Join-Path $out $v.Apk
Run "$bt\apksigner.bat" @('sign', '--ks', $KeystorePath, '--ks-pass', "pass:$KeystorePass", '--key-pass', "pass:$KeystorePass", '--out', $apk, "$out\aligned.apk")
Run "$bt\apksigner.bat" @('verify', $apk)
Copy-Item $apk (Join-Path $env:USERPROFILE ('Downloads\' + $v.Apk)) -Force
"built {0} ({1:N1} MB)" -f $apk, ((Get-Item $apk).Length / 1MB)

# 4. Install over ADB. The phone's wireless-debugging port changes, so find it on the network.
if (-not $NoInstall) {
    if (-not $Device) { $Device = $v.Device }
    if (-not $Device) {
        $svc = & $adb mdns services | Select-String '_adb-tls-connect\._tcp\s+(\S+:\d+)'
        if (-not $svc) { throw 'No phone with Wireless debugging found on the network. Turn it on, or use -NoInstall.' }
        $Device = $svc.Matches[0].Groups[1].Value
    }
    & $adb connect $Device | Out-Null
    Run $adb @('-s', $Device, 'install', '-r', $apk)
}
