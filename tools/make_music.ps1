# Synthesizes "Gulf Breeze Forecast", an original smooth-jazz loop for Retro Weather.
# Output: RetroWeather\sounds\jazz1.wav (22.05 kHz, mono, 16-bit, seamless 16-bar loop)
param([string]$Out = (Join-Path $PSScriptRoot '..\RetroWeather\sounds\jazz1.wav'))

$src = @'
using System;
using System.Collections.Generic;
using System.IO;

public static class JazzSynth
{
    const int SR = 22050;
    const double BPM = 88;
    static double Beat { get { return 60.0 / BPM; } }
    static Random rng = new Random(1995);

    static double Hz(int midi) { return 440.0 * Math.Pow(2, (midi - 69) / 12.0); }

    // ---- composition: 16 bars, 4/4, in F major ----
    // Each bar: list of (chord tones for keys, bass root, startBeat, lengthBeats)
    class Chord { public int[] Keys; public int Root; public double Start, Len; public Chord(int[] k, int r, double s, double l) { Keys = k; Root = r; Start = s; Len = l; } }

    static List<Chord>[] Progression()
    {
        var bars = new List<Chord>[16];
        int[] Fmaj9 = { 57, 60, 64, 67 }, Em7 = { 55, 59, 62 }, A13 = { 55, 61, 66 }, Dm9 = { 53, 57, 60, 64 };
        int[] Cm9 = { 51, 55, 58, 62 }, F13 = { 51, 57, 62 }, Bbmaj9 = { 57, 60, 62, 65 }, Am7 = { 55, 60, 64 };
        int[] D9 = { 54, 60, 64 }, Gm9 = { 58, 62, 65, 69 }, C13 = { 58, 64, 69 };
        for (int half = 0; half < 2; half++)
        {
            int o = half * 8;
            bars[o + 0] = new List<Chord> { new Chord(Fmaj9, 41, 0, 4) };
            bars[o + 1] = new List<Chord> { new Chord(Em7, 40, 0, 2), new Chord(A13, 45, 2, 2) };
            bars[o + 2] = new List<Chord> { new Chord(Dm9, 38, 0, 4) };
            bars[o + 3] = new List<Chord> { new Chord(Cm9, 36, 0, 2), new Chord(F13, 41, 2, 2) };
            bars[o + 4] = new List<Chord> { new Chord(Bbmaj9, 34, 0, 4) };
            bars[o + 5] = new List<Chord> { new Chord(Am7, 45, 0, 2), new Chord(D9, 38, 2, 2) };
            bars[o + 6] = new List<Chord> { new Chord(Gm9, 43, 0, 4) };
            bars[o + 7] = new List<Chord> { new Chord(C13, 36, 0, 4) };
        }
        return bars;
    }

    // Lead melody: bar, startBeat, lengthBeats, midi
    static double[,] Melody = {
        {0,1,.5,69},{0,1.5,.5,72},{0,2,1.5,76},{0,3.5,.5,74},
        {1,0,1,74},{1,1,1,71},{1,2,1,73},{1,3,.5,76},{1,3.5,.5,79},
        {2,0,2,77},{2,2,.5,76},{2,2.5,.5,74},{2,3,1,72},
        {3,0,1,75},{3,1,.5,74},{3,1.5,.5,70},{3,2,1.5,69},{3,3.5,.5,72},
        {4,0,1.5,74},{4,1.5,.5,77},{4,2,1,81},{4,3,1,79},
        {5,0,1.5,76},{5,1.5,.5,72},{5,2,1,78},{5,3,.5,76},{5,3.5,.5,74},
        {6,0,1,74},{6,1,.5,77},{6,1.5,.5,81},{6,2,2,79},
        {7,0,1,76},{7,1,.5,74},{7,1.5,.5,70},{7,2.5,.5,67},{7,3,1,76},
        {8,0,1.5,77},{8,1.5,.5,76},{8,2,1,72},{8,3,1,69},
        {9,0,.5,71},{9,.5,.5,74},{9,1,1,76},{9,2,1,79},{9,3,1,76},
        {10,0,.5,77},{10,.5,1.5,81},{10,2,.5,79},{10,2.5,.5,77},{10,3,1,76},
        {11,0,1,79},{11,1,1,75},{11,2,.5,74},{11,2.5,.5,72},{11,3,1,69},
        {12,.5,.5,77},{12,1,.5,74},{12,1.5,.5,72},{12,2,1.5,69},{12,3.5,.5,72},
        {13,0,1,76},{13,1,1,79},{13,2,1.5,78},{13,3.5,.5,81},
        {14,0,1.5,82},{14,1.5,.5,81},{14,2,1,77},{14,3,1,74},
        {15,0,2,76},{15,3,.5,72},{15,3.5,.5,74}
    };

