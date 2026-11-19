# Synthesizes two more original jazz loops for Retro Weather:
#   jazz2.wav  "Pensacola Pier"  - bossa nova, 96 BPM, Eb major
#   jazz3.wav  "Midnight Radar"  - late-night ballad, 72 BPM, D minor
# (Song 1, "Gulf Breeze Forecast", comes from make_music.ps1.)
# Output: 22.05 kHz mono 16-bit, 16 bars, seamless loops.
param([string]$OutDir = (Join-Path $PSScriptRoot '..\RetroWeather\sounds'))

$src = @'
using System;
using System.Collections.Generic;
using System.IO;

public static class JazzSongs
{
    const int SR = 22050;
    static Random rng = new Random(2026);
    static double Hz(int midi) { return 440.0 * Math.Pow(2, (midi - 69) / 12.0); }

    public class Chord { public int[] Keys; public int Root; public Chord(int r, params int[] k) { Root = r; Keys = k; } }

    // ---------------- instruments ----------------
    static void EP(float[] b, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 1.2) * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.004) * Math.Exp(-t / 1.6);
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.1);
            double idx = 0.2 + 1.3 * Math.Exp(-t / 0.2);
            double trem = 1 + 0.12 * Math.Sin(2 * Math.PI * 4.2 * t);
            b[s0 + i] += (float)(vel * env * trem * Math.Sin(2 * Math.PI * f * t + idx * Math.Sin(2 * Math.PI * f * t)));
        }
    }

    // Karplus-Strong plucked string (nylon guitar)
    static void Pluck(float[] b, double t0, int midi, double vel, double decay)
    {
        double f = Hz(midi); int period = (int)Math.Round(SR / f);
        var line = new double[period];
        for (int i = 0; i < period; i++) line[i] = rng.NextDouble() * 2 - 1;
        // soften the attack
        for (int pass = 0; pass < 2; pass++) for (int i = 1; i < period; i++) line[i] = 0.5 * (line[i] + line[i - 1]);
        int s0 = (int)(t0 * SR); int n = (int)(decay * SR); int p = 0;
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double cur = line[p]; double nxt = line[(p + 1) % period];
            line[p] = 0.4985 * (cur + nxt);
            b[s0 + i] += (float)(vel * cur * Math.Min(1, (n - i) / (0.05 * SR)));
            p = (p + 1) % period;
        }
    }

    static void Bass(float[] b, double t0, double dur, int midi, double vel, bool upright)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.12) * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.008) * Math.Exp(-t / (upright ? 0.9 : 1.4));
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.04);
            double ph = 2 * Math.PI * f * t;
            double thump = upright ? 0.5 * Math.Exp(-t / 0.03) : 0;
            double v = Math.Sin(ph) + (0.3 + thump) * Math.Sin(2 * ph) + 0.1 * Math.Sin(3 * ph);
            b[s0 + i] += (float)(vel * env * Math.Tanh(1.3 * v) * 0.8);
        }
    }

    // Lead voice; "flute" = soft and airy, "trumpet" = muted brass
    static void Lead(float[] b, double t0, double dur, int midi, double vel, string kind)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.3) * SR);
        double[] amps = kind == "flute" ? new double[] { 1, .25, .12, .05, .02 } : new double[] { 1, .75, .6, .45, .32, .22, .14, .09, .05 };
        double attack = kind == "flute" ? 0.07 : 0.05; double breathAmt = kind == "flute" ? 0.06 : 0.015;
        double phase = 0, lp = 0;
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / attack) * (0.9 + 0.1 * Math.Exp(-t / 0.4));
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.09);
            double vibDepth = 0.005 * Math.Min(1, Math.Max(0, (t - 0.25) / 0.4));
            phase += 2 * Math.PI * f * (1 + vibDepth * Math.Sin(2 * Math.PI * 5.0 * t)) / SR;
            double v = 0;
            for (int h = 0; h < amps.Length; h++) v += amps[h] * Math.Sin((h + 1) * phase);
            // brightness swells with the note (wah-like for the muted trumpet)
            double bright = kind == "trumpet" ? 0.25 + 0.35 * Math.Min(1, t / 0.15) : 0.6;
            lp += bright * (v - lp);
            double breath = breathAmt * (rng.NextDouble() * 2 - 1);
            b[s0 + i] += (float)(vel * env * (lp * 0.4 + breath));
        }
    }

    static void Pad(float[] b, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.6) * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.6);
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.25);
            double v = 0;
            foreach (double d in new[] { 0.996, 1.0, 1.005 }) v += Math.Sin(2 * Math.PI * f * d * t) + 0.25 * Math.Sin(4 * Math.PI * f * d * t);
            b[s0 + i] += (float)(vel * env * v / 3);
        }
    }

    static void Kick(float[] b, double t0, double vel)
    {
        int s0 = (int)(t0 * SR); int n = (int)(0.3 * SR); double ph = 0;
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            ph += 2 * Math.PI * (42 + 60 * Math.Exp(-t / 0.03)) / SR;
            b[s0 + i] += (float)(vel * Math.Exp(-t / 0.15) * Math.Sin(ph));
        }
    }

    // Filtered noise burst: shaker, hat, ride, brush
    static void Noise(float[] b, double t0, double attack, double decay, double hp, double vel)
    {
        int s0 = (int)(t0 * SR); int n = (int)((attack + decay * 6) * SR); double prev = 0, y = 0;
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double x = rng.NextDouble() * 2 - 1; y = hp * (y + x - prev); prev = x;
            double env = attack > 0 ? Math.Min(1, t / attack) : 1;
            env *= Math.Exp(-Math.Max(0, t - attack) / decay);
            b[s0 + i] += (float)(vel * env * y);
        }
    }

    // Rim click: short pitched knock
    static void Rim(float[] b, double t0, double vel)
    {
        int s0 = (int)(t0 * SR); int n = (int)(0.06 * SR);
        for (int i = 0; i < n && s0 + i < b.Length; i++)
        {
            double t = (double)i / SR;
            double v = Math.Sin(2 * Math.PI * 1650 * t) * 0.6 + Math.Sin(2 * Math.PI * 820 * t) * 0.4 + (rng.NextDouble() * 2 - 1) * 0.3;
            b[s0 + i] += (float)(vel * Math.Exp(-t / 0.012) * v);
        }
    }

    static float[] Reverb(float[] dry, double mix, double fb)
    {
        int[] combs = { 557, 593, 641, 677 }; int[] aps = { 278, 111 };
        var wet = new float[dry.Length];
        foreach (int d in combs)
        {
            var line = new float[d]; int p = 0; float lp = 0;
            for (int i = 0; i < dry.Length; i++)
            {
                float o = line[p]; lp = o * 0.65f + lp * 0.35f;
                line[p] = dry[i] + lp * (float)fb; wet[i] += o; p = (p + 1) % d;
            }
        }
        foreach (int d in aps)
        {
            var line = new float[d]; int p = 0;
            for (int i = 0; i < wet.Length; i++) { float bb = line[p]; float x = wet[i]; line[p] = x + bb * 0.5f; wet[i] = bb - x * 0.5f; p = (p + 1) % d; }
        }
        var o2 = new float[dry.Length];
        for (int i = 0; i < dry.Length; i++) o2[i] = (float)(dry[i] + mix * wet[i] * 0.25);
        return o2;
    }

    static void Write(string path, float[] loop)
    {
        // Match the loudness of song 1 (RMS about 0.09 full scale)
        double sum = 0; foreach (float v in loop) sum += v * v;
        double gain = 0.092 / Math.Sqrt(sum / loop.Length);
        using (var w = new BinaryWriter(new FileStream(path, FileMode.Create)))
        {
            int dataLen = loop.Length * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + dataLen); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(dataLen);
            foreach (float v in loop) w.Write((short)Math.Round(Math.Tanh(v * gain * 1.3) / 1.3 * 32767 * 0.95));
        }
    }

    delegate void BarFn(float[] b, double barStart, int bar, double beat);

    static float[] RenderLoop(double bpm, int bars, BarFn fill, double[,] melody, string leadKind, double leadVel, double revMix, double revFb)
    {
        double beat = 60.0 / bpm, bar = 4 * beat;
        int loopLen = (int)Math.Round(bars * bar * SR);
        var buf = new float[loopLen * 2 + SR * 3];
        for (int pass = 0; pass < 2; pass++)
        {
            double offs = pass * bars * bar;
            for (int k = 0; k < bars; k++) fill(buf, offs + k * bar, k, beat);
            for (int i = 0; i < melody.GetLength(0); i++)
                Lead(buf, offs + melody[i, 0] * bar + melody[i, 1] * beat, melody[i, 2] * beat * 0.95, (int)melody[i, 3], leadVel, leadKind);
        }
        var wet = Reverb(buf, revMix, revFb);
        var loop = new float[loopLen];
        Array.Copy(wet, loopLen, loop, 0, loopLen);   // second pass: tails from the first carry over
        return loop;
    }

    // ---------------- Song 2: "Pensacola Pier" (bossa nova) ----------------
    static Chord[] Song2Chords = {
        new Chord(39, 51,55,58,62), new Chord(39, 51,55,58,62), new Chord(41, 53,56,60,63), new Chord(34, 50,56,60),
        new Chord(43, 53,58,62),    new Chord(36, 52,58,62),    new Chord(41, 53,56,60,63), new Chord(34, 50,56,60),
        new Chord(44, 55,60,63),    new Chord(44, 53,59,63),    new Chord(43, 53,58,62),    new Chord(36, 52,58,61),
        new Chord(41, 53,56,60,63), new Chord(34, 50,56,60),    new Chord(39, 51,55,58,62), new Chord(34, 51,56,60)
    };
    static double[,] Song2Melody = {
        {0,0,1.5,79},{0,1.5,.5,77},{0,2,2,74},
        {1,0,1,75},{1,1,1,77},{1,2,1.5,79},{1,3.5,.5,82},
        {2,0,2,80},{2,2,.5,79},{2,2.5,.5,77},{2,3,1,75},
        {3,0,1.5,74},{3,1.5,.5,72},{3,2,2,70},
        {4,0,1.5,74},{4,1.5,.5,77},{4,2,1.5,82},{4,3.5,.5,79},
        {5,0,2,76},{5,2,1,79},{5,3,1,82},
        {6,0,1.5,84},{6,1.5,.5,82},{6,2,1,80},{6,3,1,77},
        {7,0,3,74},{7,3,.5,77},{7,3.5,.5,79},
        {8,0,2,79},{8,2,1,84},{8,3,1,82},
        {9,0,2,80},{9,2,1,77},{9,3,1,75},
        {10,0,1.5,77},{10,1.5,.5,74},{10,2,2,70},
        {11,0,1,73},{11,1,1,76},{11,2,1,79},{11,3,1,82},
        {12,0,2,80},{12,2,2,77},
        {13,0,1,74},{13,1,1,77},{13,2,1.5,80},{13,3.5,.5,79},
        {14,0,3,79},{14,3,1,75},
        {15,0,2,77},{15,2,2,72}
    };

    static void Song2Bar(float[] b, double t, int k, double beat)
    {
        var c = Song2Chords[k];
        // bossa bass: root (dotted quarter), fifth, fifth, root pickup
        Bass(b, t, 1.4 * beat, c.Root, 0.32, false);
        Bass(b, t + 1.5 * beat, 0.45 * beat, c.Root + 7, 0.24, false);
        Bass(b, t + 2 * beat, 1.4 * beat, c.Root + 7, 0.28, false);
        Bass(b, t + 3.5 * beat, 0.45 * beat, c.Root, 0.22, false);
        // nylon guitar comping, lightly strummed
        foreach (double hit in new[] { 0.5, 1.5, 2.5, 3.0 })
            for (int s = 0; s < c.Keys.Length; s++) Pluck(b, t + hit * beat + s * 0.012, c.Keys[s] + 12, 0.11, 1.0);
        foreach (int key in c.Keys) Pad(b, t, 4 * beat, key, 0.010);
        // drums: rim clave (alternating bars), soft kick, shaker eighths
        double[] rims = (k % 2 == 0) ? new[] { 0.0, 1.5, 3.0 } : new[] { 1.0, 2.5 };
        foreach (double r in rims) Rim(b, t + r * beat, 0.16);
        Kick(b, t, 0.42); Kick(b, t + 2 * beat, 0.32);
        for (int e = 0; e < 8; e++) Noise(b, t + e * 0.5 * beat, 0.01, e % 2 == 1 ? 0.025 : 0.015, 0.94, e % 2 == 1 ? 0.07 : 0.045);
    }

    // ---------------- Song 3: "Midnight Radar" (ballad) ----------------
    static Chord[] Song3Chords = {
        new Chord(38, 53,57,60,64), new Chord(34, 53,57,62),    new Chord(43, 53,57,58,62), new Chord(45, 55,60,65),
        new Chord(38, 53,57,60,64), new Chord(41, 52,57,60,64), new Chord(40, 50,55,58),    new Chord(45, 55,61,65),
        new Chord(34, 53,57,62),    new Chord(45, 55,60,64),    new Chord(43, 53,58,62),    new Chord(36, 52,58,62),
        new Chord(41, 52,57,60,64), new Chord(40, 50,55,58),    new Chord(45, 55,61,65),    new Chord(38, 53,57,60,64)
    };
    static double[,] Song3Melody = {
        {0,0,1,69},{0,1,1,72},{0,2,2,76},
        {1,0,1.5,74},{1,1.5,.5,72},{1,2,2,69},
        {2,0,1,70},{2,1,1,74},{2,2,1.5,77},{2,3.5,.5,76},
        {3,0,2,77},{3,2,1,72},{3,3,1,70},
        {4,0,3,69},{4,3,.5,72},{4,3.5,.5,74},
        {5,0,2,76},{5,2,1,79},{5,3,1,81},
        {6,0,1.5,79},{6,1.5,.5,77},{6,2,2,74},
        {7,0,2,73},{7,2,1,76},{7,3,1,79},
        {8,0,2,81},{8,2,1,77},{8,3,1,74},
        {9,0,1.5,76},{9,1.5,.5,74},{9,2,2,72},
        {10,0,1,70},{10,1,1,74},{10,2,1,77},{10,3,1,81},
        {11,0,2,82},{11,2,1,79},{11,3,1,76},
        {12,0,2,76},{12,2,2,72},
        {13,0,1,74},{13,1,1,77},{13,2,2,79},
        {14,0,1.5,77},{14,1.5,.5,76},{14,2,1,73},{14,3,1,76},
        {15,0,3.5,74}
    };

    static void Song3Bar(float[] b, double t, int k, double beat)
    {
        var c = Song3Chords[k];
        int next = Song3Chords[(k + 1) % 16].Root;
        // walking upright bass in quarters
        int[] walk = { c.Root, c.Root + 7, c.Root + 12, next + (next > c.Root ? -1 : 1) };
        for (int q = 0; q < 4; q++) Bass(b, t + q * beat, 0.9 * beat, walk[q], q == 0 ? 0.34 : 0.27, true);
        // sustained electric piano with a soft re-strike on beat 3, warm pad
        foreach (int key in c.Keys) { EP(b, t, 2.8 * beat, key, 0.045); EP(b, t + 2.5 * beat, 1.3 * beat, key, 0.025); Pad(b, t, 4 * beat, key, 0.02); }
        // brushes: sweep on 2 and 4, soft kick on 1, swung ride
        Kick(b, t, 0.3);
        Noise(b, t + 1 * beat - 0.12, 0.12, 0.09, 0.7, 0.05);
        Noise(b, t + 3 * beat - 0.12, 0.12, 0.09, 0.7, 0.05);
        double sw = 0.66;
        foreach (double r in new[] { 0.0, 1.0, 1 + sw, 2.0, 3.0, 3 + sw })
            Noise(b, t + r * beat, 0.002, 0.12, 0.97, (r % 1 == 0) ? 0.05 : 0.035);
    }

    public static void Render(string dir)
    {
        Write(Path.Combine(dir, "jazz2.wav"), RenderLoop(96, 16, Song2Bar, Song2Melody, "flute", 0.15, 0.7, 0.78));
        Write(Path.Combine(dir, "jazz3.wav"), RenderLoop(72, 16, Song3Bar, Song3Melody, "trumpet", 0.13, 1.1, 0.84));
    }
}
'@

Add-Type -TypeDefinition $src -Language CSharp
$dir = [IO.Path]::GetFullPath($OutDir)
New-Item -ItemType Directory -Force $dir | Out-Null
$sw = [Diagnostics.Stopwatch]::StartNew()
[JazzSongs]::Render($dir)
foreach ($f in 'jazz2.wav', 'jazz3.wav') { "wrote $f ($((Get-Item (Join-Path $dir $f)).Length) bytes)" }
"done in $([int]$sw.Elapsed.TotalSeconds)s"
