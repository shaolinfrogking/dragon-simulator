#!/usr/bin/env python3
"""Synthesises a rich orchestral-feeling triumphant victory fanfare OGG for Dragon Simulator v7."""
import os
import subprocess
import numpy as np
import wave

OUT_WAV = "/tmp/victory_fanfare.wav"
OUT_OGG = "/workspace/dragon-simulator/assets/audio/victory_fanfare.ogg"
SR = 44100
DUR = 11.5
N = int(SR * DUR)
t = np.linspace(0.0, DUR, N, endpoint=False)

def brass_note(freq, start, dur, amp=0.22):
    out = np.zeros(N, dtype=np.float64)
    i0 = int(start * SR)
    i1 = min(N, int((start + dur + 1.2) * SR))
    if i0 >= i1:
        return out
    lt = np.linspace(0.0, (i1 - i0) / SR, i1 - i0, endpoint=False)
    # Warm French horn / brass ensemble harmonic stack with subtle vibrato & detune
    vib = 1.0 + 0.003 * np.sin(2.0 * np.pi * 5.2 * lt)
    ph1 = 2.0 * np.pi * freq * np.cumsum(vib) / SR
    ph2 = 2.0 * np.pi * (freq * 1.0025) * np.cumsum(vib) / SR
    sig = (
        1.00 * np.sin(ph1) + 0.55 * np.sin(2 * ph1) + 0.30 * np.sin(3 * ph1) + 0.14 * np.sin(4 * ph1) +
        0.70 * np.sin(ph2) + 0.35 * np.sin(2 * ph2) + 0.18 * np.sin(3 * ph2)
    ) / 2.6
    atk = np.clip(lt / 0.08, 0.0, 1.0) ** 1.4
    rel = np.where(lt <= dur, 1.0, np.exp(-(lt - dur) * 2.8))
    env = atk * rel
    out[i0:i1] += sig * env * amp
    return out

def chime_note(freq, start, amp=0.14):
    out = np.zeros(N, dtype=np.float64)
    i0 = int(start * SR)
    i1 = min(N, int((start + 3.0) * SR))
    if i0 >= i1:
        return out
    lt = np.linspace(0.0, (i1 - i0) / SR, i1 - i0, endpoint=False)
    sig = np.sin(2 * np.pi * freq * lt) + 0.45 * np.sin(2 * np.pi * freq * 2.003 * lt) + 0.18 * np.sin(2 * np.pi * freq * 3.01 * lt)
    env = np.clip(lt / 0.008, 0.0, 1.0) * np.exp(-lt * 1.8)
    out[i0:i1] += sig * env * amp
    return out

def timpani_hit(freq, start, amp=0.32):
    out = np.zeros(N, dtype=np.float64)
    i0 = int(start * SR)
    i1 = min(N, int((start + 1.4) * SR))
    if i0 >= i1:
        return out
    lt = np.linspace(0.0, (i1 - i0) / SR, i1 - i0, endpoint=False)
    f_sweep = freq * (1.0 + 0.25 * np.exp(-lt * 22.0))
    ph = 2.0 * np.pi * np.cumsum(f_sweep) / SR
    sig = np.sin(ph) + 0.35 * np.sin(1.5 * ph) * np.exp(-lt * 5.0)
    env = np.clip(lt / 0.012, 0.0, 1.0) * np.exp(-lt * 3.2)
    out[i0:i1] += sig * env * amp
    return out

# Heroic D-major dragon triumph fanfare progression:
# Bar 1-2: D5 -> A4 -> D5 -> E5 -> F#5 (heroic horn call!)
# Bar 3-4: G5 -> F#5 -> E5 -> A5 (soaring climax!)
# Bar 5-7: Full triumphant D major majestic chord sustain + sparkling victory chimes
mix_l = np.zeros(N, dtype=np.float64)
mix_r = np.zeros(N, dtype=np.float64)

# Bass / low brass & timpani
bass_events = [
    (73.42, 0.0, 2.2, 0.26),   # D2
    (110.00, 2.2, 1.6, 0.25),  # A2
    (98.00, 3.8, 1.8, 0.26),   # G2
    (110.00, 5.6, 1.2, 0.26),  # A2
    (73.42, 6.8, 3.6, 0.30),   # D2 final triumph
]
for f, s, d, a in bass_events:
    n = brass_note(f, s, d, a) + brass_note(f * 2.0, s, d, a * 0.65)
    mix_l += n; mix_r += n