    // ---- instruments ----
    static void AddEP(float[] buf, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 1.2) * SR);
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.004) * Math.Exp(-t / 1.4);
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.08);
            double idx = 0.25 + 1.6 * Math.Exp(-t / 0.18);
            double mod = Math.Sin(2 * Math.PI * f * t);
            double tine = 0.08 * Math.Exp(-t / 0.05) * Math.Sin(2 * Math.PI * f * 7.1 * t);
            double trem = 1 + 0.12 * Math.Sin(2 * Math.PI * 4.6 * t);
            buf[s0 + i] += (float)(vel * env * trem * (Math.Sin(2 * Math.PI * f * t + idx * mod) + tine));
        }
    }

    static void AddBass(float[] buf, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.15) * SR);
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.012) * Math.Exp(-t / 1.6);
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.04);
            double glide = 1 - 0.02 * Math.Exp(-t / 0.03);   // fretless-style scoop into the note
            double ph = 2 * Math.PI * f * glide * t;
            double v = Math.Sin(ph) + 0.35 * Math.Sin(2 * ph) + 0.12 * Math.Sin(3 * ph);
            buf[s0 + i] += (float)(vel * env * Math.Tanh(1.4 * v) * 0.8);
        }
    }

    static void AddLead(float[] buf, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.25) * SR);
        double[] amps = { 1, .5, .32, .2, .12, .07, .04 };
        double phase = 0;
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.05) * (0.85 + 0.15 * Math.Exp(-t / 0.3));
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.07);
            double vib = 1 + 0.0045 * Math.Min(1, Math.Max(0, (t - 0.18) / 0.3)) * Math.Sin(2 * Math.PI * 5.2 * t);
            phase += 2 * Math.PI * f * vib / SR;
            double v = 0;
            for (int h = 0; h < amps.Length; h++) v += amps[h] * Math.Sin((h + 1) * phase);
            double breath = 0.03 * (rng.NextDouble() * 2 - 1) * Math.Exp(-t / 0.08);
            buf[s0 + i] += (float)(vel * env * (v * 0.45 + breath));
        }
    }

    static void AddPad(float[] buf, double t0, double dur, int midi, double vel)
    {
        double f = Hz(midi); int s0 = (int)(t0 * SR); int n = (int)((dur + 0.5) * SR);
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double env = Math.Min(1, t / 0.45);
            if (t > dur) env *= Math.Exp(-(t - dur) / 0.18);
            double v = 0;
            foreach (double d in new[] { 0.997, 1.0, 1.004 })
                v += Math.Sin(2 * Math.PI * f * d * t) + 0.3 * Math.Sin(4 * Math.PI * f * d * t);
            buf[s0 + i] += (float)(vel * env * v / 3);
        }
    }

    static void AddKick(float[] buf, double t0, double vel)
    {
        int s0 = (int)(t0 * SR); int n = (int)(0.3 * SR); double ph = 0;
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double f = 45 + 70 * Math.Exp(-t / 0.035);
            ph += 2 * Math.PI * f / SR;
            buf[s0 + i] += (float)(vel * Math.Exp(-t / 0.16) * Math.Sin(ph));
        }
    }

    static void AddNoise(float[] buf, double t0, double decay, double hp, double vel)
    {
        int s0 = (int)(t0 * SR); int n = (int)(decay * 6 * SR); double prev = 0, y = 0;
        for (int i = 0; i < n && s0 + i < buf.Length; i++)
        {
            double t = (double)i / SR;
            double x = rng.NextDouble() * 2 - 1;
            y = hp * (y + x - prev); prev = x;     // one-pole high-pass
            buf[s0 + i] += (float)(vel * Math.Exp(-t / decay) * y);
        }
    }

    // ---- simple Schroeder reverb ----
    static float[] Reverb(float[] dry, double mix)
    {
        int[] combs = { 557, 593, 641, 677 }; int[] aps = { 278, 111 };
        var wet = new float[dry.Length];
        foreach (int d in combs)
        {
            var line = new float[d]; int p = 0; float lp = 0;
            for (int i = 0; i < dry.Length; i++)
            {
                float o = line[p];
                lp = o * 0.7f + lp * 0.3f;
                line[p] = dry[i] + lp * 0.8f;
                wet[i] += o; p = (p + 1) % d;
            }
        }
        foreach (int d in aps)
        {
            var line = new float[d]; int p = 0;
            for (int i = 0; i < wet.Length; i++)
            {
                float b = line[p]; float x = wet[i];
                line[p] = x + b * 0.5f; wet[i] = b - x * 0.5f; p = (p + 1) % d;
            }
        }
        var outp = new float[dry.Length];
        for (int i = 0; i < dry.Length; i++) outp[i] = (float)(dry[i] + mix * wet[i] * 0.25);
        return outp;
    }

    public static void Render(string path)
    {
        double bar = 4 * Beat;
        int loopLen = (int)Math.Round(16 * bar * SR);
        // Render two passes; keep the second so tails from the first carry over = seamless loop
        var buf = new float[loopLen * 2 + SR * 2];
        var prog = Progression();
        double swing = 0.12 * Beat;

        for (int pass = 0; pass < 2; pass++)
        {
            double offs = pass * 16 * bar;
            for (int b = 0; b < 16; b++)
            {
                double bt = offs + b * bar;
                var chords = prog[b];
                // Keys comping and pad
                foreach (var c in chords)
                {
                    double cs = bt + c.Start * Beat;
                    foreach (int k in c.Keys)
                    {
                        AddEP(buf, cs, Math.Min(1.5, c.Len) * Beat, k, 0.05);
                        AddPad(buf, cs, c.Len * Beat, k - 12, 0.018);
                    }
                    if (c.Len >= 4)
                        foreach (int k in c.Keys) AddEP(buf, cs + 2.5 * Beat, 1.2 * Beat, k, 0.04);
                }
                // Bass: root, pickup, fifth or second root, chromatic approach to the next bar
                var nextRoot = prog[(b + 1) % 16][0].Root;
                if (chords.Count == 1)
                {
                    int r = chords[0].Root;
                    AddBass(buf, bt, 1.4 * Beat, r, 0.32);
                    AddBass(buf, bt + 1.5 * Beat, 0.45 * Beat, r + 12, 0.22);
                    AddBass(buf, bt + 2.5 * Beat, 0.9 * Beat, r + 7, 0.28);
                }
                else
                {
                    AddBass(buf, bt, 1.4 * Beat, chords[0].Root, 0.32);
                    AddBass(buf, bt + 1.5 * Beat, 0.45 * Beat, chords[0].Root + 7, 0.22);
                    AddBass(buf, bt + 2 * Beat, 1.4 * Beat, chords[1].Root, 0.3);
                }
                AddBass(buf, bt + 3.5 * Beat, 0.45 * Beat, nextRoot + (nextRoot % 2 == 0 ? 1 : -1), 0.22);
                // Drums: soft kick, brushed snare on 2 and 4, lightly swung hats
                AddKick(buf, bt, 0.5);
                AddKick(buf, bt + 2.5 * Beat, 0.38);
                AddNoise(buf, bt + 1 * Beat, 0.07, 0.6, 0.12);
                AddNoise(buf, bt + 3 * Beat, 0.07, 0.6, 0.12);
                for (int e = 0; e < 8; e++)
                {
                    double ht = bt + e * 0.5 * Beat + (e % 2 == 1 ? swing : 0);
                    AddNoise(buf, ht, e % 2 == 0 ? 0.03 : 0.018, 0.92, e % 2 == 0 ? 0.07 : 0.045);
                }
            }
            for (int i = 0; i < Melody.GetLength(0); i++)
            {
                double st = offs + Melody[i, 0] * bar + Melody[i, 1] * Beat;
                AddLead(buf, st, Melody[i, 2] * Beat * 0.95, (int)Melody[i, 3], 0.16);
            }
        }

        var wetBuf = Reverb(buf, 0.9);
        var loop = new float[loopLen];
        Array.Copy(wetBuf, loopLen, loop, 0, loopLen);

        float peak = 0; foreach (float v in loop) peak = Math.Max(peak, Math.Abs(v));
        double gain = 0.5 / peak;
        using (var fs = new FileStream(path, FileMode.Create))
        using (var w = new BinaryWriter(fs))
        {
            int dataLen = loopLen * 2;
            w.Write("RIFF".ToCharArray()); w.Write(36 + dataLen); w.Write("WAVE".ToCharArray());
            w.Write("fmt ".ToCharArray()); w.Write(16); w.Write((short)1); w.Write((short)1);
            w.Write(SR); w.Write(SR * 2); w.Write((short)2); w.Write((short)16);
            w.Write("data".ToCharArray()); w.Write(dataLen);
            foreach (float v in loop) w.Write((short)Math.Round(Math.Tanh(v * gain * 1.2) / 1.2 * 32767 * 0.95));
        }
    }
}
'@

Add-Type -TypeDefinition $src -Language CSharp
New-Item -ItemType Directory -Force (Split-Path $Out) | Out-Null
$sw = [Diagnostics.Stopwatch]::StartNew()
[JazzSynth]::Render([IO.Path]::GetFullPath($Out))
"wrote $Out ($((Get-Item $Out).Length) bytes) in $([int]$sw.Elapsed.TotalSeconds)s"
