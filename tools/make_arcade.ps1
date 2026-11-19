# Art and sound for Retro Weather's secret Arcade Mode (unlocked with the Konami Code):
#   images\px_*.png          pixel-art weather icons (made from the regular wx_*.png icons)
#   images\logo_arcade.png   chunky pixel "RETRO WEATHER" logo
#   images\header_arcade.png arcade-cabinet header
#   images\fx_scanlines.png  CRT scanlines, images\fx_vignette.png  darkened, "curved" screen edges
#   sounds\chip5-pixel-pressure.wav  original chiptune, "Pixel Pressure System" (140 BPM, A minor)
#   audio\powerup.wav        short original 8-bit power-up jingle
# Images are copied to shield\assets too. Run tools\make_videos.ps1 afterwards to wrap the song.
Add-Type -AssemblyName System.Drawing
$base = Split-Path $PSScriptRoot
$img = Join-Path $base 'RetroWeather\images'
$snd = Join-Path $base 'RetroWeather\sounds'
$aud = Join-Path $base 'RetroWeather\audio'
$shield = Join-Path $base 'shield\assets'

function C([string]$hex) { [System.Drawing.ColorTranslator]::FromHtml($hex) }

# ---------- pixel icons: shrink each icon to 20x20, flatten the colors, blow back up with hard edges ----------
foreach ($name in 'sun', 'moon', 'partly', 'partly_night', 'cloudy', 'fog', 'rain', 'snow', 'thunder') {
    $src = [System.Drawing.Image]::FromFile((Join-Path $img "wx_$name.png"))
    $small = New-Object System.Drawing.Bitmap 20, 20
    $g = [System.Drawing.Graphics]::FromImage($small)
    $g.InterpolationMode = 'HighQualityBicubic'
    $g.DrawImage($src, 0, 0, 20, 20)
    $g.Dispose(); $src.Dispose()
    for ($y = 0; $y -lt 20; $y++) {
        for ($x = 0; $x -lt 20; $x++) {
            $p = $small.GetPixel($x, $y)
            if ($p.A -lt 110) { $small.SetPixel($x, $y, [System.Drawing.Color]::Transparent); continue }
            # 4 levels per channel, like an old palette
            $q = { param($v) [int]([Math]::Round($v / 85.0) * 85) }
            $small.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, (& $q $p.R), (& $q $p.G), (& $q $p.B)))
        }
    }
    $big = New-Object System.Drawing.Bitmap 160, 160
    $g = [System.Drawing.Graphics]::FromImage($big)
    $g.InterpolationMode = 'NearestNeighbor'
    $g.PixelOffsetMode = 'Half'
    $g.DrawImage($small, 0, 0, 160, 160)
    $g.Dispose(); $small.Dispose()
    $big.Save((Join-Path $img "px_$name.png"), [System.Drawing.Imaging.ImageFormat]::Png); $big.Dispose()
}
'px_*.png'

