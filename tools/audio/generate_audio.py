#!/usr/bin/env python3
"""Generates every sound effect and music loop in assets/audio/.

All audio in Slam Stones is synthesised by this script (no samples, no
third-party recordings), so it is our own work and free of licence terms.
Re-run it after changing a sound:

    python3 tools/audio/generate_audio.py

Needs numpy and ffmpeg (with libvorbis) on the PATH. Output is Ogg Vorbis.
The random seed is fixed, so the output is the same on every run.
"""

from __future__ import annotations

import os
import subprocess
import sys
import tempfile
import wave

import numpy as np

SR = 44100
OUT_DIR = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "audio")
rng = np.random.default_rng(7)


# --- Building blocks ---------------------------------------------------------------

def t_axis(dur: float) -> np.ndarray:
    return np.arange(int(dur * SR)) / SR


def env_exp(dur: float, decay: float, attack: float = 0.002) -> np.ndarray:
    t = t_axis(dur)
    e = np.exp(-t / decay)
    a = np.clip(t / max(attack, 1e-4), 0.0, 1.0)
    return e * a


def adsr(n: int, a: float, d: float, s: float, r: float) -> np.ndarray:
    """Attack/decay/release in seconds, sustain level, over n samples."""
    e = np.full(n, s, dtype=np.float64)
    na, nd, nr = int(a * SR), int(d * SR), int(r * SR)
    na = min(na, n)
    e[:na] = np.linspace(0, 1, na, endpoint=False)
    nd = min(nd, n - na)
    e[na:na + nd] = np.linspace(1, s, nd, endpoint=False)
    nr = min(nr, n)
    if nr > 0:
        e[n - nr:] *= np.linspace(1, 0, nr)
    return e


def sweep_phase(f0: float, f1: float, dur: float, curve: float = 1.0) -> np.ndarray:
    t = t_axis(dur)
    k = (t / dur) ** curve
    f = f0 + (f1 - f0) * k
    return 2 * np.pi * np.cumsum(f) / SR


def exp_sweep_phase(f0: float, f1: float, dur: float) -> np.ndarray:
    t = t_axis(dur)
    f = f0 * (f1 / f0) ** (t / dur)
    return 2 * np.pi * np.cumsum(f) / SR


def noise(dur: float) -> np.ndarray:
    return rng.uniform(-1, 1, int(dur * SR))


