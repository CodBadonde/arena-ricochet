"""The mixing desk behind tools/audio/build_audio.py: loads recordings, plays
instruments, layers them and masters the result. See docs/AUDIO.md."""

from __future__ import annotations

import os
import shutil
import struct
import subprocess
import tempfile
from functools import lru_cache

import numpy as np
from scipy.signal import butter, fftconvolve, resample_poly, sosfilt, sosfiltfilt

SR = 44100
HERE = os.path.dirname(os.path.abspath(__file__))
SOURCES = os.path.join(HERE, "sources")
SOUNDFONT = os.environ.get("SOUNDFONT", "/usr/share/sounds/sf2/MuseScore_General_Full.sf2")


def db(x: float) -> float:
    return 10.0 ** (x / 20.0)


def secs(t: float) -> int:
    return int(round(t * SR))


# --- Loading -----------------------------------------------------------------------

def decode(path: str) -> np.ndarray:
    raw = subprocess.run(["ffmpeg", "-v", "error", "-i", path, "-ac", "2", "-ar", str(SR), "-f", "f32le", "-"],
                         check=True, capture_output=True).stdout
    return np.frombuffer(raw, np.float32).reshape(-1, 2).astype(np.float64)


@lru_cache(maxsize=None)
def recording(name: str) -> np.ndarray:
    """A recording from tools/audio/sources, silence before its start cut off, peak at 1."""
    for ext in (".flac", ".mp3"):
        path = os.path.join(SOURCES, name + ext)
        if os.path.exists(path):
            x = decode(path)
            loud = np.flatnonzero(np.abs(x).max(axis=1) > 0.01 * np.abs(x).max())
            x = x[max(0, loud[0] - 40):]
            return x / np.abs(x).max()
    raise FileNotFoundError(name)


# --- Tools -------------------------------------------------------------------------

def filt(x: np.ndarray, kind: str, freq: float | tuple[float, float], order: int = 2) -> np.ndarray:
    return sosfilt(butter(order, freq, kind, fs=SR, output="sos"), x, axis=0)


def repitch(x: np.ndarray, semis: float) -> np.ndarray:
    """Plays faster or slower, like tape: higher is also shorter."""
    if abs(semis) < 0.01:
        return x
    rate = 2.0 ** (semis / 12.0)
    n = int(len(x) / rate)
    if rate > 1.05:
        x = sosfiltfilt(butter(6, min(0.95, 0.92 / rate), "low", output="sos"), x, axis=0) if len(x) > 60 else x
    at = np.arange(n) * rate
    return np.stack([np.interp(at, np.arange(len(x)), x[:, c]) for c in range(2)], axis=1)


def fade(x: np.ndarray, into: float = 0.0, out: float = 0.0) -> np.ndarray:
    x = x.copy()
    a, b = min(len(x), secs(into)), min(len(x), secs(out))
    if a:
        x[:a] *= np.sin(np.linspace(0, np.pi / 2, a))[:, None]
    if b:
        x[len(x) - b:] *= np.cos(np.linspace(0, np.pi / 2, b))[:, None]
    return x


def pan(x: np.ndarray, p: float) -> np.ndarray:
    a = (p + 1) * np.pi / 4
    return x * np.array([np.cos(a), np.sin(a)]) * np.sqrt(2)


def widen(x: np.ndarray, amount: float) -> np.ndarray:
    """More (or less) difference between left and right, low end kept in the middle."""
    mid, side = x.mean(axis=1), (x[:, 0] - x[:, 1]) / 2
    side = filt(side, "high", 180.0) * amount
    return np.stack([mid + side, mid - side], axis=1)


@lru_cache(maxsize=None)
def _room(decay: float, tone: float, pre: float) -> np.ndarray:
    """An impulse response: a few early bounces, then a stereo tail that darkens."""
    rng = np.random.default_rng(int(decay * 1000 + tone))
    n = secs(decay * 1.4)
    t = np.arange(n) / SR
    out = np.zeros((n, 2))
    for lo, hi, k in ((150, 700, 1.0), (700, 2800, 0.85), (2800, min(tone, 15000), 0.5)):
        band = filt(rng.normal(size=(n, 2)), "band", (lo, hi))
        out += band * np.exp(-6.9 * t / (decay * k))[:, None]
    out *= np.clip(t / 0.012, 0, 1)[:, None]
    for i in range(9):
        at = secs(0.004 + 0.005 * i + rng.uniform(0, 0.004))
        if at < n:
            out[at, i % 2] += (2.2 - 0.2 * i) * rng.choice([-1, 1])
    out = np.concatenate([np.zeros((secs(pre), 2)), out])
    return out / np.sqrt((out ** 2).sum(axis=0).mean())


def reverb(x: np.ndarray, amount: float, decay: float = 0.9, tone: float = 7000.0, pre: float = 0.008) -> np.ndarray:
    ir = _room(decay, tone, pre)
    src = filt(x, "high", 220.0)
    wet = np.stack([fftconvolve(src[:, c], ir[:, c]) for c in range(2)], axis=1)
    return add(x, wet * amount)