# ---------- logo: tiny un-smoothed text, scaled up 8x, gold-to-orange with a black outline ----------
$tiny = New-Object System.Drawing.Bitmap 140, 18
$g = [System.Drawing.Graphics]::FromImage($tiny)
$g.TextRenderingHint = 'SingleBitPerPixelGridFit'
$font = New-Object System.Drawing.Font 'Arial Black', 10, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString('RETRO WEATHER', $font, [System.Drawing.Brushes]::White, 1, 1)
$g.Dispose()
# Trim to the text, then outline it
$minX = 999; $maxX = 0; $minY = 999; $maxY = 0
for ($y = 0; $y -lt 18; $y++) { for ($x = 0; $x -lt 140; $x++) { if ($tiny.GetPixel($x, $y).A -gt 0) { $minX = [Math]::Min($minX, $x); $maxX = [Math]::Max($maxX, $x); $minY = [Math]::Min($minY, $y); $maxY = [Math]::Max($maxY, $y) } } }
$w = $maxX - $minX + 3; $h = $maxY - $minY + 3
$px = New-Object System.Drawing.Bitmap $w, $h
for ($y = 0; $y -lt $h; $y++) {
    for ($x = 0; $x -lt $w; $x++) {
        $sx = $x + $minX - 1; $sy = $y + $minY - 1
        $on = ($sx -ge 0 -and $sy -ge 0 -and $sx -lt 140 -and $sy -lt 18 -and $tiny.GetPixel($sx, $sy).A -gt 0)
        if ($on) {
            # Gold on top, orange at the bottom
            $t = ($y - 1) / [Math]::Max(1, $h - 3)
            $px.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, 255, [int](232 - 120 * $t), [int](80 - 60 * $t)))
        } else {
            $edge = $false
            foreach ($d in @(@(-1, 0), @(1, 0), @(0, -1), @(0, 1))) {
                $ex = $sx + $d[0]; $ey = $sy + $d[1]
                if ($ex -ge 0 -and $ey -ge 0 -and $ex -lt 140 -and $ey -lt 18 -and $tiny.GetPixel($ex, $ey).A -gt 0) { $edge = $true }
            }
            if ($edge) { $px.SetPixel($x, $y, (C '#140010')) }
        }
    }
}
$tiny.Dispose()
$scale = 8
$logo = New-Object System.Drawing.Bitmap ($w * $scale), ($h * $scale)
$g = [System.Drawing.Graphics]::FromImage($logo)
$g.InterpolationMode = 'NearestNeighbor'; $g.PixelOffsetMode = 'Half'
$g.DrawImage($px, 0, 0, $w * $scale, $h * $scale)
$g.Dispose(); $px.Dispose()
$logo.Save((Join-Path $img 'logo_arcade.png'), [System.Drawing.Imaging.ImageFormat]::Png)
"logo_arcade.png $($logo.Width)x$($logo.Height)"
$logo.Dispose()

