# Draws the artwork for Retro Weather's seasonal themes, storm mode and weather backgrounds:
#   header_<theme>.png : 1920x150 header gradients (the normal header is header.png)
#   fx_rain.png        : falling-rain streaks, tiles vertically (animated by the apps)
#   fx_fog.png         : soft fog bank that drifts sideways
# Writes to RetroWeather\images and copies everything to shield\assets.
Add-Type -AssemblyName System.Drawing
$base = Split-Path $PSScriptRoot
$out = Join-Path $base 'RetroWeather\images'
$shield = Join-Path $base 'shield\assets'

function C([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

# Header gradient through any number of colors, with the same top highlight and gold rule as header.png
function Header([string]$name, [string[]]$colors, [string]$rule = '#ffc83c') {
    $w = 1920; $h = 150
    $bmp = New-Object System.Drawing.Bitmap $w, $h
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $rect = New-Object System.Drawing.Rectangle 0, 0, $w, $h
    $brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, (C $colors[0]), (C $colors[-1]), 0.0
    $blend = New-Object System.Drawing.Drawing2D.ColorBlend $colors.Count
    $blend.Colors = [System.Drawing.Color[]]($colors | ForEach-Object { C $_ })
    $blend.Positions = [single[]](0..($colors.Count - 1) | ForEach-Object { $_ / ($colors.Count - 1) })
    $brush.InterpolationColors = $blend
    $g.FillRectangle($brush, $rect)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(70, 255, 255, 255))), 0, 0, $w, 3)
    $g.FillRectangle((New-Object System.Drawing.SolidBrush (C $rule)), 0, $h - 5, $w, 5)
    $g.Dispose()
    $bmp.Save((Join-Path $out "header_$name.png"), [System.Drawing.Imaging.ImageFormat]::Png)
    $bmp.Dispose()
    "header_$name.png"
}

Header 'storm'     @('#b00000', '#6e0010', '#2a0010') '#ff3030'
Header 'xmas'      @('#b3121f', '#7a1a1a', '#0f5a2a', '#0a4220') '#ffd76a'
Header 'newyear'   @('#0b1a4a', '#1c1060', '#3a2a10') '#ffd700'
Header 'valentine' @('#d81b60', '#a0124a', '#5a0a36') '#ffc0d8'
Header 'mardigras' @('#5b1a8e', '#1f7a3a', '#b8860b') '#ffd700'
Header 'stpat'     @('#1f8a3a', '#0f6a2e', '#063d1c') '#ffd700'
Header 'july4'     @('#b22234', '#5a2a5a', '#1a2a7a', '#0a1a5a') '#ffffff'
Header 'halloween' @('#e06a00', '#8a3a10', '#3a1050', '#14051e') '#ff9a1a'
Header 'thanks'    @('#a0461e', '#7a3a14', '#4a2a10') '#e8b04a'
Header 'easter'    @('#9a6ac8', '#5a8ac8', '#3a9a8a') '#f4d86a'
Header 'memorial'  @('#1a2a5a', '#2a1a3a', '#101028') '#c8c8d0'
Header 'labor'     @('#2a4a7a', '#1a3050', '#0f1a30') '#f0a020'
Header 'veterans'  @('#3a4a2a', '#1a2a4a', '#5a1a1a') '#e8c860'