def add(*parts: np.ndarray) -> np.ndarray:
    out = np.zeros((max(len(p) for p in parts), 2))
    for p in parts:
        out[:len(p)] += p
    return out


def put(track: np.ndarray, x: np.ndarray, at: float, gain: float = 1.0) -> None:
    i = secs(at)
    j = 0
    if i < 0:
        i, j = 0, -i
    seg = x[j:j + max(0, len(track) - i)]
    track[i:i + len(seg)] += seg * gain


def drive(x: np.ndarray, amount: float) -> np.ndarray:
    """Soft saturation with 2x oversampling, so it thickens without fizzing."""
    if amount <= 0:
        return x
    up = resample_poly(x, 2, 1, axis=0)
    up = np.tanh(up * (1 + amount)) / np.tanh(1 + amount)
    return resample_poly(up, 1, 2, axis=0)[:len(x)]


def phone_bass(x: np.ndarray, amount: float = 0.6) -> np.ndarray:
    """Phone speakers play almost nothing under 250 Hz. This adds the overtones of
    the deep part, which the ear hears as that deep note, so hits still feel heavy."""
    low = filt(x, "low", 170.0, 3)
    peak = np.abs(low).max()
    if peak < 1e-4:
        return x
    grit = np.tanh(low / peak * 5.0) + 0.5 * np.abs(low / peak)
    grit = filt(filt(grit, "high", 230.0, 3), "low", 1100.0)
    return x + grit * peak * amount


def compress(x: np.ndarray, threshold_db: float, ratio: float, attack: float = 0.004, release: float = 0.09) -> np.ndarray:
    level = np.abs(x).max(axis=1)
    hop = 32
    peaks = np.maximum.reduceat(level, np.arange(0, len(level), hop))
    up, down = np.exp(-hop / (attack * SR)), np.exp(-hop / (release * SR))
    env = np.empty(len(peaks))
    e = 0.0
    for i, p in enumerate(peaks):
        k = up if p > e else down
        e = k * e + (1 - k) * p
        env[i] = e
    over = np.maximum(0.0, 20 * np.log10(np.maximum(env, 1e-6)) - threshold_db)
    gain = 10 ** (-over * (1 - 1 / ratio) / 20)
    return x * np.interp(np.arange(len(x)), np.arange(len(gain)) * hop, gain)[:, None]


def limit(x: np.ndarray, ceiling: float = 0.93) -> np.ndarray:
    """Look-ahead limiter: catches peaks smoothly instead of cutting them flat."""
    from scipy.ndimage import maximum_filter1d, uniform_filter1d
    level = np.abs(x).max(axis=1)
    need = np.minimum(1.0, ceiling / np.maximum(maximum_filter1d(level, 221), 1e-9))
    return np.clip(x * uniform_filter1d(need, 221)[:, None], -ceiling, ceiling)


_K = None


def loudness(x: np.ndarray, window: float = 0.1) -> float:
    """The loudest moment (LUFS over a short window): what a short sound feels like."""
    global _K
    if _K is None:
        _K = np.concatenate([butter(1, 60, "high", fs=SR, output="sos")])
    y = sosfilt(_K, x, axis=0)
    y = y + 0.58 * filt(y, "high", 1700.0, 1)  # roughly the K-weighting shelf
    p = (y ** 2).sum(axis=1)
    n = min(len(p), secs(window))
    c = np.concatenate([[0.0], np.cumsum(p)])
    return float(-0.691 + 10 * np.log10(np.max(c[n:] - c[:-n]) / secs(window) + 1e-12))


def master(x: np.ndarray, target: float, sat: float = 0.0, bass: float = 0.0, low_cut: float = 32.0,
           tail: float = 0.05) -> np.ndarray:
    """The last step for every effect: overtones, saturation, and one loudness scale."""
    x = filt(x, "high", low_cut)
    x = x / max(np.abs(x).max(), 1e-9)
    if bass:
        x = phone_bass(x, bass)
        x = x / np.abs(x).max()
    x = drive(x, sat)
    for _ in range(12):  # a phone must keep most of it: lift what its speaker can play
        if loudness(filt(x, "high", 300.0, 4)) - loudness(x) > -PHONE_LOSS:
            break
        x = x + filt(x, "high", 300.0) * 0.3
    quiet = np.abs(x).max(axis=1) > db(-58) * np.abs(x).max()
    x = x[:min(len(x), np.flatnonzero(quiet)[-1] + secs(0.02))]
    x = fade(x, 0.0, min(tail, len(x) / SR * 0.5))
    for _ in range(3):  # the limiter eats a little, so go round again
        x = limit(x * db(min(target - loudness(x), 14.0)))
    return x


# --- Instruments ---------------------------------------------------------------------