# ---------- arcade header: near-black to deep purple, neon pink rule ----------
$bmp = New-Object System.Drawing.Bitmap 1920, 150
$g = [System.Drawing.Graphics]::FromImage($bmp)
$rect = New-Object System.Drawing.Rectangle 0, 0, 1920, 150
$brush = New-Object System.Drawing.Drawing2D.LinearGradientBrush $rect, (C '#05000f'), (C '#3a0068'), 0.0
$g.FillRectangle($brush, $rect)
# A faint pixel grid, like a cabinet marquee
$pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(28, 255, 80, 220)), 1
for ($x = 0; $x -lt 1920; $x += 12) { $g.DrawLine($pen, $x, 0, $x, 145) }
for ($y = 0; $y -lt 145; $y += 12) { $g.DrawLine($pen, 0, $y, 1920, $y) }
$g.FillRectangle((New-Object System.Drawing.SolidBrush (C '#ff2bd6')), 0, 145, 1920, 5)
$g.Dispose()
$bmp.Save((Join-Path $img 'header_arcade.png'), [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
'header_arcade.png'

# ---------- CRT scanlines (every 4 px) and a vignette for the curved-glass look ----------
$bmp = New-Object System.Drawing.Bitmap 1920, 1080
$g = [System.Drawing.Graphics]::FromImage($bmp)
$line = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(70, 0, 0, 0))
for ($y = 0; $y -lt 1080; $y += 4) { $g.FillRectangle($line, 0, $y + 2, 1920, 2) }
$g.Dispose()
$bmp.Save((Join-Path $img 'fx_scanlines.png'), [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
$bmp = New-Object System.Drawing.Bitmap 480, 270
$g = [System.Drawing.Graphics]::FromImage($bmp)
$path = New-Object System.Drawing.Drawing2D.GraphicsPath
$path.AddEllipse(-90, -60, 660, 390)
$pb = New-Object System.Drawing.Drawing2D.PathGradientBrush $path
$pb.CenterColor = [System.Drawing.Color]::FromArgb(0, 0, 0, 0)
$pb.SurroundColors = [System.Drawing.Color[]]@([System.Drawing.Color]::FromArgb(150, 0, 0, 0))
$pb.FocusScales = New-Object System.Drawing.PointF 0.72, 0.6
$g.Clear([System.Drawing.Color]::FromArgb(150, 0, 0, 0))
# Replace (not blend) so the middle really is clear
$g.CompositingMode = 'SourceCopy'
$g.FillPath($pb, $path)
$g.Dispose()
$bmp.Save((Join-Path $img 'fx_vignette.png'), [System.Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
'fx_scanlines.png, fx_vignette.png'

# ---------- chiptune and jingle ----------
$src = @'
using System;
using System.IO;

public static class Chip
{
    const int SR = 22050;
    static Random rng = new Random(1986);
    static double Hz(int midi) { return 440.0 * Math.Pow(2, (midi - 69) / 12.0); }

    // Pulse wave with a short decay, like an old sound chip's square channel
    static void Square(float[] b, double t0, double dur, int midi, double vel, double duty)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)(dur * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double ph = (f * t) % 1.0;
            double env = (0.75 + 0.25 * Math.Exp(-t / 0.08)) * Math.Min(1, (n - i) / (0.006 * SR));
            b[s0 + i] += (float)(vel * env * (ph < duty ? 1 : -1));
        }
    }

    // Stepped triangle bass
    static void Tri(float[] b, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)(dur * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double ph = (f * i / SR) % 1.0;
            double v = ph < 0.5 ? 4 * ph - 1 : 3 - 4 * ph;
            v = Math.Round(v * 8) / 8;   // 4-bit steps
            b[s0 + i] += (float)(vel * v * Math.Min(1, (n - i) / (0.004 * SR)));
        }
    }

    // Noise channel: kick (low, pitched), snare and hi-hat
    static void Drum(float[] b, double t0, string kind, double vel)
    {
        int s0 = (int)(t0 * SR); double len = kind == "hat" ? 0.03 : kind == "snare" ? 0.12 : 0.14; int n = (int)(len * SR);
        double hold = 0; int every = kind == "hat" ? 1 : kind == "snare" ? 3 : 1; double ph = 0;
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Exp(-t / (len / 3));
            double v;
            if (kind == "kick") { ph += 2 * Math.PI * (55 + 140 * Math.Exp(-t / 0.02)) / SR; v = Math.Sin(ph) > 0 ? 1 : -1; }
            else { if (i % every == 0) hold = rng.NextDouble() * 2 - 1; v = hold; }
            b[s0 + i] += (float)(vel * env * v);
        }
    }

    static void Write(string path, float[] buf, double gain)
    {
        using (var w = new BinaryWriter(new FileStream(path, FileMode.Create)))
        {
            int dataLen = buf.Length * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + dataLen); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(dataLen);
            foreach (float v in buf) w.Write((short)Math.Round(Math.Max(-1, Math.Min(1, v * gain)) * 32767 * 0.9));
        }
    }

    // "Pixel Pressure System": 32 bars at 140 BPM in A minor (Am - F - C - G), sections A A B A
    public static void Song(string path)
    {
        double beat = 60.0 / 140, eighth = beat / 2, bar = 4 * beat;
        int[][] A = {
            new[] { 69, 72, 76, 72, 74, 72, 69, 0 }, new[] { 69, 72, 76, 79, 77, 76, 74, 72 },
            new[] { 72, 0, 72, 74, 76, 74, 72, 69 }, new[] { 65, 69, 72, 69, 72, 74, 76, 0 },
            new[] { 76, 0, 76, 79, 81, 79, 76, 72 }, new[] { 74, 76, 74, 72, 67, 0, 67, 0 },
            new[] { 71, 74, 79, 74, 71, 74, 79, 81 }, new[] { 79, 0, 77, 0, 74, 0, 71, 0 } };
        int[][] B = {
            new[] { 81, 0, 81, 79, 76, 0, 76, 74 }, new[] { 72, 74, 76, 79, 81, 84, 81, 0 },
            new[] { 77, 0, 77, 76, 74, 0, 72, 74 }, new[] { 76, 0, 72, 0, 69, 0, 72, 0 },
            new[] { 79, 0, 79, 81, 79, 76, 72, 76 }, new[] { 79, 81, 84, 81, 79, 76, 79, 0 },
            new[] { 83, 0, 81, 0, 79, 0, 78, 0 }, new[] { 79, 74, 71, 74, 79, 0, 0, 0 } };
        int[] roots = { 45, 45, 41, 41, 48, 48, 43, 43 };
        int[][][] form = { A, A, B, A };
        int bars = 32;
        var buf = new float[(int)((bars * bar + 1) * SR)];
        for (int k = 0; k < bars; k++)
        {
            double t = k * bar;
            int[] mel = form[k / 8][k % 8];
            bool lastA = k >= 24;
            for (int e = 0; e < 8; e++)
            {
                if (mel[e] > 0)
                {
                    // Hold through following rests
                    int len = 1; while (e + len < 8 && mel[e + len] == 0 && len < 2) len++;
                    Square(buf, t + e * eighth, len * eighth * 0.92, mel[e], 0.22, 0.25);
                    // Echo channel, an octave down and a sixteenth late, in the last section
                    if (lastA) Square(buf, t + e * eighth + eighth / 2, len * eighth * 0.8, mel[e] - 12, 0.08, 0.5);
                }
                int root = roots[k % 8];
                Tri(buf, t + e * eighth, eighth * 0.9, e % 2 == 0 ? root : root + 12, 0.32);
                Drum(buf, t + e * eighth, "hat", 0.06);
            }
            for (int q = 0; q < 4; q++) Drum(buf, t + q * beat, q % 2 == 0 ? "kick" : "snare", q % 2 == 0 ? 0.35 : 0.2);
            // Harmony arpeggio on the second square channel
            int[] chord = k % 8 < 2 ? new[] { 57, 60, 64 } : k % 8 < 4 ? new[] { 53, 57, 60 } : k % 8 < 6 ? new[] { 55, 60, 64 } : new[] { 55, 59, 62 };
            for (int s = 0; s < 16; s++) Square(buf, t + s * eighth / 2, eighth / 2 * 0.8, chord[s % 3] + 12, 0.05, 0.125);
        }
        Write(path, buf, 1.6);
    }

    // Rising power-up: quick arpeggio, then a held note with vibrato
    public static void Jingle(string path)
    {
        var buf = new float[(int)(1.0 * SR)];
        int[] notes = { 60, 64, 67, 72, 76, 79, 84 };
        for (int i = 0; i < notes.Length; i++) Square(buf, i * 0.055, 0.05, notes[i], 0.3, 0.25);
        double t0 = notes.Length * 0.055; int s0 = (int)(t0 * SR); int n = (int)(0.45 * SR);
        double f = Hz(88), ph = 0;
        for (int i = 0; i < n; i++)
        {
            double t = (double)i / SR;
            ph += f * (1 + 0.02 * Math.Sin(2 * Math.PI * 9 * t)) / SR;
            buf[s0 + i] += (float)(0.3 * Math.Exp(-t / 0.25) * ((ph % 1.0) < 0.25 ? 1 : -1));
        }
        Write(path, buf, 1.4);
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
[Chip]::Song((Join-Path $snd 'chip5-pixel-pressure.wav'))
[Chip]::Jingle((Join-Path $aud 'powerup.wav'))
'chip5-pixel-pressure.wav, powerup.wav'

Get-ChildItem $img -Include 'px_*.png', 'logo_arcade.png', 'header_arcade.png', 'fx_vignette.png' -File -Recurse | Copy-Item -Destination $shield -Force
Copy-Item (Join-Path $aud 'powerup.wav') $shield -Force