# Rain: thin slanted streaks on a transparent tile, 480x540
$bmp = New-Object System.Drawing.Bitmap 480, 540
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$rnd = New-Object System.Random 7
for ($i = 0; $i -lt 70; $i++) {
    $x = $rnd.Next(0, 480); $y = $rnd.Next(0, 540); $len = $rnd.Next(26, 52)
    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb($rnd.Next(70, 140), 200, 225, 255)), 2
    # Draw twice when the streak crosses the bottom edge, so the tile repeats seamlessly
    foreach ($dy in 0, -540) { $g.DrawLine($pen, $x, $y + $dy, $x - [int]($len * 0.18), $y + $dy + $len) }
    $pen.Dispose()
}
$g.Dispose()
$bmp.Save((Join-Path $out 'fx_rain.png'), [System.Drawing.Imaging.ImageFormat]::Png)
# Full-screen copy for the Roku, which can't tile images: 4 x 2 tiles, still seamless top to bottom
$full = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($full)
for ($x = 0; $x -lt 4; $x++) { for ($y = 0; $y -lt 2; $y++) { $g.DrawImage($bmp, $x * 480, $y * 540, 480, 540) } }
$g.Dispose()
$full.Save((Join-Path $out 'fx_rain_full.png'), [System.Drawing.Imaging.ImageFormat]::Png); $full.Dispose()
$bmp.Dispose()
'fx_rain.png, fx_rain_full.png'

# Fog: soft white blobs, 1920x360, faded at the edges
$bmp = New-Object System.Drawing.Bitmap 1920, 360
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$rnd = New-Object System.Random 3
for ($i = 0; $i -lt 26; $i++) {
    $w = $rnd.Next(380, 760); $h = $rnd.Next(120, 220)
    $x = $rnd.Next(-200, 1720); $y = $rnd.Next(40, 240) - $h / 2
    $path = New-Object System.Drawing.Drawing2D.GraphicsPath
    $path.AddEllipse([single]$x, [single]$y, [single]$w, [single]$h)
    $pb = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
    $pb.CenterColor = [System.Drawing.Color]::FromArgb(70, 230, 235, 245)
    $pb.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 230, 235, 245))
    $g.FillPath($pb, $path)
    $pb.Dispose(); $path.Dispose()
}
$g.Dispose()
# Saved at half size (it's soft anyway); the apps stretch it back to 1920 wide
$half = New-Object System.Drawing.Bitmap $bmp, 960, 180
$half.Save((Join-Path $out 'fx_fog.png'), [System.Drawing.Imaging.ImageFormat]::Png); $half.Dispose(); $bmp.Dispose()
'fx_fog.png'

# Clouds: a band of puffy clouds, 1920x320, that tiles side to side so it can drift forever.
# White with soft edges and a brighter top; the apps tint it gray for overcast and dark for rain and storms.
$bmp = New-Object System.Drawing.Bitmap 1920, 320
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$rnd = New-Object System.Random 11
for ($c = 0; $c -lt 9; $c++) {
    $cx = $c * 213 + $rnd.Next(-40, 40); $cy = $rnd.Next(110, 200); $span = $rnd.Next(220, 380)
    for ($i = 0; $i -lt 14; $i++) {
        $r = $rnd.Next(50, 110); $px = $cx + $rnd.Next(-$span / 2, $span / 2); $py = $cy + $rnd.Next(-40, 30) - ($r - 50) / 2
        foreach ($dx in -1920, 0, 1920) {   # also draw across the seam so the band tiles
            $path = New-Object System.Drawing.Drawing2D.GraphicsPath
            $path.AddEllipse([single]($px + $dx - $r), [single]($py - $r * 0.8), [single]($r * 2), [single]($r * 1.6))
            $pb = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
            $pb.CenterPoint = New-Object System.Drawing.PointF ([single]($px + $dx)), ([single]($py - $r * 0.35))
            $pb.CenterColor = [System.Drawing.Color]::FromArgb(150, 255, 255, 255)
            $pb.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(0, 214, 220, 232))
            $g.FillPath($pb, $path)
            $pb.Dispose(); $path.Dispose()
        }
    }
}
$g.Dispose()
$half = New-Object System.Drawing.Bitmap $bmp, 960, 160
$half.Save((Join-Path $out 'fx_clouds.png'), [System.Drawing.Imaging.ImageFormat]::Png); $half.Dispose(); $bmp.Dispose()
'fx_clouds.png'

# The Android app tiles fx_rain.png itself, so it doesn't need the full-screen copy
Get-ChildItem $out -Include 'header_*.png', 'fx_*.png' -Exclude 'fx_rain_full.png' -File -Recurse | Copy-Item -Destination $shield -Force