PHONE_LOSS = 5.5  # dB a sound may lose on a small speaker (nothing under 300 Hz)

Note = tuple[float, float, float, float]  # start (beats), length (beats), key, strength 0..1


def _varlen(n: int) -> bytes:
    out = [n & 0x7F]
    while n > 0x7F:
        n >>= 7
        out.append((n & 0x7F) | 0x80)
    return bytes(reversed(out))


_cache: dict = {}


def play(program: int, notes: list[Note], bpm: float, bank: int = 0, drums: bool = False, tail: float = 2.0) -> np.ndarray:
    """Plays notes on a sampled instrument (General MIDI numbers, from 0)."""
    key = (program, tuple(notes), bpm, bank, drums)
    if key in _cache:
        return _cache[key].copy()
    ppq = 960
    ch = 9 if drums else 0
    events: list[tuple[int, int, bytes]] = [(0, 0, bytes([0xB0 | ch, 0, bank])), (0, 1, bytes([0xC0 | ch, program])),
                                            (0, 1, bytes([0xB0 | ch, 91, 0])), (0, 1, bytes([0xB0 | ch, 93, 0]))]
    for start, length, k, vel in notes:
        a = max(0, round(start * ppq))
        b = max(a + 30, round((start + length) * ppq))
        events.append((a, 3, bytes([0x90 | ch, int(k), int(np.clip(vel * 127, 1, 127))])))
        events.append((b, 2, bytes([0x80 | ch, int(k), 0])))
    events.sort(key=lambda e: (e[0], e[1]))
    data = b"\x00\xff\x51\x03" + int(60_000_000 / bpm).to_bytes(3, "big")
    now = 0
    for at, _, msg in events:
        data += _varlen(at - now) + msg
        now = at
    data += b"\x00\xff\x2f\x00"
    with tempfile.TemporaryDirectory() as tmp:
        mid, wav = os.path.join(tmp, "a.mid"), os.path.join(tmp, "a.wav")
        with open(mid, "wb") as f:
            f.write(b"MThd" + struct.pack(">IHHH", 6, 0, 1, ppq) + b"MTrk" + struct.pack(">I", len(data)) + data)
        subprocess.run(["fluidsynth", "-ni", "-q", "-R", "0", "-C", "0", "-g", "0.6", "-r", str(SR), "-O", "s24",
                        "-F", wav, SOUNDFONT, mid], check=True, capture_output=True)
        x = decode(wav)
    n = secs(max(s + l for s, l, _, _ in notes) * 60 / bpm + tail)
    x = add(x, np.zeros((n, 2)))[:n]
    _cache[key] = x
    return x.copy()


def tone(freqs: np.ndarray, shape: str = "sine", detune: float = 0.0) -> np.ndarray:
    """A synthesised voice following a pitch curve (one frequency per sample), stereo."""
    sides = []
    for d in (-detune, detune):
        ph = 2 * np.pi * np.cumsum(freqs * 2 ** (d / 1200)) / SR
        if shape == "sine":
            sides.append(np.sin(ph))
        else:  # band-limited saw or square: overtones up to 16 kHz only
            y = np.zeros(len(freqs))
            top = int(min(60, 16000 / max(freqs.min(), 20)))
            for k in range(1, top + 1, 1 if shape == "saw" else 2):
                y += np.where(freqs * k < 16000, np.sin(ph * k) / k, 0.0)
            sides.append(y * 0.6)
    return np.stack(sides, axis=1)


def glide(a: float, b: float, dur: float, curve: float = 1.0) -> np.ndarray:
    return a * (b / a) ** (np.linspace(0, 1, secs(dur)) ** curve)


def decay(dur: float, time: float, attack: float = 0.002) -> np.ndarray:
    t = np.arange(secs(dur)) / SR
    return (np.exp(-t / time) * np.clip(t / attack, 0, 1))[:, None]


def swell(dur: float, peak: float = 0.5, power: float = 1.5) -> np.ndarray:
    k = np.linspace(0, 1, secs(dur))
    return (np.where(k < peak, k / peak, (1 - k) / (1 - peak)) ** power)[:, None]


def air(dur: float, seed: int) -> np.ndarray:
    return np.random.default_rng(seed).normal(size=(secs(dur), 2)) * 0.3


# --- Output ---------------------------------------------------------------------------

def write_ogg(path: str, x: np.ndarray, quality: float = 5) -> None:
    x = np.clip(x, -1, 1).astype("<f4")
    subprocess.run(["ffmpeg", "-y", "-v", "error", "-f", "f32le", "-ar", str(SR), "-ac", "2", "-i", "-",
                    "-c:a", "libvorbis", "-q:a", str(quality), "-map_metadata", "-1", "-fflags", "+bitexact",
                    "-flags:a", "+bitexact", path], input=x.tobytes(), check=True)


def have_instruments() -> bool:
    return shutil.which("fluidsynth") is not None and os.path.exists(SOUNDFONT)