# Heroic melody & harmony brass
melody = [
    (293.66, 0.05, 0.45, 0.22), # D4
    (440.00, 0.50, 0.45, 0.24), # A4
    (587.33, 0.95, 1.15, 0.28), # D5
    (554.37, 2.20, 0.50, 0.22), # C#5
    (493.88, 2.70, 0.50, 0.22), # B4
    (440.00, 3.20, 0.55, 0.24), # A4
    (587.33, 3.80, 0.75, 0.26), # D5
    (659.25, 4.55, 0.95, 0.27), # E5
    (739.99, 5.60, 1.10, 0.29), # F#5
    (880.00, 6.80, 3.50, 0.30), # A5 soaring climax!
]
harmony = [
    (220.00, 0.95, 1.15, 0.16), (369.99, 0.95, 1.15, 0.18), # D major
    (329.63, 2.20, 1.50, 0.16), (220.00, 2.20, 1.50, 0.15), # A major
    (392.00, 3.80, 1.70, 0.18), (493.88, 3.80, 1.70, 0.16), # G major
    (440.00, 5.60, 1.10, 0.18), (554.37, 5.60, 1.10, 0.16), # A major
    (293.66, 6.80, 3.60, 0.22), (440.00, 6.80, 3.60, 0.20), (587.33, 6.80, 3.60, 0.22), (739.99, 6.80, 3.60, 0.20), # Full D major chord!
]
for f, s, d, a in melody:
    mix_l += brass_note(f, s, d, a * 0.92)
    mix_r += brass_note(f * 1.001, s, d, a * 1.08)
for f, s, d, a in harmony:
    mix_l += brass_note(f, s, d, a * 1.05)
    mix_r += brass_note(f * 0.999, s, d, a * 0.95)

# Timpani accents
for f, s, a in [(73.42, 0.0, 0.34), (110.0, 0.95, 0.30), (98.0, 3.80, 0.32), (110.0, 5.60, 0.34), (73.42, 6.62, 0.22), (73.42, 6.80, 0.42)]:
    tp = timpani_hit(f, s, a)
    mix_l += tp; mix_r += tp

# Shimmering triumphant cathedral chimes on the final chord
for f, s, pan in [(1174.66, 6.82, -0.35), (1479.98, 7.12, 0.35), (1760.00, 7.42, -0.2), (2349.32, 7.80, 0.25)]:
    ch = chime_note(f, s, 0.13)
    mix_l += ch * (1.0 - pan * 0.4)
    mix_r += ch * (1.0 + pan * 0.4)

# Simple lush stereo hall reverb (3 comb delays)
for delay_ms, gain in [(43, 0.28), (79, 0.20), (131, 0.14)]:
    d_samp = int(SR * delay_ms / 1000.0)
    mix_l[d_samp:] += mix_r[:-d_samp] * gain
    mix_r[d_samp:] += mix_l[:-d_samp] * gain

# Soft master fade-out on last 0.8s & normalize to -1.5 dBFS (zero clipping!)
fade_n = int(0.8 * SR)
fade = np.linspace(1.0, 0.0, fade_n)
mix_l[-fade_n:] *= fade
mix_r[-fade_n:] *= fade

peak = max(np.max(np.abs(mix_l)), np.max(np.abs(mix_r)), 1e-6)
scale = 0.84 / peak
mix_l = np.clip(mix_l * scale, -0.98, 0.98)
mix_r = np.clip(mix_r * scale, -0.98, 0.98)

interleaved = np.empty(N * 2, dtype=np.int16)
interleaved[0::2] = (mix_l * 32767.0).astype(np.int16)
interleaved[1::2] = (mix_r * 32767.0).astype(np.int16)

with wave.open(OUT_WAV, "wb") as wf:
    wf.setnchannels(2)
    wf.setsampwidth(2)
    wf.setframerate(SR)
    wf.writeframes(interleaved.tobytes())

subprocess.run(["ffmpeg", "-y", "-i", OUT_WAV, "-c:a", "libvorbis", "-q:a", "4", OUT_OGG], check=True, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
os.remove(OUT_WAV)
sz = os.path.getsize(OUT_OGG)
print(f"Created {OUT_OGG}: {sz/1024:.1f} KB, peak={peak:.3f} -> normalized 0.84, duration={DUR}s")
