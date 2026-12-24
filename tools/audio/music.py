"""The music: three original tracks, played on sampled instruments. See docs/AUDIO.md.

Everything is in D minor or F major, the key the jingles and rewards use too."""

from __future__ import annotations

from functools import lru_cache

import numpy as np

from mixkit import (SR, add, air, compress, db, decay, drive, fade, filt, glide, limit, loudness, pan, play, put,
                    recording, repitch, reverb, secs, swell, tone, widen)

STEP = {"C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11}


def key(name: str) -> int:
    """"Bb3" to a key number (C4 is 60)."""
    return STEP[name[0]] + 12 * (int(name[-1]) + 1) + name.count("#") - name[1:-1].count("b")


def tune(text: str, start: float = 0.0, vel: float = 0.85, up: int = 0, gate: float = 0.92) -> list:
    """"D4/1 F4+A4/.5 -/.5!": notes with lengths in beats, - is a rest, ! an accent, | is ignored."""
    out, at = [], start
    for word in text.replace("|", " ").split():
        name, length = word.split("/")
        loud = length.endswith("!")
        beats = float(length.rstrip("!"))
        if name != "-":
            out += [(at, beats * gate, key(k) + up, min(1.0, vel + (0.13 if loud else 0))) for k in name.split("+")]
        at += beats
    return out


def human(notes: list, seed: int, time: float = 0.012, vel: float = 0.06) -> list:
    rng = np.random.default_rng(seed)
    return [(max(0, s + rng.normal(0, time)), l, k, float(np.clip(v + rng.normal(0, vel), 0.1, 1))) for s, l, k, v in notes]


# Seconds each instrument takes to speak. Played that much early, so it lands on the beat.
LATE = {44: 0.045, 45: 0.045, 48: 0.055, 56: 0.012, 57: 0.03, 60: 0.02, 61: 0.018, 52: 0.06}
CELLOS = {key(n) + 12: n for n in ("C1", "E1", "G1", "B1", "D2", "F2", "A2", "C3", "E3", "G3", "B3", "D4", "F4")}


def cellos(song: "Song", bus: str, notes: list, g: float = 0.0, p: float = 0.0) -> None:
    """A recorded cello section playing short, bouncing notes: two takes of each, soft and hard."""
    out = song.bus(bus)
    for i, (s, _, k, v) in enumerate(notes):
        base = min(CELLOS, key=lambda c: abs(c - k))
        x = recording("vsco/spic_%s_v%d_RR%d" % (CELLOS[base], 2 if v > 0.6 else 1, 1 + i % 2))
        put(out, pan(repitch(x, k - base), p), song.groove(s) * song.beat - 0.012, db(g) * v ** 1.5)


class Song:
    def __init__(self, bpm: float, bars: int, swing: float = 0.0):
        self.bpm, self.bars, self.swing = bpm, bars, swing
        self.beat = 60 / bpm
        self.n = secs(bars * 4 * self.beat)
        self.buses: dict[str, np.ndarray] = {}

    def bus(self, name: str) -> np.ndarray:
        if name not in self.buses:
            self.buses[name] = np.zeros((self.n + secs(4), 2))
        return self.buses[name]

    def groove(self, b: float) -> float:
        """Every second sixteenth a little late."""
        return b + (self.swing * 0.25 if round(b * 4) % 2 else 0.0)

    def part(self, bus: str, program: int, notes: list, g: float = 0.0, p: float = 0.0, hp: float = 0, lp: float = 0,
             bank: int = 0, seed: int = 1) -> None:
        if not notes:
            return
        notes = human([(self.groove(s), l, k, v) for s, l, k, v in notes], seed)
        x = play(program, notes, self.bpm, bank=bank, tail=3.0)
        if hp:
            x = filt(x, "high", hp)
        if lp:
            x = filt(x, "low", lp)
        put(self.bus(bus), pan(x, p) if p else x, -LATE.get(program, 0.0), db(g))

    def hit(self, bus: str, x: np.ndarray, beats: list[float], g: float = 0.0, vary: float = 1.0, seed: int = 2) -> None:
        rng = np.random.default_rng(seed)
        for b in beats:
            put(self.bus(bus), x, self.groove(b) * self.beat, db(g + rng.uniform(-vary, vary * 0.3)))

    def pump(self, beats: list[float], depth: float = 0.5, back: float = 0.18) -> np.ndarray:
        """The rest of the band steps back for a moment on every kick."""
        env = np.ones(self.n + secs(4))
        n = secs(back)
        dip = 1 - depth * (1 - np.linspace(0, 1, n)) ** 1.6
        for b in beats:
            i = secs(self.groove(b) * self.beat)
            m = min(n, len(env) - i)
            env[i:i + m] = np.minimum(env[i:i + m], dip[:m])
        return env[:, None]

    def loop(self, x: np.ndarray) -> np.ndarray:
        """Folds what rings past the end back over the start, so the loop has no seam."""
        out = x[:self.n].copy()
        out[:len(x) - self.n] += x[self.n:]
        return out


def finish(x: np.ndarray, target: float) -> np.ndarray:
    """Glue and level. Run over the loop twice and keep the second pass: no seam."""
    n = len(x)
    y = np.concatenate([x, x])
    y = filt(y, "high", 34)
    y = y / np.sqrt((y ** 2).mean()) * db(-17)
    y = compress(y, -17, 2.2, 0.02, 0.16)
    y = y + filt(y, "high", 5500, 1) * 0.22  # a little air
    y = drive(y * 1.1, 0.35)
    y = limit(y * db(target - loudness(y, 3.0)))
    return y[n:]


# --- Drums ----------------------------------------------------------------------------------

@lru_cache(maxsize=None)
def kit(name: str) -> np.ndarray:
    P, K, W = "sonicpi/", "kenney/", "wyzowl/"
    r = recording
    if name == "kick":
        x = add(r(P + "bd_haus") * 0.9, r(P + "bd_fat") * 0.5, r(W + "click-rocker-firm") * 0.25)
        return drive(filt(x, "high", 35), 0.8)
    if name == "softkick":
        return add(r(P + "bd_fat") * 0.8, r(P + "drum_bass_soft") * 0.4)
    if name == "snare":
        x = add(r(P + "drum_snare_hard") * 0.8, r(P + "elec_hi_snare") * 0.3, r(W + "click-clap-firm") * 0.6)
        return drive(reverb(x, 0.07, 0.5), 0.7)
    if name == "clap":
        return reverb(add(r(W + "click-clap-firm"), r(W + "click-clap-medium") * 0.6, r(P + "perc_snap") * 0.3), 0.10, 0.6)
    if name == "snap":
        return reverb(add(r(W + "click-snap-firm"), pan(r(W + "click-snap-medium"), 0.5) * 0.7), 0.09, 0.6)
    if name == "hat":
        return filt(r(P + "drum_cymbal_closed"), "high", 5000)
    if name == "openhat":
        return fade(filt(r(P + "drum_cymbal_open"), "high", 5000)[:secs(0.28)], 0, 0.2)
    if name == "crash":
        return add(r(P + "drum_cymbal_hard"), pan(r(P + "drum_splash_hard"), 0.4) * 0.5)
    if name == "stone":  # two stones knocked together: the game's own drum
        return filt(add(r(K + "impactMining_001") * 0.7, r(W + "impact-medium-hard")), "high", 300)
    if name == "stomp":
        return add(r(W + "impact-deep-firm")[:secs(0.5)], r(K + "impactPlank_medium_001") * 0.4)
    if name == "shaker":
        x = filt(air(0.09, 5), "band", (5500, 12000))
        return x * swell(0.09, 0.35, 1.2) * 2
    if name == "bigdrum":
        return fade(r(W + "cinematic-drum-big")[:secs(1.3)], 0, 0.5)
    if name == "rise":
        return r(W + "riser-2s-strong")
    raise KeyError(name)


def every(pattern: str, bars: range, step: float = 0.25) -> list[float]:
    """"x---x---" is a bar in sixteenths; the pattern repeats over the bars."""
    out = []
    for i, b in enumerate(bars):
        size = int(4 / step)
        cut = pattern[(i * size) % len(pattern):][:size]
        out += [b * 4 + j * step for j, c in enumerate(cut) if c == "x"]
    return out


def synth_bass(song: Song, notes: list, bright: float, g: float) -> None:
    out = song.bus("bass")
    for s, l, k, v in notes:
        d = l * song.beat
        f = np.full(secs(d + 0.05), 440 * 2 ** ((k - 69) / 12))
        env = fade(np.ones((len(f), 2)), 0.003, 0.05)
        saw = tone(f, "saw", 6)
        t = np.arange(len(f))[:, None] / SR
        x = filt(saw, "low", 380) + filt(filt(saw, "high", 380), "low", bright) * (0.25 + 0.75 * np.exp(-t / 0.09))
        put(out, drive(x * env, 1.2) * v + tone(f) * env * 0.5 * v, song.groove(s) * song.beat, db(g))


def mixdown(song: Song, kicks: list[float], levels: dict[str, tuple[float, float, float]]) -> np.ndarray:
    """levels: bus -> (loudness, reverb, how much it gives way to the kick). Loudness is
    measured where a phone speaker plays, at the bus's busiest moment."""
    out = np.zeros((song.n + secs(4), 2))
    for name, (level, room, give) in levels.items():
        x = song.buses[name]
        g = level - loudness(filt(x, "band", (300, 5000)), 3.0)
        if give:
            x = x * song.pump(kicks, give)
        if room:
            x = reverb(x, room, 1.5)[:len(out)]
        out[:len(x)] += x * db(g)
    return song.loop(out)


# --- Battle ------------------------------------------------------------------------------------

BATTLE_BPM = 138


def battle_parts() -> tuple[Song, list[float]]:
    """D minor, driving. Riff, tune, lift, then drums alone before it comes round again."""
    s = Song(BATTLE_BPM, 32)
    A, A2, B, C = range(0, 8), range(8, 16), range(16, 24), range(24, 32)

    # The riff everything hangs on: low brass, guitar and strings together
    riff = "D2/.75! D2/.25 -/.5 D2/.5 F2/.75! D2/.25 G2/.5 F2/.5 | D2/.75! D2/.25 -/.5 D2/.5 C2/.75! C2/.25 C2/.5 A1/.5"
    riff_b = "Bb1/.75! Bb1/.25 -/.5 Bb1/.5 D2/.75! Bb1/.25 F2/.5 D2/.5 | C2/.75! C2/.25 -/.5 C2/.5 E2/.75! C2/.25 G2/.5 E2/.5 | " \
             "D2/.75! D2/.25 -/.5 D2/.5 F2/.75! D2/.25 A2/.5 F2/.5 | D2/.75! D2/.25 -/.5 D2/.5 C2/.75! C2/.25 A1/.5 A1/.5"
    low: list = []
    for i in range(4):
        low += tune(riff, i * 8) + tune(riff, 32 + i * 8)
    low += tune(riff_b, 64) + tune(riff_b, 80)
    quiet_low = tune("D2/4 D2/4 Bb1/4 C2/4", 96, 0.7) + tune("D2/2 D2/2 F2/2 F2/2 G2/2 G2/2 A2/1 A2/1 A2/1 A2/1", 112, 0.85)
    synth_bass(s, low + quiet_low, 1500, -9)
    s.part("riff", 57, [(a, l * .8, k + 12, v) for a, l, k, v in low], -2, -0.15)
    s.part("riff", 30, [(a, l * .7, k + 12, v * .8) for a, l, k, v in low] + [(a, l * .7, k + 19, v * .7) for a, l, k, v in low], -11, 0.25, hp=160, lp=4500)
    s.part("riff", 48, [(a, l * .6, k + 24, v) for a, l, k, v in low], -3, 0.2)

    # Strings running underneath in sixteenths
    chords = {"Dm": "D4 A4 F4 A4", "Bb": "D4 Bb4 F4 Bb4", "C": "E4 C5 G4 C5", "Gm": "D4 Bb4 G4 Bb4", "A": "E4 C#5 A4 C#5", "F": "F4 C5 A4 C5"}
    prog = ["Dm"] * 4 + ["Dm", "Dm", "Bb", "C"] + ["Dm", "Dm", "Bb", "C", "Dm", "Gm", "Bb", "A"] + ["Bb", "C", "Dm", "Dm", "Bb", "C", "Dm", "A"] + ["Dm", "Dm", "Bb", "C", "Dm", "F", "Gm", "A"]
    run = []
    for b, c in enumerate(prog):
        ks = [key(k) for k in chords[c].split()]
        for j in range(16):
            run.append((b * 4 + j / 4, 0.17, ks[j % 4], 0.78 if j % 4 == 0 else (0.62 if j % 4 == 2 else 0.5)))
    cellos(s, "strings", run, 0, -0.3)
    s.part("strings", 45, [n for n in run if n[0] >= 32], -8, 0.4)
    cellos(s, "strings", [(a, l, k + 24, v) for a, l, k, v in low], 1, 0.3)

    # The tune, on horns, then higher with trumpets
    hook = "D4/1.5! F4/.5 A4/1! G4/.5 F4/.5 | G4/.75 F4/.25 D4/3 | D4/1.5! F4/.5 A4/1! C5/.5 A4/.5 | G4/1 E4/.5 F4/.5 G4/2 | " \
           "D5/1.5! C5/.5 A4/1! F4/.5 G4/.5 | Bb4/.75 A4/.25 G4/3 | F4/1 G4/.5 A4/.5 Bb4/1 D5/1 | C#5/1.5! A4/.5 E4/2"
    s.part("tune", 60, tune(hook, 32), 3)
    s.part("tune", 61, tune(hook, 32, 0.75), -3, 0.15)
    lift = "F5/1.5! D5/.5 Bb4/1 D5/1 | E5/1.5! C5/.5 G4/1 C5/1 | D5/.75! E5/.25 F5/1 A5/2! | G5/.5 F5/.5 E5/.5 F5/.5 D5/2 | " \
           "F5/1.5! D5/.5 Bb4/1 D5/1 | E5/1.5! G5/.5 C5/1 E5/1 | F5/.75! E5/.25 D5/1 A4/1 D5/1 | E5/1.5! F5/.5 E5/1 C#5/1"
    s.part("tune", 56, tune(lift, 64, 0.8), 0, -0.1)
    s.part("tune", 60, tune(lift, 64, 0.9, -12), 3)
    s.part("tune", 48, tune(lift, 64, 0.8), -2, 0.2)

    # Choir and held brass behind the lift
    pads = {"Bb": "Bb3 D4 F4", "C": "C4 E4 G4", "Dm": "A3 D4 F4", "A": "A3 C#4 E4", "Gm": "G3 Bb3 D4", "F": "A3 C4 F4"}
    held = [(b * 4, 3.9, key(k), 0.7) for b in list(B) + list(C) for k in pads[prog[b]].split()]
    s.part("pad", 52, held, -1)
    s.part("pad", 48, held, -7)
    stab = [(b * 4 + o, 0.22, key(k) + 12, 0.95) for b in list(A)[4:] + list(A2) for o in ((3.0, 3.5) if b % 2 else (1.0,)) for k in pads[prog[b]].split()]
    s.part("riff", 61, stab, -4, 0.1)

    # Drums
    kicks = every("x---x---x---x-x-", A) + every("x---x---x-x-x---", A2) + every("x-----x-x---x---", B) + every("x---------------", range(24, 28)) + every("x---x---x---x---", range(28, 31)) + [124, 124.5, 125, 125.5]
    snares = every("----x-------x---", A) + every("----x-------x--x", A2) + every("----x-------x---", B) + every("----x-------x---", range(28, 31)) + [126, 126.25, 126.5, 126.75, 127, 127.25, 127.5, 127.75]
    s.hit("drums", kit("kick"), kicks, -5)
    s.hit("drums", kit("snare"), snares, -9)
    s.hit("tops", kit("hat"), every("x-x-x-x-x-x-x-x-", range(4, 24)) + every("x-x-x-x-x-x-x-x-", range(28, 32)), -19, 3)
    s.hit("tops", kit("openhat"), every("--x---x---x---x-", range(8, 24)), -21)
    s.hit("tops", kit("shaker"), every("xxxxxxxxxxxxxxxx", range(8, 32)), -20, 4)
    s.hit("tops", kit("stone"), every("---x--x----x--x-", range(0, 16)) + every("---x--x---x--x-x", C), -16, 2)
    s.hit("drums", kit("crash"), [0, 32, 64, 96], -15)
    s.hit("drums", kit("bigdrum"), [0, 32, 64, 96, 100, 104, 108, 112], -7)
    taiko = every("x--x--x---x-x---", range(24, 28)) + every("x--x--x-x-x-x-xx", range(28, 31)) + every("x--x--x---------", range(0, 8, 2))
    s.part("taiko", 116, [(b, 0.3, 50 if i % 3 else 45, 0.95 if i % 3 == 0 else 0.7) for i, b in enumerate(taiko)], 2)
    s.part("taiko", 47, [(b, 0.8, k, 0.9) for b, k in ((0, 38), (32, 38), (60, 38), (62, 45), (64, 46), (94, 45), (95, 45), (96, 38), (112, 38), (120, 43), (124, 45))], 2)
    s.hit("drums", kit("rise"), [32 - 4.95, 64 - 4.95, 128 - 5.0], -22)
    return s, kicks


@lru_cache(maxsize=1)
def _battle() -> np.ndarray:
    s, kicks = battle_parts()
    return mixdown(s, kicks, {"drums": (-20, 0, 0), "tops": (-28, 0.03, 0), "taiko": (-24, 0.08, 0), "bass": (-26, 0, 0.45), "riff": (-22, 0.07, 0.25),
                              "strings": (-21.5, 0.12, 0.2), "tune": (-16.5, 0.13, 0.12), "pad": (-26, 0.18, 0.35)})


def music_battle() -> np.ndarray:
    return finish(_battle(), -15.5)


def music_battle_hot() -> np.ndarray:
    """Plays along with music_battle and fades in when it gets close: war drums,
    racing strings and a pulse. Same length to the sample."""
    s = Song(BATTLE_BPM, 32)
    bars = range(0, 32)
    s.part("taiko", 116, [(b, 0.25, [45, 50, 50, 52][i % 4], 1.0 if i % 4 == 0 else 0.72) for i, b in enumerate(every("x-xxx-x-x-xxx-xx", bars))], 4, hp=150)
    s.hit("tops", kit("hat"), every("xxxxxxxxxxxxxxxx", bars), -17, 3)
    s.hit("drums", filt(kit("stomp"), "high", 90), every("x---x---x---x---", bars), -9)
    s.hit("tops", kit("stone"), every("--x---x---x---xx", bars), -13)
    prog = ["D5"] * 6 + ["D5", "E5"] + ["D5", "D5", "D5", "E5", "D5", "D5", "D5", "E5"] + ["D5", "E5", "D5", "D5", "D5", "E5", "D5", "E5"] + ["D5", "D5", "D5", "E5", "D5", "F5", "D5", "E5"]
    cellos(s, "strings", [(b * 4 + j / 4, 0.16, key(prog[b]) + (-12 if j % 4 == 2 else 0), 0.95 if j % 4 == 0 else 0.7) for b in bars for j in range(16)], 0, 0.2)
    s.part("strings", 44, [(b * 4, 3.9, key(prog[b]) + 12, 0.7) for b in bars], -6, -0.3)
    x = mixdown(s, [], {"taiko": (-20, 0.08, 0), "tops": (-26, 0.03, 0), "drums": (-28, 0, 0), "strings": (-20, 0.13, 0)})
    return finish(x, -19.0)


# --- Menu ----------------------------------------------------------------------------------------

def music_menu() -> np.ndarray:
    """D minor, slow and heavy: the camp the night before the battle. War drums, bouncing
    low cellos, a drone, then the battle tune at half speed on low horns and a choir."""
    s = Song(84, 32)
    A, A2, B, C = range(0, 8), range(8, 16), range(16, 24), range(24, 32)
    prog = ["Dm", "Dm", "Bb", "Bb", "Dm", "Dm", "Eb", "A"] + ["Dm", "Dm", "Bb", "Gm", "Dm", "Bb", "Eb", "A"] \
        + ["Bb", "C", "Dm", "Dm", "Gm", "Bb", "Eb", "A"] + ["Dm", "Dm", "Dm", "Dm", "Bb", "Bb", "A", "A"]
    root = {"Dm": "D2", "Bb": "Bb1", "Gm": "G1", "Eb": "Eb2", "A": "A1", "C": "C2"}
    pads = {"Dm": "D3 A3 D4 F4", "Bb": "Bb2 F3 Bb3 D4", "Gm": "G2 D3 Bb3 D4", "Eb": "Eb3 Bb3 Eb4 G4", "A": "A2 E3 A3 C#4", "C": "C3 G3 C4 E4"}
    third = {"Dm": 3, "Bb": 4, "Gm": 3, "Eb": 4, "A": 4, "C": 4}

    # Low cellos in a stubborn gallop, always coming back to the root
    run, bass, held, deep = [], [], [], []
    for b, c in enumerate(prog):
        r, at = key(root[c]), b * 4
        for j, (o, k) in enumerate(((0, 0), (.5, 0), (.75, 0), (1, 7), (1.5, 0), (1.75, 0), (2, third[c]), (2.5, 0), (2.75, 0), (3, 7), (3.5, third[c]), (3.75, 0))):
            run.append((at + o, .22, r + 12 + k, .95 if o == int(o) else .62))
        bass += [(at, 1.4, r, .95), (at + 1.5, .4, r, .75), (at + 2, 1.4, r, .85), (at + 3.5, .4, r, .75)]
        ks = [key(k) for k in pads[c].split()]
        held += [(at, 3.95, k, .7) for k in ks]
        deep += [(at, 3.95, ks[0], .9), (at, 3.95, ks[1], .7)]
    cellos(s, "strings", run, 0, -0.25)
    cellos(s, "strings", [(a, l, k + 12, v * .8) for a, l, k, v in run if a >= 64 and a < 96], -4, 0.35)
    s.part("strings", 43, [(a, l, k - 12, v) for a, l, k, v in run if a == int(a)], -2, 0.1)
    synth_bass(s, bass, 700, -9)

    # Drone, choir and low brass
    s.part("pad", 48, [n for n in held if n[0] < 96], -4, lp=3500)
    s.part("pad", 52, [(a, l, k, v) for a, l, k, v in held if 32 <= a < 96], 0)
    s.part("pad", 52, [(b * 4, 7.9, key(k), .6) for b in (24, 26) for k in ("D3", "A3", "D4")], 0)
    s.part("brass", 57, [n for n in deep if n[0] >= 64 and n[0] < 96] + [(b * 4 + 2, 1.9, key(root[prog[b]]) + 12, .85) for b in (1, 3, 5, 7, 27, 29, 31)], 0, -0.15)
    s.part("brass", 58, [n for n in deep if 32 <= n[0] < 96], -2, 0.1)
    stab = [(b * 4 + o, .3, key(root[prog[b]]) + 12 + k, 1.0) for b in B for o in (0, 1.5) for k in (0, 7)]
    s.part("brass", 57, stab, 0, 0.2)
    s.part("brass", 30, [(a, l * 3, k, v * .8) for a, l, k, v in stab], -13, 0.3, hp=120, lp=3200)

    # The battle tune at half speed, low; then its answer with everyone behind it
    hook = "D4/3! F4/1 | A4/2! G4/1 F4/1 | G4/1.5 F4/.5 D4/2 | -/2 D4/1 Bb3/1 | D4/3! F4/1 | A4/2! Bb4/1 A4/1 | G4/1.5 F4/.5 Eb4/2 | E4/2 C#4/2"
    s.part("tune", 60, tune(hook, 32, 0.8, -12), 3)
    s.part("tune", 57, tune(hook, 32, 0.7, -12), -4, 0.15)
    s.part("tune", 42, tune(hook, 32, 0.8), -2, -0.2)
    lift = "D5/3! Bb4/1 | C5/2! G4/1 E4/1 | F4/1.5! G4/.5 A4/2 | D5/2 A4/2 | Bb4/3! A4/.5 G4/.5 | F4/1.5 G4/.5 Bb4/2 | G4/2! Bb4/1 Eb5/1 | E5/2! C#5/2"
    s.part("tune", 60, tune(lift, 64, 0.95, -12), 4)
    s.part("tune", 57, tune(lift, 64, 0.85, -12), -1, 0.15)
    s.part("tune", 48, tune(lift, 64, 0.8), -4, -0.2)
    s.part("tune", 52, tune(lift, 64, 0.8), -2)

    # War drums, no shakers, no claps
    beat = every("x-----x-x---x---x-----x-x-x-xx--", range(0, 24)) + every("x-----x-x---x---", range(24, 28)) + every("x--x--x-x--x--x-", range(28, 31)) + [124 + i / 4 for i in range(0, 14)]
    s.part("taiko", 116, [(b, .4, 45 if b % 4 == 0 else (48 if b % 1 == 0 else 52), 1.0 if b % 4 == 0 else (.8 if b % 1 == 0 else .62)) for b in beat], 2)
    s.part("taiko", 47, [(b * 4, 1.5, key(root[prog[b]]) + (12 if key(root[prog[b]]) < 36 else 0), .85) for b in range(0, 32, 2)] + [(94 + i / 4, .25, 45, .5 + i * .06) for i in range(8)], -2)
    booms = [b * 4.0 for b in range(0, 32, 2)] + [b * 4.0 for b in range(17, 24, 2)]
    s.hit("drums", kit("bigdrum"), booms, -5)
    kicks = every("x---------x-----", A2) + every("x-----x---x-----", B)
    s.hit("drums", kit("kick"), kicks, -9)
    s.hit("drums", kit("stomp"), every("--------x-------", range(0, 32)), -7)
    s.hit("drums", reverb(kit("snare"), 0.12, 1.2), every("--------x-------", B), -13)
    s.hit("tops", filt(kit("stone"), "low", 4500), every("------x-------x-", range(0, 32)), -16, 2)
    s.hit("drums", kit("crash"), [64, 96], -19)
    s.hit("drums", kit("rise"), [64 - 2.9, 128 - 2.9], -24)
    x = mixdown(s, booms + kicks, {"drums": (-24.5, 0.05, 0), "taiko": (-24.5, 0.12, 0), "tops": (-32, 0.08, 0), "bass": (-32, 0, 0.3),
                                  "strings": (-20.5, 0.13, 0.12), "pad": (-24, 0.2, 0.2), "brass": (-21.5, 0.14, 0.1), "tune": (-17.5, 0.16, 0.08)})
    return finish(x, -17.0)


# --- Daily side game -----------------------------------------------------------------------------------

def music_tumble() -> np.ndarray:
    """D minor turned cheeky: marimba, plucked strings, slap bass and a whistle."""
    s = Song(124, 24)
    A, A2, B = range(0, 8), range(8, 16), range(16, 24)
    prog = ["Dm", "Dm", "Bb", "C"] * 4 + ["Gm", "C", "F", "Bb", "Gm", "C", "Dm", "A"]
    root = {"Dm": "D2", "Bb": "Bb1", "C": "C2", "Gm": "G1", "F": "F2", "A": "A1"}
    pads = {"Dm": "D4 F4 A4", "Bb": "D4 F4 Bb4", "C": "E4 G4 C5", "Gm": "D4 G4 Bb4", "F": "F4 A4 C5", "A": "E4 A4 C#5"}
    bass, mari, pizz = [], [], []
    for b, c in enumerate(prog):
        r, at = key(root[c]), b * 4
        for o, k, v in ((0, 0, 1), (.75, 0, .7), (1, 12, .85), (1.75, 0, .7), (2.5, 7, .85), (3, 12, .9), (3.5, 10 if c in ("Dm", "Gm") else 7, .8)):
            bass.append((at + o, .22, r + k, v))
        ks = [key(k) for k in pads[c].split()]
        for j, i in enumerate((0, 1, 2, 0, 1, 2, 0, 1, 2, 0, 1, 2, 1, 2, 1, 2)):  # threes against four
            mari.append((at + j / 4, .2, ks[i] + 12, .9 if i == 0 else .62))
        pizz += [(at + o, .2, k, .75) for o in (.5, 1.5, 2.5, 3.5) for k in ks]
    s.part("bass", 36, bass, 2)
    s.part("bass", 38, bass, -7, lp=900)
    s.part("pluck", 12, mari, 3, -0.2)
    s.part("pluck", 45, pizz, 0, 0.3)
    tune_a = "A5/.5! -/.25 A5/.25 G5/.5 F5/.5 D5/1 -/1 | F5/.5! -/.25 F5/.25 E5/.5 F5/.5 A5/1 -/1 | Bb5/.5! -/.25 Bb5/.25 A5/.5 F5/.5 D5/1 F5/1 | G5/.5 E5/.5 C5/.5 E5/.5 G5/2 | " \
             "A5/.5! -/.25 A5/.25 G5/.5 F5/.5 D5/1 -/1 | F5/.5! -/.25 F5/.25 G5/.5 A5/.5 D6/1 -/1 | D6/.5! C6/.5 Bb5/.5 A5/.5 F5/1 D5/1 | E5/.5 F5/.5 G5/.5 E5/.5 C5/2"
    s.part("tune", 78, tune(tune_a, 32, 0.75), 0)
    s.part("tune", 11, tune(tune_a, 32, 0.7), -1, 0.2)
    tune_b = "D5/.75! G5/.75 Bb5/.5 A5/.5 G5/1.5 | E5/.75! G5/.75 C6/.5 Bb5/.5 G5/1.5 | A5/.75! C6/.75 F6/.5 E6/.5 C6/1.5 | D6/.5 C6/.5 Bb5/.5 A5/.5 F5/2 | " \
             "D5/.75! G5/.75 Bb5/.5 A5/.5 G5/1.5 | E5/.75! G5/.75 C6/.5 D6/.5 E6/1.5 | F6/.5! E6/.5 D6/.5 A5/.5 F5/2 | E5/.5 A5/.5 C#6/.5 E6/.5 A5/2"
    s.part("tune", 56, tune(tune_b, 64, 0.75, -12), -1, -0.1)
    s.part("tune", 11, tune(tune_b, 64, 0.75), 0, 0.2)
    s.part("tune", 78, tune(tune_b, 64, 0.7), -4)
    s.part("tune", 61, [(b * 4 + o, .15, key(k), .9) for b in list(A2) + list(B) for o in (1.5, 3.25) for k in pads[prog[b]].split()], -6, 0.15)
    kicks = every("x---x---x---x---", range(0, 24))
    s.hit("drums", kit("kick"), kicks, -7)
    s.hit("drums", kit("clap"), every("----x-------x---", range(0, 24)), -11)
    s.hit("tops", kit("openhat"), every("--x---x---x---x-", range(4, 24)), -20)
    s.hit("tops", kit("shaker"), every("xxxxxxxxxxxxxxxx", range(0, 24)), -21, 4)
    s.hit("tops", kit("stone"), every("x--x--x---x-x---", range(0, 24)), -16, 2)
    s.hit("drums", kit("crash"), [32, 64], -19)
    s.part("drums", 115, [(b, .1, k, .8) for b, k in ((30, 72), (30.5, 76), (31, 79), (31.25, 76), (31.5, 72), (62, 79), (62.5, 76), (63, 72), (63.5, 67), (94, 72), (94.5, 76), (95, 79), (95.5, 84))], 0)
    x = mixdown(s, kicks, {"drums": (-20.5, 0.02, 0), "tops": (-27, 0.03, 0), "bass": (-24, 0, 0.35), "pluck": (-21, 0.08, 0.2), "tune": (-17.5, 0.12, 0.1)})
    return finish(x, -16.0)


MUSIC = {f.__name__: f for f in (music_menu, music_battle, music_battle_hot, music_tumble)}
