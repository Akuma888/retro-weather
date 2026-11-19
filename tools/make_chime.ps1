# Synthesizes Retro Weather's alert attention chime: an original three-note
# bell figure (C6 - G5 - E6), about 2 seconds, 22.05 kHz mono 16-bit.
param([string]$Out = (Join-Path $PSScriptRoot '..\RetroWeather\audio\chime.wav'))

$src = @'
using System;
using System.IO;
public static class Chime
{
    public static void Render(string path)
    {
        const int SR = 22050;
        double[] notes = { 1046.5, 783.99, 1318.5 };
        double[] starts = { 0.0, 0.32, 0.64 };
        var buf = new double[(int)(2.2 * SR)];
        for (int n = 0; n < notes.Length; n++)
        {
            int s0 = (int)(starts[n] * SR);
            for (int i = 0; s0 + i < buf.Length; i++)
            {
                double t = (double)i / SR, f = notes[n];
                double env = Math.Min(1, t / 0.003) * Math.Exp(-t / 0.55);
                // bell: fundamental plus slightly inharmonic overtones
                double v = Math.Sin(2 * Math.PI * f * t) + 0.45 * Math.Sin(2 * Math.PI * f * 2.01 * t) * Math.Exp(-t / 0.25)
                         + 0.2 * Math.Sin(2 * Math.PI * f * 3.03 * t) * Math.Exp(-t / 0.12);
                buf[s0 + i] += env * v;
            }
        }
        double peak = 0; foreach (double v in buf) peak = Math.Max(peak, Math.Abs(v));
        using (var w = new BinaryWriter(new FileStream(path, FileMode.Create)))
        {
            int len = buf.Length * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + len); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(len);
            for (int i = 0; i < buf.Length; i++)
            {
                double fade = Math.Min(1, (buf.Length - i) / (0.05 * SR));
                w.Write((short)(buf[i] / peak * 0.85 * fade * 32767));
            }
        }
    }
}
'@
Add-Type -TypeDefinition $src -Language CSharp
$full = [IO.Path]::GetFullPath($Out)
New-Item -ItemType Directory -Force (Split-Path $full) | Out-Null
[Chime]::Render($full)
"wrote $full ($((Get-Item $full).Length) bytes)"