def lowpass(x: np.ndarray, cutoff: float | np.ndarray) -> np.ndarray:
    """One-pole low-pass; cutoff may vary per sample."""
    c = np.broadcast_to(np.asarray(cutoff, dtype=np.float64), x.shape)
    a = 1.0 - np.exp(-2 * np.pi * c / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a[i] * (x[i] - acc)
        y[i] = acc
    return y


def lowpass_fast(x: np.ndarray, cutoff: float) -> np.ndarray:
    """Fixed-cutoff one-pole low-pass via an IIR in numpy chunks (fast enough)."""
    a = 1.0 - np.exp(-2 * np.pi * cutoff / SR)
    # y[n] = y[n-1] + a*(x[n]-y[n-1])  -> use lfilter-like recursion with cumulative trick
    b = 1.0 - a
    n = len(x)
    y = np.empty(n)
    acc = 0.0
    block = 4096
    powers = b ** np.arange(1, block + 1)
    for s in range(0, n, block):
        seg = x[s:s + block] * a
        m = len(seg)
        # y_k = b^k*acc + sum_{j<=k} b^(k-j) seg_j
        p = powers[:m]
        conv = np.convolve(seg, np.concatenate(([1.0], p[:m - 1])))[:m]
        y[s:s + m] = conv + p * acc
        acc = y[s + m - 1]
    return y


def highpass_fast(x: np.ndarray, cutoff: float) -> np.ndarray:
    return x - lowpass_fast(x, cutoff)


def lp2(x: np.ndarray, cutoff: float) -> np.ndarray:
    return lowpass_fast(lowpass_fast(x, cutoff), cutoff)


def saw(phase: np.ndarray) -> np.ndarray:
    return 2.0 * ((phase / (2 * np.pi)) % 1.0) - 1.0


def square(phase: np.ndarray, duty: float = 0.5) -> np.ndarray:
    return np.where((phase / (2 * np.pi)) % 1.0 < duty, 1.0, -1.0)


def tri(phase: np.ndarray) -> np.ndarray:
    return 2.0 * np.abs(saw(phase)) - 1.0


def soft_clip(x: np.ndarray, drive: float = 1.0) -> np.ndarray:
    return np.tanh(x * drive) / np.tanh(drive)


def pad_to(x: np.ndarray, n: int) -> np.ndarray:
    if len(x) >= n:
        return x[:n]
    return np.concatenate([x, np.zeros(n - len(x))])


def mix(*parts: np.ndarray) -> np.ndarray:
    n = max(len(p) for p in parts)
    return sum(pad_to(p, n) for p in parts)


def normalize(x: np.ndarray, peak: float = 0.9) -> np.ndarray:
    m = np.max(np.abs(x))
    return x if m == 0 else x * (peak / m)


def fade_out(x: np.ndarray, dur: float = 0.01) -> np.ndarray:
    n = min(len(x), int(dur * SR))
    x = x.copy()
    x[len(x) - n:] *= np.linspace(1, 0, n)
    return x


def simple_reverb(x: np.ndarray, mix_amt: float = 0.2, room: float = 0.5) -> np.ndarray:
    """A few feedback comb filters: a cheap, small-room ambience."""
    out = x.copy()
    tail = int(SR * 0.6 * room) + 1
    y = np.concatenate([x, np.zeros(tail)])
    wet = np.zeros_like(y)
    for delay_ms, g in ((29.7, 0.72), (37.1, 0.7), (41.1, 0.68), (43.7, 0.66)):
        d = int(SR * delay_ms / 1000.0)
        buf = y.copy()
        for k in range(1, 12):
            off = d * k
            if off >= len(y):
                break
            buf[off:] += y[:len(y) - off] * (g * room) ** k
        wet += buf
    wet = lowpass_fast(wet / 4.0, 5000)
    out = np.concatenate([out, np.zeros(tail)])
    return out * (1 - mix_amt) + wet * mix_amt


# --- Output ------------------------------------------------------------------------

def write_ogg(name: str, data: np.ndarray, quality: int = 5) -> None:
    os.makedirs(OUT_DIR, exist_ok=True)
    if data.ndim == 1:
        data = data[:, None]
    pcm = (np.clip(data, -1, 1) * 32767).astype("<i2")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tmp:
        wav_path = tmp.name
    with wave.open(wav_path, "wb") as w:
        w.setnchannels(pcm.shape[1])
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(pcm.tobytes())
    out = os.path.join(OUT_DIR, name + ".ogg")
    subprocess.run(["ffmpeg", "-y", "-loglevel", "error", "-i", wav_path, "-c:a", "libvorbis",
                    "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", out], check=True)
    os.remove(wav_path)
    print(f"  {name}.ogg  {len(data) / SR:.2f}s")


# --- Sound effects -----------------------------------------------------------------

def sfx_ui_click() -> np.ndarray:
    d = 0.09
    t = t_axis(d)
    tone = np.sin(sweep_phase(1500, 900, d)) * env_exp(d, 0.018)
    tick = lp2(noise(d), 6000) * env_exp(d, 0.004)
    return normalize(fade_out(tone * 0.8 + tick * 0.5 + 0 * t), 0.7)


def sfx_ui_back() -> np.ndarray:
    d = 0.14
    tone = tri(sweep_phase(700, 380, d)) * env_exp(d, 0.04)
    return normalize(fade_out(lp2(tone, 3500)), 0.6)


def sfx_ui_select() -> np.ndarray:
    # Two quick rising notes: a "pick" chirp
    parts = []
    for i, f in enumerate((880, 1320)):
        d = 0.09
        tone = (square(2 * np.pi * f * t_axis(d), 0.25) * 0.35 + np.sin(2 * np.pi * f * t_axis(d))) * env_exp(d, 0.05)
        parts.append(np.concatenate([np.zeros(int(i * 0.06 * SR)), lp2(tone, 5000)]))
    return normalize(fade_out(simple_reverb(mix(*parts), 0.15, 0.4)), 0.65)


def sfx_ui_confirm() -> np.ndarray:
    # Big "start" whoosh + chord stab
    d = 0.7
    n = noise(d)
    cutoff = 400 + 5000 * np.sin(np.linspace(0, np.pi, int(d * SR))) ** 2
    whoosh = lowpass(n, cutoff) * np.sin(np.linspace(0, np.pi, int(d * SR))) ** 1.5
    chord = sum(saw(2 * np.pi * f * t_axis(d)) for f in (261.6, 329.6, 392.0, 523.3)) / 4
    chord = lp2(chord, 2600) * env_exp(d, 0.22, 0.01)
    return normalize(fade_out(simple_reverb(whoosh * 0.6 + chord, 0.25, 0.6), 0.05), 0.85)


def sfx_launch() -> np.ndarray:
    d = 0.42
    n = noise(d)
    k = np.linspace(0, 1, int(d * SR))
    cutoff = 300 + 4200 * np.exp(-k * 3.0) * np.clip(k * 20, 0, 1)
    body = lowpass(n, cutoff) * env_exp(d, 0.16, 0.01)
    thump = np.sin(exp_sweep_phase(180, 60, d)) * env_exp(d, 0.05)
    zip_ = np.sin(exp_sweep_phase(300, 1400, d)) * env_exp(d, 0.08, 0.005) * 0.25
    return normalize(fade_out(body * 1.2 + thump * 0.7 + zip_), 0.85)


def sfx_aim_tick() -> np.ndarray:
    d = 0.06
    tone = np.sin(2 * np.pi * 1100 * t_axis(d)) * env_exp(d, 0.02)
    return normalize(fade_out(tone), 0.5)


def sfx_hit(heavy: bool) -> np.ndarray:
    d = 0.6 if heavy else 0.32
    # Low body thump with a pitch drop
    thump = np.sin(exp_sweep_phase(150 if heavy else 220, 45, d)) * env_exp(d, 0.12 if heavy else 0.06)
    # Crack transient
    crack = highpass_fast(noise(d), 1500) * env_exp(d, 0.012 if heavy else 0.008)
    # Metallic clang partials (inharmonic)
    clang = np.zeros(int(d * SR))
    for f, amp in ((523, 1.0), (1287, 0.6), (2011, 0.4), (3170, 0.25)):
        f = f * (0.8 if heavy else 1.1)
        clang += np.sin(2 * np.pi * f * t_axis(d)) * amp * env_exp(d, 0.09 if heavy else 0.05)
    crunch = lp2(noise(d), 2500) * env_exp(d, 0.06 if heavy else 0.03)
    out = thump * 1.3 + crack * 0.7 + clang * (0.18 if heavy else 0.14) + crunch * 0.5
    out = soft_clip(out, 2.2 if heavy else 1.5)
    if heavy:
        out = simple_reverb(out, 0.18, 0.5)
    return normalize(fade_out(out, 0.03), 0.85 if heavy else 0.8)


def sfx_wall() -> np.ndarray:
    d = 0.22
    thump = np.sin(exp_sweep_phase(120, 55, d)) * env_exp(d, 0.05)
    knock = lp2(noise(d), 1200) * env_exp(d, 0.025)
    tick = highpass_fast(noise(d), 3000) * env_exp(d, 0.004)
    return normalize(fade_out(soft_clip(thump + knock * 0.8 + tick * 0.3, 1.4)), 0.8)


def sfx_bumper() -> np.ndarray:
    d = 0.5
    t = t_axis(d)
    wob = 1 + 0.06 * np.sin(2 * np.pi * 28 * t) * np.exp(-t / 0.2)
    f = 220 * (1 + 0.8 * np.exp(-t / 0.03)) * wob
    tone = np.sin(2 * np.pi * np.cumsum(f) / SR)
    tone = (tone + 0.3 * np.sin(2 * 2 * np.pi * np.cumsum(f) / SR)) * env_exp(d, 0.14)
    spring = np.sin(exp_sweep_phase(900, 2400, d)) * env_exp(d, 0.05) * 0.2
    return normalize(fade_out(simple_reverb(tone + spring, 0.15, 0.4), 0.04), 0.8)


def sfx_ko() -> np.ndarray:
    d = 1.6
    t = t_axis(d)
    boom = np.sin(exp_sweep_phase(110, 28, d)) * env_exp(d, 0.35, 0.004)
    blast = lowpass(noise(d), 300 + 6000 * np.exp(-t / 0.15)) * env_exp(d, 0.4, 0.002)
    crack = highpass_fast(noise(d), 2000) * env_exp(d, 0.02)
    debris = np.zeros(int(d * SR))
    for _ in range(26):
        start = int(rng.uniform(0.05, 0.9) * SR)
        dd = 0.05
        f = rng.uniform(1500, 4500)
        ping = np.sin(2 * np.pi * f * t_axis(dd)) * env_exp(dd, 0.012) * rng.uniform(0.05, 0.18)
        debris[start:start + len(ping)] += ping[:len(debris) - start]
    zap = np.sin(exp_sweep_phase(1800, 120, 0.5)) * env_exp(0.5, 0.15) * 0.35
    out = mix(boom * 1.4, blast * 1.1, crack * 0.6, debris, zap)
    out = soft_clip(out, 2.0)
    return normalize(fade_out(simple_reverb(out, 0.25, 0.8), 0.2), 0.85)


def sfx_count() -> np.ndarray:
    d = 0.32
    f = 660
    tone = (np.sin(2 * np.pi * f * t_axis(d)) + 0.4 * square(2 * np.pi * f * t_axis(d), 0.3)) * adsr(int(d * SR), 0.004, 0.05, 0.5, 0.15)
    return normalize(fade_out(simple_reverb(lp2(tone, 4000), 0.2, 0.5)), 0.6)


def sfx_go() -> np.ndarray:
    d = 0.9
    chord = np.zeros(int(d * SR))
    for f in (523.3, 659.3, 784.0, 1046.5):
        ph = 2 * np.pi * f * t_axis(d)
        chord += (saw(ph) * 0.5 + square(ph * 1.003, 0.5) * 0.3)
    chord = lp2(chord / 4, 3800) * adsr(int(d * SR), 0.005, 0.15, 0.55, 0.45)
    hit = sfx_hit(False)[:int(0.3 * SR)] * 0.5
    return normalize(fade_out(simple_reverb(mix(chord, hit), 0.25, 0.7), 0.1), 0.85)


def melody(notes: list[tuple[float, float, float]], wave_fn, cutoff: float = 4000) -> np.ndarray:
    """notes: (start_s, dur_s, freq)."""
    end = max(s + d for s, d, _ in notes) + 0.6
    out = np.zeros(int(end * SR))
    for s, d, f in notes:
        n = int(d * SR)
        ph = 2 * np.pi * f * np.arange(n) / SR
        note = wave_fn(ph) * adsr(n, 0.005, 0.08, 0.6, min(0.12, d * 0.5))
        i = int(s * SR)
        out[i:i + n] += note
    return lp2(out, cutoff)


def sfx_victory() -> np.ndarray:
    C5, E5, G5, C6, A5, B5 = 523.3, 659.3, 784.0, 1046.5, 880.0, 987.8
    lead = [(0.0, 0.12, C5), (0.13, 0.12, E5), (0.26, 0.12, G5), (0.39, 0.3, C6),
            (0.72, 0.12, A5), (0.85, 0.12, B5), (0.98, 0.9, C6)]
    lead_sig = melody(lead, lambda p: square(p, 0.25) * 0.5 + np.sin(p) * 0.5)
    harm = [(0.98, 0.9, f) for f in (261.6, 329.6, 392.0)] + [(0.39, 0.3, f) for f in (261.6, 392.0)]
    harm_sig = melody(harm, saw, 2500) * 0.35
    bass = melody([(0.0, 0.35, 130.8), (0.39, 0.3, 98.0), (0.98, 0.9, 65.4)], tri, 800) * 0.8
    return normalize(fade_out(simple_reverb(mix(lead_sig, harm_sig, bass), 0.22, 0.7), 0.2), 0.85)


def sfx_defeat() -> np.ndarray:
    notes = [(0.0, 0.25, 392.0), (0.28, 0.25, 370.0), (0.56, 0.25, 349.2), (0.84, 0.9, 329.6)]
    lead = melody(notes, lambda p: tri(p) * 0.7 + square(p, 0.5) * 0.15, 2500)
    bass = melody([(0.0, 0.8, 98.0), (0.84, 0.9, 82.4)], tri, 600) * 0.7
    return normalize(fade_out(simple_reverb(mix(lead, bass), 0.25, 0.7), 0.2), 0.75)


# --- Music -------------------------------------------------------------------------

def midi(n: float) -> float:
    return 440.0 * 2 ** ((n - 69) / 12)


def kick(d: float = 0.35) -> np.ndarray:
    body = np.sin(exp_sweep_phase(140, 42, d)) * env_exp(d, 0.11, 0.001)
    click = highpass_fast(noise(d), 2000) * env_exp(d, 0.003)
    return soft_clip(body * 1.1 + click * 0.3, 1.5)


def snare(d: float = 0.25) -> np.ndarray:
    tone = np.sin(exp_sweep_phase(260, 180, d)) * env_exp(d, 0.04)
    nz = highpass_fast(lp2(noise(d), 7000), 900) * env_exp(d, 0.08)
    return tone * 0.5 + nz * 0.8


def hat(d: float = 0.06, open_: bool = False) -> np.ndarray:
    d = 0.25 if open_ else d
    return highpass_fast(noise(d), 7000) * env_exp(d, 0.08 if open_ else 0.015)


def clap(d: float = 0.3) -> np.ndarray:
    out = np.zeros(int(d * SR))
    for k, off in enumerate((0.0, 0.011, 0.022)):
        b = highpass_fast(lp2(noise(d), 5000), 800) * env_exp(d, 0.01 if k < 2 else 0.09)
        i = int(off * SR)
        out[i:] += b[:len(out) - i]
    return out


def place(track: np.ndarray, sound: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = int(at * SR)
    if i >= len(track):
        return
    seg = sound[:len(track) - i]
    track[i:i + len(seg)] += seg * gain


def synth_note(freq: float, dur: float, kind: str) -> np.ndarray:
    n = int(dur * SR)
    t = np.arange(n) / SR
    if kind == "bass":
        ph = 2 * np.pi * freq * t
        raw = saw(ph) * 0.6 + square(ph * 0.5, 0.5) * 0.4
        cut = 250 + 1600 * np.exp(-t / 0.07)
        return lowpass(raw, cut) * adsr(n, 0.003, 0.05, 0.7, 0.03)
    if kind == "pluck":
        ph = 2 * np.pi * freq * t
        raw = square(ph, 0.3) * 0.5 + saw(ph * 1.005) * 0.5
        cut = 600 + 5000 * np.exp(-t / 0.05)
        return lowpass(raw, cut) * adsr(n, 0.002, 0.08, 0.25, 0.04)
    if kind == "pad":
        out = np.zeros(n)
        for det in (-0.12, 0.0, 0.12):
            out += saw(2 * np.pi * freq * (2 ** (det / 12)) * t)
        return lp2(out / 3, 1400) * adsr(n, 0.25, 0.3, 0.8, 0.4)
    if kind == "lead":
        vib = 1 + 0.004 * np.sin(2 * np.pi * 5.5 * t) * np.clip(t / 0.2, 0, 1)
        ph = 2 * np.pi * freq * np.cumsum(vib) / SR
        raw = square(ph, 0.5) * 0.45 + saw(ph * 1.004) * 0.55
        return lp2(raw, 3200) * adsr(n, 0.01, 0.1, 0.7, 0.08)
    raise ValueError(kind)


def stereo(left: np.ndarray, right: np.ndarray) -> np.ndarray:
    n = max(len(left), len(right))
    return np.stack([pad_to(left, n), pad_to(right, n)], axis=1)


def wrap_tail(track: np.ndarray, n: int) -> np.ndarray:
    """Folds anything past the loop end back onto the start so the loop is seamless."""
    out = track[:n].copy()
    tail = track[n:]
    out[:len(tail)] += tail[:n]
    return out


def music(bpm: float, bars: int, chords: list[list[int]], lead_line: list[tuple[float, float, int]],
          energy: float, arp_pattern: list[int], drums_full: bool) -> np.ndarray:
    beat = 60.0 / bpm
    bar = beat * 4
    total = bar * bars
    n = int(total * SR)
    pad_n = n + SR * 2
    drums = np.zeros(pad_n)
    bass = np.zeros(pad_n)
    arp_l = np.zeros(pad_n)
    arp_r = np.zeros(pad_n)
    pads = np.zeros(pad_n)
    lead = np.zeros(pad_n)
    K, S, H, OH, C = kick(), snare(), hat(), hat(open_=True), clap()

    for b in range(bars):
        chord = chords[b % len(chords)]
        t0 = b * bar
        # Drums
        for step in range(16):
            at = t0 + step * beat / 4
            if drums_full:
                if step in (0, 4, 8, 12) or (step == 10 and b % 2 == 1):
                    place(drums, K, at, 1.0)
                if step in (4, 12):
                    place(drums, S, at, 0.55)
                    place(drums, C, at, 0.25)
                if step % 2 == 0:
                    place(drums, H, at, 0.13 if step % 4 else 0.07)
                if step in (6, 14):
                    place(drums, OH, at, 0.08)
            else:
                if step in (0, 8):
                    place(drums, K, at, 0.7)
                if step == 12:
                    place(drums, C, at, 0.25)
                if step % 4 == 2:
                    place(drums, H, at, 0.12)
        # Bass: eighth notes on the root with an octave hop
        root = chord[0] - 12
        for step in range(8):
            at = t0 + step * beat / 2
            note = root + (12 if step in (3, 7) and drums_full else 0)
            place(bass, synth_note(midi(note), beat / 2 * 0.9, "bass"), at, 0.55)
        # Arp: sixteenths through the chord
        for step in range(16):
            at = t0 + step * beat / 4
            idx = arp_pattern[step % len(arp_pattern)]
            note = chord[idx % len(chord)] + 12 * (idx // len(chord)) + 12
            sig = synth_note(midi(note), beat / 4 * 0.95, "pluck") * energy
            place(arp_l if step % 2 == 0 else arp_r, sig, at, 0.17)
            place(arp_r if step % 2 == 0 else arp_l, sig, at + beat * 0.75, 0.06)  # echo
        # Pad: whole bar chord
        for note in chord:
            place(pads, synth_note(midi(note), bar, "pad"), t0, 0.09)

    for start_beat, dur_beats, note in lead_line:
        place(lead, synth_note(midi(note), dur_beats * beat, "lead"), start_beat * beat, 0.16)
        place(lead, synth_note(midi(note), dur_beats * beat, "lead"), start_beat * beat + beat * 0.75, 0.05)

    pads = simple_reverb(pads, 0.4, 0.8)[:pad_n]
    lead = simple_reverb(lead, 0.3, 0.7)[:pad_n]
    left = drums + bass + arp_l + pads * 0.9 + lead * 0.85
    right = drums + bass + arp_r + pads * 1.1 + lead * 1.0
    left = wrap_tail(left, n)
    right = wrap_tail(right, n)
    st = stereo(soft_clip(left, 1.2), soft_clip(right, 1.2))
    return st * (0.8 / np.max(np.abs(st)))


def music_battle() -> np.ndarray:
    # A minor driving loop: Am F C G, 128 bpm, 16 bars
    chords = [[57, 60, 64], [53, 57, 60], [48, 52, 55], [55, 59, 62]]
    lead_line: list[tuple[float, float, int]] = []
    phrase = [(0, 1.5, 76), (1.5, 0.5, 74), (2, 1, 72), (3, 1, 74),
              (4, 1.5, 72), (5.5, 0.5, 71), (6, 2, 69),
              (8, 1, 67), (9, 1, 69), (10, 1, 72), (11, 1, 74),
              (12, 3, 71), (15, 1, 74)]
    for start_bar in (8, 12):  # lead in bars 9-16 only, so the loop builds
        for s, d, n_ in phrase:
            lead_line.append((start_bar * 4 + s, d, n_))
    return music(128, 16, chords, lead_line, 1.0, [0, 1, 2, 3, 2, 1, 0, 2, 0, 1, 2, 4, 2, 1, 0, 1], True)


def music_menu() -> np.ndarray:
    # Calmer C major groove: C Am F G, 100 bpm, 8 bars
    chords = [[60, 64, 67], [57, 60, 64], [53, 57, 60], [55, 59, 62]]
    lead_line = [(0, 2, 79), (2, 2, 76), (4, 3, 77), (7, 1, 76), (8, 2, 74), (10, 2, 72), (12, 4, 74),
                 (16, 2, 79), (18, 2, 81), (20, 3, 77), (23, 1, 76), (24, 2, 74), (26, 2, 76), (28, 4, 72)]
    return music(100, 8, chords, lead_line, 0.8, [0, 2, 1, 2, 0, 2, 1, 3], False)


# --- Ability sounds (D-028) --------------------------------------------------------
# Own random generator so re-running only these (or only the old ones) gives the
# same files as a full run.
ab_rng = np.random.default_rng(28)


def ab_noise(dur: float) -> np.ndarray:
    return ab_rng.uniform(-1, 1, int(dur * SR))


def sfx_ab_power() -> np.ndarray:
    """Every ability: a bright rising power-up whoosh with a punchy hit."""
    d = 0.55
    t = t_axis(d)
    riser = np.zeros(int(d * SR))
    for mult in (1.0, 1.5, 2.0):
        riser += saw(exp_sweep_phase(220 * mult, 880 * mult, d)) * (0.5 / mult)
    riser = lp2(riser, 3500) * adsr(int(d * SR), 0.01, 0.1, 0.7, 0.25)
    whoosh = highpass_fast(ab_noise(d), 1200) * np.exp(-((t - 0.12) / 0.08) ** 2) * 0.8
    thump = np.sin(exp_sweep_phase(160, 50, d)) * env_exp(d, 0.08)
    out = soft_clip(riser * 0.6 + whoosh + thump * 1.1, 1.6)
    return normalize(fade_out(simple_reverb(out, 0.2, 0.6), 0.05), 0.85)


def sfx_ab_charge() -> np.ndarray:
    """Bull charge: a deep growling roar with stomping rumble."""
    d = 1.1
    t = t_axis(d)
    growl_f = 70 + 25 * np.sin(2 * np.pi * 7 * t)
    growl = saw(2 * np.pi * np.cumsum(growl_f) / SR) + 0.6 * square(2 * np.pi * np.cumsum(growl_f * 1.01) / SR, 0.3)
    growl = lp2(growl, 900) * adsr(int(d * SR), 0.03, 0.2, 0.8, 0.4)
    roar = lp2(ab_noise(d), 1400) * adsr(int(d * SR), 0.05, 0.3, 0.6, 0.4) * 1.2
    stomps = np.zeros(int(d * SR))
    for i in range(6):
        at = int((0.02 + i * 0.16) * SR)
        s = np.sin(exp_sweep_phase(110, 35, 0.2)) * env_exp(0.2, 0.05)
        stomps[at:at + len(s)] += s[:len(stomps) - at]
    out = soft_clip(growl * 0.9 + roar + stomps * 1.3, 2.4)
    return normalize(fade_out(out, 0.1), 0.9)


def sfx_ab_zap() -> np.ndarray:
    """Electric crackle."""
    d = 0.5
    t = t_axis(d)
    buzz = square(2 * np.pi * np.cumsum(120 + 80 * ab_rng.uniform(0, 1, len(t))) / SR, 0.2)
    crackle = highpass_fast(ab_noise(d), 2500) * (ab_rng.uniform(0, 1, len(t)) > 0.92)
    zing = np.sin(exp_sweep_phase(2400, 300, d)) * 0.4
    out = (lp2(buzz, 3000) * 0.5 + crackle * 1.5 + zing) * env_exp(d, 0.16, 0.002)
    return normalize(fade_out(soft_clip(out, 1.8), 0.04), 0.85)


def sfx_ab_freeze() -> np.ndarray:
    """Icy crack and a glassy shimmer."""
    d = 0.9
    t = t_axis(d)
    crack = highpass_fast(ab_noise(d), 3000) * env_exp(d, 0.03)
    shimmer = np.zeros(int(d * SR))
    for f in (1760, 2217, 2637, 3520, 4186):
        shimmer += np.sin(2 * np.pi * f * t + 3 * np.sin(2 * np.pi * 6 * t)) * env_exp(d, 0.35, 0.01)
    out = crack * 1.2 + shimmer * 0.12
    return normalize(fade_out(simple_reverb(out, 0.35, 0.8), 0.1), 0.8)


def sfx_ab_fire() -> np.ndarray:
    """Fire whoosh and crackle."""
    d = 0.8
    t = t_axis(d)
    roar = lp2(ab_noise(d), 1100) * adsr(int(d * SR), 0.06, 0.2, 0.6, 0.4) * 1.6
    pops = highpass_fast(ab_noise(d), 2000) * (ab_rng.uniform(0, 1, len(t)) > 0.985) * 2.0
    swell = np.sin(exp_sweep_phase(90, 180, d)) * env_exp(d, 0.3, 0.05) * 0.6
    return normalize(fade_out(soft_clip(roar + pops + swell, 1.6), 0.1), 0.85)


def sfx_ab_splat() -> np.ndarray:
    """Gooey splat with bubbles."""
    d = 0.8
    splat = lp2(ab_noise(d), 900) * env_exp(d, 0.06, 0.003) * 1.5
    thud = np.sin(exp_sweep_phase(140, 60, d)) * env_exp(d, 0.07)
    bubbles = np.zeros(int(d * SR))
    for _ in range(9):
        at = int(ab_rng.uniform(0.08, 0.6) * SR)
        bd = 0.07
        f0 = ab_rng.uniform(300, 700)
        b = np.sin(exp_sweep_phase(f0, f0 * 2.2, bd)) * env_exp(bd, 0.025, 0.004)
        bubbles[at:at + len(b)] += b[:len(bubbles) - at] * 0.5
    return normalize(fade_out(soft_clip(splat + thud + bubbles, 1.5), 0.08), 0.85)


def sfx_ab_boom() -> np.ndarray:
    """Big explosion."""
    d = 1.3
    t = t_axis(d)
    boom = np.sin(exp_sweep_phase(90, 25, d)) * env_exp(d, 0.3, 0.003)
    blast = lowpass_fast(ab_noise(d), 1800) * env_exp(d, 0.35, 0.002) * 1.4
    crack = highpass_fast(ab_noise(d), 2500) * env_exp(d, 0.03)
    out = soft_clip(boom * 1.6 + blast + crack * 0.7, 2.6)
    return normalize(fade_out(simple_reverb(out, 0.25, 0.8), 0.2), 0.9)


def sfx_ab_warp() -> np.ndarray:
    """Teleport: a fast phasey up-down sweep."""
    d = 0.55
    t = t_axis(d)
    f = 300 + 1500 * np.sin(np.pi * t / d)
    ph = 2 * np.pi * np.cumsum(f) / SR
    tone = (np.sin(ph) + 0.5 * np.sin(ph * 1.5 + 4 * np.sin(2 * np.pi * 30 * t))) * adsr(int(d * SR), 0.01, 0.1, 0.7, 0.2)
    sparkle = highpass_fast(ab_noise(d), 5000) * env_exp(d, 0.1) * 0.4
    return normalize(fade_out(simple_reverb(tone * 0.6 + sparkle, 0.3, 0.6), 0.06), 0.8)


def sfx_ab_buzz() -> np.ndarray:
    """Saw blade / swarm buzz."""
    d = 0.9
    t = t_axis(d)
    f = 180 + 40 * np.sin(2 * np.pi * 9 * t)
    buzz = saw(2 * np.pi * np.cumsum(f) / SR) + saw(2 * np.pi * np.cumsum(f * 1.02) / SR)
    buzz = lp2(buzz, 2600) * adsr(int(d * SR), 0.02, 0.1, 0.8, 0.3)
    grind = highpass_fast(ab_noise(d), 3000) * 0.3 * adsr(int(d * SR), 0.02, 0.1, 0.6, 0.3)
    return normalize(fade_out(soft_clip(buzz * 0.6 + grind, 1.8), 0.08), 0.75)


def sfx_ab_heal() -> np.ndarray:
    """Healing chime: a quick rising arpeggio with sparkle."""
    notes = [(0.0, 0.35, 784.0), (0.07, 0.35, 988.0), (0.14, 0.35, 1175.0), (0.21, 0.5, 1568.0)]
    out = np.zeros(int(0.9 * SR))
    for s, dur, f in notes:
        n = int(dur * SR)
        tt = np.arange(n) / SR
        tone = (np.sin(2 * np.pi * f * tt) + 0.3 * np.sin(4 * np.pi * f * tt)) * np.exp(-tt / 0.15)
        at = int(s * SR)
        out[at:at + n] += tone[:len(out) - at]
    return normalize(fade_out(simple_reverb(out, 0.3, 0.7), 0.1), 0.7)


def sfx_ab_magic() -> np.ndarray:
    """Dark magic shimmer for curses, wells and tricks."""
    d = 0.9
    t = t_axis(d)
    pad = np.zeros(int(d * SR))
    for f in (220, 261.6, 311.1, 370.0):
        pad += saw(2 * np.pi * f * t * (1 + 0.004 * np.sin(2 * np.pi * 5 * t)))
    pad = lp2(pad / 4, 1800) * adsr(int(d * SR), 0.05, 0.2, 0.6, 0.4)
    down = np.sin(exp_sweep_phase(1200, 200, d)) * env_exp(d, 0.3) * 0.4
    return normalize(fade_out(simple_reverb(pad + down, 0.35, 0.8), 0.1), 0.8)


def sfx_ab_shield() -> np.ndarray:
    """Metallic clang: shells, scales and armour."""
    d = 0.9
    t = t_axis(d)
    clang = np.zeros(int(d * SR))
    for f, amp in ((310, 1.0), (787, 0.7), (1213, 0.5), (1907, 0.35), (2730, 0.2)):
        clang += np.sin(2 * np.pi * f * t) * amp * env_exp(d, 0.3)
    hit = lp2(ab_noise(d), 3000) * env_exp(d, 0.02)
    return normalize(fade_out(simple_reverb(soft_clip(clang * 0.4 + hit, 1.4), 0.25, 0.6), 0.1), 0.8)


def sfx_ab_wind() -> np.ndarray:
    """Rushing wind / jet burst."""
    d = 0.8
    t = t_axis(d)
    k = t / d
    cutoff = 400 + 3000 * np.sin(np.pi * k)
    rush = lowpass(ab_noise(d), cutoff) * np.sin(np.pi * k) ** 0.7 * 1.6
    return normalize(fade_out(rush, 0.06), 0.8)



def bell(freq: float, dur: float, decay: float) -> np.ndarray:
    """A struck metal note: slightly detuned overtones that die away faster."""
    t = t_axis(dur)
    out = np.zeros(len(t))
    for ratio, amp in ((1.0, 1.0), (2.01, 0.45), (3.02, 0.22), (4.18, 0.12)):
        out += amp * np.sin(2 * np.pi * freq * ratio * t) * np.exp(-t * ratio ** 0.7 / decay)
    return out


def sfx_reward() -> np.ndarray:
    """A small prize: a latch click and two warm bell notes."""
    out = np.zeros(int(0.9 * SR))
    place(out, lp2(noise(0.05), 3000) * env_exp(0.05, 0.01), 0.0, 0.5)
    place(out, bell(659.3, 0.7, 0.22), 0.03, 0.7)
    place(out, bell(987.8, 0.7, 0.28), 0.13, 0.8)
    return normalize(fade_out(simple_reverb(out, 0.22, 0.6), 0.1), 0.75)


def sfx_reward_big() -> np.ndarray:
    """A new fighter or rank: a low metal thud, then a rising chord that rings."""
    out = np.zeros(int(2.0 * SR))
    place(out, np.sin(exp_sweep_phase(150, 48, 0.5)) * env_exp(0.5, 0.16), 0.0, 1.1)
    place(out, lp2(noise(0.25), 1800) * env_exp(0.25, 0.05), 0.0, 0.6)
    for i, f in enumerate((392.0, 523.3, 659.3, 784.0)):
        place(out, bell(f, 1.5, 0.5), 0.1 + i * 0.07, 0.42)
    pad = sum(saw(2 * np.pi * f * t_axis(1.5)) for f in (196.0, 261.6, 329.6)) / 3
    place(out, lp2(pad, 1500) * adsr(int(1.5 * SR), 0.05, 0.3, 0.5, 0.8), 0.32, 0.35)
    return normalize(fade_out(simple_reverb(out, 0.25, 0.8), 0.2), 0.85)


def sfx_coins() -> np.ndarray:
    """Coins landing in a pile: quick, uneven metal clinks."""
    out = np.zeros(int(0.75 * SR))
    for i in range(9):
        f = 2100 * float(rng.uniform(0.85, 1.3))
        place(out, bell(f, 0.2, 0.05), i * 0.055 + float(rng.uniform(0, 0.02)), 0.5 + 0.05 * i)
    return normalize(fade_out(lp2(simple_reverb(out, 0.12, 0.4), 9000), 0.05), 0.6)


def sfx_challenge_done() -> np.ndarray:
    """A tick: one short low note, one bright one."""
    out = np.zeros(int(0.6 * SR))
    place(out, bell(523.3, 0.2, 0.07), 0.0, 0.7)
    place(out, bell(1046.5, 0.5, 0.2), 0.1, 0.8)
    return normalize(fade_out(simple_reverb(out, 0.15, 0.5), 0.08), 0.65)


def sfx_level_up() -> np.ndarray:
    """A level gained: four quick rising bells into a held bright chord."""
    out = np.zeros(int(1.6 * SR))
    place(out, np.sin(exp_sweep_phase(130, 50, 0.4)) * env_exp(0.4, 0.12), 0.0, 0.9)
    for i, f in enumerate((523.3, 659.3, 784.0, 1046.5)):
        place(out, bell(f, 0.8, 0.25), i * 0.075, 0.5)
    for f in (1046.5, 1318.5, 1568.0):
        place(out, bell(f, 1.2, 0.45), 0.32, 0.3)
    return normalize(fade_out(simple_reverb(out, 0.25, 0.7), 0.2), 0.8)


def sfx_mastery_up() -> np.ndarray:
    """A hero mastered further: a deep gong with two warm notes on top."""
    out = np.zeros(int(1.5 * SR))
    place(out, bell(130.8, 1.4, 0.55), 0.0, 0.9)
    place(out, bell(392.0, 1.0, 0.35), 0.08, 0.5)
    place(out, bell(587.3, 1.2, 0.45), 0.24, 0.55)
    return normalize(fade_out(simple_reverb(out, 0.28, 0.8), 0.2), 0.8)


def sfx_trophies() -> np.ndarray:
    """Trophies counting up: small cups ringing higher and higher."""
    out = np.zeros(int(0.9 * SR))
    for i, f in enumerate((784.0, 880.0, 987.8, 1174.7, 1318.5)):
        place(out, bell(f, 0.4, 0.1), i * 0.085, 0.35 + 0.08 * i)
    return normalize(fade_out(simple_reverb(out, 0.18, 0.5), 0.1), 0.65)


def sfx_mvp() -> np.ndarray:
    """The MVP ribbon stamped on: a metal clang and a sparkle."""
    out = np.zeros(int(1.1 * SR))
    place(out, np.sin(exp_sweep_phase(180, 60, 0.3)) * env_exp(0.3, 0.07), 0.0, 1.0)
    place(out, bell(698.5, 0.7, 0.2), 0.0, 0.6)
    for i, f in enumerate((2093.0, 2637.0, 3136.0, 4186.0)):
        place(out, bell(f, 0.4, 0.12), 0.1 + i * 0.05, 0.16)
    return normalize(fade_out(simple_reverb(out, 0.25, 0.7), 0.15), 0.7)


# --- Daily side game (D-063) -------------------------------------------------------
# Own random generator, for the same reason as the ability sounds.
tt_rng = np.random.default_rng(63)


def tt_noise(dur: float) -> np.ndarray:
    return tt_rng.uniform(-1, 1, int(dur * SR))


def sfx_tt_land() -> np.ndarray:
    """A heavy token clacking onto the others."""
    out = np.zeros(int(0.3 * SR))
    place(out, np.sin(exp_sweep_phase(260, 110, 0.2)) * env_exp(0.2, 0.035), 0.0, 1.0)
    place(out, bell(1250.0, 0.2, 0.025), 0.0, 0.35)
    place(out, lp2(tt_noise(0.06), 3500) * env_exp(0.06, 0.01), 0.0, 0.7)
    return normalize(fade_out(out, 0.04), 0.75)


def sfx_tt_pop() -> np.ndarray:
    """One token smashing: a bright knock with a little debris. Pitched up along a chain."""
    out = np.zeros(int(0.4 * SR))
    place(out, np.sin(exp_sweep_phase(420, 190, 0.25)) * env_exp(0.25, 0.05), 0.0, 0.9)
    place(out, bell(880.0, 0.35, 0.09), 0.0, 0.5)
    place(out, highpass_fast(tt_noise(0.12), 2200) * env_exp(0.12, 0.022), 0.0, 0.6)
    for i in range(3):
        place(out, highpass_fast(tt_noise(0.03), 3000) * env_exp(0.03, 0.006), 0.07 + i * 0.045, 0.22)
    return normalize(fade_out(soft_clip(out, 1.5), 0.05), 0.8)


def sfx_tt_tumble() -> np.ndarray:
    """A pile coming loose: a low rumble with knocks that slow down."""
    d = 1.1
    out = lp2(tt_noise(d), 260) * adsr(int(d * SR), 0.03, 0.3, 0.5, 0.5) * 3.0
    at = 0.03
    for i in range(10):
        f = float(tt_rng.uniform(150, 330))
        place(out, np.sin(exp_sweep_phase(f * 1.5, f * 0.7, 0.14)) * env_exp(0.14, 0.03), at, 0.8 - i * 0.05)
        place(out, bell(f * 5, 0.12, 0.02), at, 0.14)
        at += 0.05 + i * 0.011
    return normalize(fade_out(soft_clip(out, 1.6), 0.15), 0.8)


def sfx_tt_push() -> np.ndarray:
    """The stone wall grinding one step in and stopping with a thud."""
    d = 0.95
    t = t_axis(d)
    grind = lp2(tt_noise(d), 700) * (0.6 + 0.4 * np.sin(2 * np.pi * 19 * t)) * adsr(int(d * SR), 0.05, 0.1, 0.9, 0.3) * 2.2
    grind[int(0.5 * SR):] *= np.exp(-(t[int(0.5 * SR):] - 0.5) / 0.06)
    place(grind, np.sin(exp_sweep_phase(95, 38, 0.45)) * env_exp(0.45, 0.11), 0.47, 1.6)
    return normalize(fade_out(soft_clip(grind, 1.8), 0.1), 0.85)


def music_tumble() -> np.ndarray:
    # Quick and playful: Dm Bb F C, 122 bpm, 12 bars
    chords = [[62, 65, 69], [58, 62, 65], [53, 57, 60], [60, 64, 67]]
    phrase = [(0, 0.5, 81), (0.75, 0.5, 81), (1.5, 0.5, 77), (2, 1, 79), (3, 1, 81),
              (4, 0.5, 77), (4.75, 0.5, 77), (5.5, 0.5, 74), (6, 2, 77),
              (8, 0.5, 72), (8.75, 0.5, 74), (9.5, 0.5, 77), (10, 1, 76), (11, 1, 72),
              (12, 1.5, 79), (13.5, 0.5, 77), (14, 2, 76)]
    lead_line = [(bar_ * 4 + s, d, n_) for bar_ in (4, 8) for s, d, n_ in phrase]
    return music(122, 12, chords, lead_line, 0.9, [0, 2, 4, 2, 1, 2, 3, 2], True)


# --- Battle moments ----------------------------------------------------------------

battle_rng = np.random.default_rng(68)  # its own dice, so older sounds stay the same


def battle_noise(dur: float) -> np.ndarray:
    return battle_rng.uniform(-1, 1, int(dur * SR))


def sfx_smash() -> np.ndarray:
    """A big hit: a deep slam under a stone crack. Played on top of hit_heavy."""
    d = 0.9
    t = t_axis(d)
    slam = np.sin(exp_sweep_phase(135, 34, d)) * env_exp(d, 0.2, 0.002)
    crack = highpass_fast(battle_noise(d), 1200) * env_exp(d, 0.03)
    rubble = lowpass(battle_noise(d), 250 + 3500 * np.exp(-t / 0.08)) * env_exp(d, 0.18, 0.002)
    out = soft_clip(slam * 1.6 + crack * 0.6 + rubble * 0.9, 2.4)
    return normalize(fade_out(simple_reverb(out, 0.2, 0.6), 0.1), 0.9)


def sfx_ko_final() -> np.ndarray:
    """The last knockout: a huge slam, then a long falling rumble for the slow motion."""
    d = 2.4
    t = t_axis(d)
    slam = np.sin(exp_sweep_phase(120, 24, d)) * env_exp(d, 0.55, 0.002)
    second = np.concatenate([np.zeros(int(0.09 * SR)), np.sin(exp_sweep_phase(85, 26, 1.4)) * env_exp(1.4, 0.4)])
    blast = lowpass(battle_noise(d), 160 + 7000 * np.exp(-t / 0.12)) * env_exp(d, 0.7, 0.002)
    drop = np.sin(exp_sweep_phase(620, 48, d)) * env_exp(d, 0.7, 0.05) * 0.3
    ring = sum(np.sin(2 * np.pi * f * t) * a for f, a in ((196, 0.5), (293, 0.3), (467, 0.2))) * env_exp(d, 0.8, 0.01) * 0.3
    out = soft_clip(mix(slam * 1.6, second * 0.9, blast, drop, ring), 2.0)
    return normalize(fade_out(simple_reverb(out, 0.3, 0.9), 0.4), 0.92)


def sfx_triumph() -> np.ndarray:
    """The winner's moment: two drum hits, then a held brass chord that opens up."""
    n = int(3.4 * SR)
    out = np.zeros(n)
    for at, gain in ((0.0, 0.7), (0.16, 0.7), (0.32, 1.0)):
        drum = np.sin(exp_sweep_phase(130, 48, 0.7)) * env_exp(0.7, 0.2) + lp2(battle_noise(0.7), 900) * env_exp(0.7, 0.05) * 0.6
        place(out, drum, at, gain)

    def brass(notes: list[float], dur: float) -> np.ndarray:
        t = t_axis(dur)
        x = np.zeros(len(t))
        for f in notes:
            vib = 1 + 0.004 * np.sin(2 * np.pi * 5.2 * t) * np.clip(t / 0.6, 0, 1)
            for detune in (0.997, 1.0, 1.004):
                x += saw(2 * np.pi * np.cumsum(f * detune * vib) / SR)
        x = lowpass(x / (len(notes) * 3), 500 + 3600 * np.clip(t / 0.12, 0, 1) * np.exp(-t / 1.6))
        return x * adsr(len(t), 0.02, 0.15, 0.75, min(0.9, dur * 0.4))

    place(out, brass([196.0, 293.7, 392.0], 0.15), 0.0, 1.0)
    place(out, brass([220.0, 329.6, 440.0], 0.15), 0.16, 1.0)
    place(out, brass([130.8, 261.6, 392.0, 523.3, 659.3], 2.7), 0.32, 1.5)
    for i, f in enumerate((1046.5, 1318.5, 1568.0, 2093.0)):
        place(out, bell(f, 1.6, 0.5), 0.42 + i * 0.09, 0.14)
    return normalize(fade_out(simple_reverb(soft_clip(out, 1.3), 0.28, 0.9), 0.4), 0.88)


SFX = {
    "ui_click": sfx_ui_click,
    "ui_back": sfx_ui_back,
    "ui_select": sfx_ui_select,
    "ui_confirm": sfx_ui_confirm,
    "launch": sfx_launch,
    "aim_tick": sfx_aim_tick,
    "hit_light": lambda: sfx_hit(False),
    "hit_heavy": lambda: sfx_hit(True),
    "wall": sfx_wall,
    "bumper": sfx_bumper,
    "ko": sfx_ko,
    "count": sfx_count,
    "go": sfx_go,
    "victory": sfx_victory,
    "defeat": sfx_defeat,
    "reward": sfx_reward,
    "reward_big": sfx_reward_big,
    "coins": sfx_coins,
    "challenge_done": sfx_challenge_done,
    "level_up": sfx_level_up,
    "mastery_up": sfx_mastery_up,
    "trophies": sfx_trophies,
    "mvp": sfx_mvp,
    "ab_power": sfx_ab_power,
    "ab_charge": sfx_ab_charge,
    "ab_zap": sfx_ab_zap,
    "ab_freeze": sfx_ab_freeze,
    "ab_fire": sfx_ab_fire,
    "ab_splat": sfx_ab_splat,
    "ab_boom": sfx_ab_boom,
    "ab_warp": sfx_ab_warp,
    "ab_buzz": sfx_ab_buzz,
    "ab_heal": sfx_ab_heal,
    "ab_magic": sfx_ab_magic,
    "ab_shield": sfx_ab_shield,
    "ab_wind": sfx_ab_wind,
    "smash": sfx_smash,
    "ko_final": sfx_ko_final,
    "triumph": sfx_triumph,
    "tt_land": sfx_tt_land,
    "tt_pop": sfx_tt_pop,
    "tt_tumble": sfx_tt_tumble,
    "tt_push": sfx_tt_push,
}

MUSIC = {
    "music_menu": music_menu,
    "music_battle": music_battle,
    "music_tumble": music_tumble,
}


def main() -> None:
    only = set(sys.argv[1:])
    print("Sound effects:")
    for name, fn in SFX.items():
        if not only or name in only:
            write_ogg(name, fn())
    print("Music:")
    for name, fn in MUSIC.items():
        if not only or name in only:
            write_ogg(name, fn(), quality=4)


if __name__ == "__main__":
    main()
