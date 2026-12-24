"""Every sound effect in the game, as a recipe of layers. See docs/AUDIO.md.

Notes are chosen from D minor / F major so that jingles, countdowns and rewards
sit in the same key as the music playing behind them."""

from __future__ import annotations

import numpy as np

from mixkit import (add, air, db, decay, drive, fade, filt, glide, master, pan, play, put, recording, repitch,
                    reverb, secs, swell, tone, widen)

# Loudness of each family (see mixkit.loudness). One scale, so the mix is set here
# and the volume numbers in the game stay close to 1.
UI, SOFT, HIT, BIG, HUGE, JINGLE, ABILITY = -19.5, -15.5, -11.0, -8.0, -6.5, -12.0, -10.5

K, W, P = "kenney/", "wyzowl/", "sonicpi/"


def L(name: str, at: float = 0.0, g: float = 0.0, st: float = 0.0, hp: float = 0, lp: float = 0, start: float = 0.0,
      dur: float = 0.0, out: float = 0.0, fin: float = 0.0, p: float = 0.0, back: bool = False) -> tuple[float, np.ndarray]:
    """One layer: a recording placed at `at` seconds, `g` dB, `st` semitones up or down."""
    x = repitch(recording(name), st)
    if "impactMining" in name and not dur:
        dur = 0.2  # only the knock: the pickaxe in this recording rings on
    if start:
        x = x[secs(start):]
    if dur:
        x = fade(x[:secs(dur)], 0.0, out or dur * 0.5)
    elif out:
        x = fade(x, 0.0, out)
    if fin:
        x = fade(x, fin, 0.0)
    if back:
        x = x[::-1]
    if hp:
        x = filt(x, "high", hp)
    if lp:
        x = filt(x, "low", lp)
    if p:
        x = pan(x, p)
    return at, x * db(g)


def R(x: np.ndarray, at: float = 0.0, g: float = 0.0, p: float = 0.0) -> tuple[float, np.ndarray]:
    return at, (pan(x, p) if p else x) * db(g)


def stack(*layers: tuple[float, np.ndarray]) -> np.ndarray:
    out = np.zeros((max(secs(at) + len(x) for at, x in layers), 2))
    for at, x in layers:
        put(out, x, at)
    return out


# --- Building blocks ----------------------------------------------------------------

def thump(top: float = 150, end: float = 48, time: float = 0.09, dur: float = 0.4) -> np.ndarray:
    n = np.linspace(0, 1, secs(dur))
    freqs = end + (top - end) * np.exp(-n * dur / 0.03)
    return tone(freqs) * decay(dur, time, 0.001)


def bells(keys: list[float], gap: float, bpm: float = 60, program: int = 9, length: float = 0.6, vel: float = 0.8,
          up: float = 0.0) -> np.ndarray:
    """A run of notes on a sampled instrument; 9 is glockenspiel, 11 vibraphone, 12 marimba."""
    return play(program, [(i * gap, length, k, min(1.0, vel + up * i)) for i, k in enumerate(keys)], bpm)


def chord(program: int, keys: list[float], at: float, length: float, vel: float = 0.9) -> list:
    return [(at, length, k, vel) for k in keys]


def rubble(seed: int, n: int, start: float, end: float, g: float = -12.0) -> list:
    """Bits of stone falling after a big hit."""
    rng = np.random.default_rng(seed)
    out = []
    for i in range(n):
        at = start + (end - start) * (i / n) ** 1.3 + rng.uniform(0, 0.03)
        name = [K + "impactMining_00%d", K + "impactPlate_light_00%d", K + "impactGeneric_light_00%d"][i % 3] % rng.integers(0, 5)
        out.append(L(name, at, g - 9 * i / n + rng.uniform(-3, 2), rng.uniform(1, 9), hp=500, dur=0.16, p=rng.uniform(-0.7, 0.7)))
    return out


def zaps(seed: int, dur: float, rate: float = 45.0) -> np.ndarray:
    """Electric crackle: random bursts of buzzing arcs."""
    rng = np.random.default_rng(seed)
    out = np.zeros((secs(dur), 2))
    at = 0.0
    while at < dur - 0.03:
        d = rng.uniform(0.006, 0.03)
        arc = np.sign(np.sin(2 * np.pi * rng.uniform(90, 240) * np.arange(secs(d)) / 44100 + rng.uniform(0, 6)))
        arc = arc * rng.uniform(0.3, 1, secs(d)) + rng.normal(size=secs(d)) * 0.8
        put(out, pan(np.stack([arc, arc], 1) * np.linspace(1, 0, secs(d))[:, None], rng.uniform(-0.6, 0.6)), at, rng.uniform(0.3, 1))
        at += rng.exponential(1 / rate)
    return filt(filt(out, "high", 900), "low", 11000)


def wind(dur: float, seed: int, low: float, high: float, peak: float = 0.35, power: float = 1.5) -> np.ndarray:
    """A rush of air whose brightness follows its loudness."""
    x = air(dur, seed)
    env = swell(dur, peak, power)
    dark, bright = filt(x, "band", (low, low * 3)), filt(x, "band", (high * 0.5, high))
    return dark * env ** 0.7 + bright * env ** 2.2 * 0.9


# --- Buttons --------------------------------------------------------------------------

def ui_click():
    return master(stack(L(W + "click-rocker-medium", g=0), L(W + "pop-small-in", 0.002, -4, -2), L(W + "impact-light-firm", 0, -9)), UI + 1, 0.4)


def ui_back():
    return master(stack(L(W + "click-toggle-off-medium", g=-2), L(W + "pop-medium-out", 0.0, 0, -2), L(W + "impact-light-soft", 0, -6)), UI, 0.3)


def ui_select():
    return master(stack(L(W + "click-toggle-on-firm", g=-3), L(W + "pop-medium-in", 0.012, 0, 2),
                        R(bells([81], 0, length=0.2, program=12) * decay(2.2, 0.09), 0.012, -4)), UI + 1, 0.3)


def ui_confirm():
    """The main button of a screen: a chunky press with two warm notes."""
    x = stack(L(W + "click-rocker-firm", g=0), L(W + "impact-medium-firm", 0, -2, -1), L(W + "pop-medium-in", 0.0, -5),
              R(bells([72, 77], 0.05, length=0.25, program=12, vel=.95), 0.0, 5), R(bells([77, 84], 0.05, length=0.3, program=11) * decay(2.35, 0.22), 0.0, -2))
    return master(reverb(x, 0.06, 0.6), UI + 3, 0.5, 0.3)


def ui_start():
    """BATTLE: a stone slab locking home, a rush of air and a brass stab."""
    stab = play(61, chord(61, [50, 57, 62, 65, 69], 0, 0.28, 0.95), 60, tail=0.7)
    x = stack(L(W + "impact-heavy-hard", g=0), L(K + "impactPlate_heavy_002", 0, -3, -2), L(W + "whoosh-medium-hard", -0.0, -7),
              R(stab, 0.05, 5), L(W + "shimmer-short-bright", 0.08, -13), R(thump(170, 55, 0.12), 0, -3))
    return master(reverb(x, 0.10, 0.7), JINGLE, 0.8, 0.5)


def ui_denied():
    """Not now: a dull double knock."""
    return master(stack(L(W + "notification-failure-knock", g=0, st=-2), L(W + "impact-medium-soft", 0, -4), L(W + "impact-medium-soft", 0.11, -4, -3)), UI + 2, 0.4)


def screen_change():
    return master(stack(L(W + "whoosh-medium-medium", g=0), L(K + "cloth2", 0.02, -12, hp=300)), UI - 3)


# --- Aiming and launching ----------------------------------------------------------------

def aim_tick():
    return master(stack(L(W + "mechanical-ratchet-heavy", dur=0.05, g=0), L(W + "click-latch-firm", 0, -2), L(W + "impact-light-hard", 0, -6, -4)), UI + 1, 0.5)


def settled():
    """Your stone has settled: full power is back."""
    return master(stack(L(W + "click-latch-firm", 0, -3), R(bells([86], 0, length=0.2, program=11) * decay(2.2, 0.12), 0, 0)), UI)


def launch(i: int):
    """A slingshot: the snap of the release, a scrape of stone and a fast rush of air."""
    whoosh = ["whoosh-fast-hard", "whoosh-medium-hard", "swish-hard"][i]
    x = stack(L(W + whoosh, 0.0, 0, -1 + i, start=[0.05, 0.14, 0.03][i]), L(W + "whoosh-slow-hard", 0.0, -9, 5, start=0.18, dur=0.45), L(W + "zip-out-hard", 0.0, -10, -5),
              L(K + "impactPlank_medium_00%d" % i, 0, -5, 2), L(W + "impact-medium-hard", 0, -4, -2), R(thump(240, 62, 0.07), 0, -1),
              L(K + "impactMining_00%d" % (i + 1), 0.01, -13, -3, hp=600))
    return master(reverb(x, 0.04, 0.4), HIT - 1.5, 0.9, 0.6)


# --- Stones colliding -----------------------------------------------------------------------

def hit_light(i: int):
    """Two heavy stones clack together."""
    st = [0, 1.5, -1.5, 0.7][i]
    x = stack(L(K + "impactMining_00%d" % i, 0, 0, st + 2, hp=450), L(W + "impact-medium-hard", 0, -1, st), L(K + "impactPlate_light_00%d" % i, 0, -7, st),
              L(W + "click-clip-medium", 0, -14, st - 5), R(thump(260, 90, 0.035, 0.2), 0, -3))
    return master(reverb(x, 0.05, 0.35), HIT, 1.0, 0.5)


def hit_heavy(i: int):
    """The same clack with real weight behind it, and a crunch."""
    st = [0, 1.0, -1.0, 0.5][i]
    x = stack(L(W + "impact-heavy-hard", 0, 0, st), L(W + "impact-deep-hard", 0, -4, st + 2, dur=0.5), L(K + "impactMining_00%d" % i, 0, 0, st - 1, hp=350),
              L(K + "impactPlate_heavy_00%d" % i, 0, -2, st), L(K + "impactPunch_heavy_00%d" % i, 0, -3, st), L(K + "explosionCrunch_002", 0, -10, 3, dur=0.25),
              R(thump(210, 52, 0.11), 0, 0))
    return master(reverb(x, 0.08, 0.5), HIT + 2.5, 1.6, 0.8)


def smash(i: int):
    """SMASH: on top of a heavy hit. A slam, a crack, and stone raining down."""
    x = stack(L(W + "cinematic-slam-big", 0, 0, -1 + i, dur=1.0), L(W + "impact-deep-hard", 0, 0, -2), L(K + "explosionCrunch_00%d" % (0 + i * 2), 0, -4),
              L(P + "perc_impact2", 0, -6, -3 + i), L(K + "impactPlate_heavy_00%d" % (3 + i), 0, -4, -4), R(thump(190, 36, 0.2, 0.7), 0, 1), *rubble(5 + i, 9, 0.12, 0.65))
    return master(reverb(x, 0.10, 0.8), BIG, 2.0, 0.9)


def wall(i: int, kind: str):
    """A stone meeting the edge: rock, ice or brass, by arena."""
    st = [0, 2.0, -1.5][i]
    if kind == "stone":
        x = stack(L(K + "impactMining_00%d" % (i + 1), 0, -2, st - 3, hp=250), L(W + "impact-heavy-firm", 0, 0, st), L(K + "impactPlank_medium_00%d" % i, 0, -8, st - 3))
    elif kind == "ice":
        x = stack(L(K + "impactGlass_heavy_00%d" % i, 0, 0, st - 2), L(K + "impactGlass_medium_00%d" % (i + 1), 0, -6, st - 4), L(W + "impact-heavy-firm", 0, -2, st + 3),
                  L(K + "footstep_snow_00%d" % i, 0.01, -8))
    else:
        x = stack(L(K + "impactMetal_medium_00%d" % i, 0, -3, st - 5), L(K + "impactMetal_heavy_00%d" % i, 0, 0, st - 2), L(W + "impact-heavy-firm", 0, -3, st),
                  L(K + "impactBell_heavy_00%d" % i, 0, -13, st + 3, dur=0.5))
    return master(reverb(add(x, thump(150, 60, 0.05, 0.25) * 0.6), 0.07, 0.5), HIT - 2, 0.9, 0.6)


def bumper(i: int):
    """The bouncy ones: a rubbery boing with a bell in it."""
    boing = tone(glide(150, 330, 0.4, 0.35) * (1 + 0.05 * np.sin(np.arange(secs(0.4)) * 2 * np.pi * 26 / 44100)), "saw", 8) * decay(0.4, 0.1)
    x = stack(L(W + "move-spring", 0, -5, 3 + 2 * i, dur=0.5), R(filt(boing, "low", 1600), 0, -3), L(W + "pop-large-in", 0, 0, i), L(W + "impact-heavy-firm", 0, -3, 2),
              R(bells([74 + 3 * i], 0, length=0.4, program=11) * decay(2.4, 0.2), 0, -4))
    return master(reverb(x, 0.07, 0.5), HIT - 0.5, 0.7, 0.4)


def slide():
    """The rumble of a stone sliding, as a loop. The game sets how loud and how high."""
    n = secs(4.0)
    x = air(5.0, 41)
    wob = 1 + 0.25 * filt(np.random.default_rng(3).normal(size=(len(x), 2)), "low", 9, 1) * 60
    x = filt(x, "band", (130, 520)) * 1.0 * np.clip(wob, 0.4, 1.8) + filt(x, "band", (900, 2600)) * 0.20
    k = np.linspace(0, 1, len(x) - n)[:, None]  # fold the end over the start: no seam
    x[:len(k)] = x[:len(k)] * np.sqrt(k) + x[n:] * np.sqrt(1 - k)
    x = x[:n]
    return x * db(-23 - 20 * np.log10(np.sqrt((x ** 2).mean())))


# --- Knockouts ---------------------------------------------------------------------------------

def ko(i: int):
    """A knockout: a slam, everything bursts, and a hard brass "ba-DAM" in the music's key."""
    stab = play(61, [(0, 0.07, 57, 0.9), (0, 0.07, 62, 0.9)] + chord(61, [50, 57, 62, 65 + i, 69 + i], 0.09, 0.4, 1.0), 60, tail=0.8)
    orch = play(55, chord(55, [50, 62], 0.09, 0.4, 1.0), 60, tail=0.8)
    x = stack(L(W + "cinematic-drum-big", 0, 0, dur=1.3), L(K + "explosionCrunch_000", 0, -2, -1), L(W + "impact-deep-hard", 0, 0, -1),
              L(W + "appear-burst", 0.0, -7, -3), L(K + "impactGlass_heavy_001", 0, -8, -6), R(stab, 0.03, 6), R(orch, 0.03, 0),
              R(thump(220, 38, 0.24, 0.9), 0, 1), L(P + "drum_splash_hard", 0.09, -18, -2, dur=1.1), *rubble(11 + i, 8, 0.2, 0.8, -15))
    return master(reverb(x, 0.10, 0.9), BIG + 0.5, 1.8, 0.9)


def ko_final():
    """The last knockout, in slow motion: a pause in the air, the biggest hit in the game, a long fall."""
    d = 3.0
    fall = tone(glide(330, 40, d, 0.6), "saw", 14) * decay(d, 0.9, 0.05)
    x = stack(L(W + "cinematic-metal-massive", 0, -4, -3), L(W + "cinematic-drum-massive", 0, 0), L(W + "cinematic-slam-massive", 0.0, -3, -2), L(W + "boom-drop-strong", 0.02, -1, dur=3.2, out=1.2),
              L(K + "explosionCrunch_003", 0, -4, -3), R(filt(fall, "low", 900), 0.05, -13), R(thump(240, 30, 0.45, 1.4), 0, 2),
              L(W + "faller-2s-strong", 0.15, -14, -5), *rubble(21, 16, 0.25, 1.9, -13))
    return master(reverb(widen(x, 1.3), 0.13, 1.8), HUGE, 1.8, 0.9, tail=0.5)


# --- Countdown, start and end of a match ----------------------------------------------------------

def count():
    """3, 2, 1: a big drum with a struck note. The game raises the pitch each time."""
    x = stack(L(W + "cinematic-drum-big", 0, -1, 3, dur=0.55), L(W + "impact-heavy-hard", 0, -4), R(play(47, [(0, 0.4, 50, 1.0)], 60, tail=0.5), 0, 4),
              R(play(61, chord(61, [50, 57], 0, 0.12, 0.8), 60, tail=0.4), 0, 0), L(W + "click-rocker-firm", 0, -8))
    return master(reverb(x, 0.09, 0.7), HIT, 1.0, 0.8)


def go():
    """GO!: the drums break and the brass opens up."""
    x = stack(L(W + "cinematic-drum-massive", 0, -1, 2, dur=1.4), L(W + "impact-deep-hard", 0, -2, 2), R(play(61, chord(61, [50, 57, 62, 66, 69, 74], 0, 0.55, 1.0), 60, tail=1.0), 0, 6),
              R(play(48, chord(48, [62, 69, 74, 78], 0, 0.6, 1.0), 60, tail=1.0), 0, 0), L(P + "drum_cymbal_hard", 0, -17, dur=1.4), L(W + "whoosh-slow-hard", 0.0, -9, 3, start=0.2),
              L(W + "shimmer-medium-bright", 0.05, -16))
    return master(reverb(x, 0.11, 1.1), BIG - 0.5, 1.2, 0.7, tail=0.3)


def fanfare(notes: list, bpm: float, harmony: list, drums: list[float], sparkle: float, tail: float = 1.6) -> np.ndarray:
    """Trumpets on the tune, horns and strings under it, timpani and cymbals."""
    parts = [R(play(56, notes, bpm, tail=tail), 0, 3), R(play(61, notes + [(s, l, k - 12, v * 0.9) for s, l, k, v in notes], bpm, tail=tail), 0, 2),
             R(play(60, harmony, bpm, tail=tail), 0, 1), R(play(48, harmony, bpm, tail=tail), 0, -2)]
    beat = 60 / bpm
    for i, b in enumerate(drums):
        parts.append(L(W + "cinematic-drum-big", b * beat, -5, 1, dur=0.9))
        parts.append(R(play(47, [(0, 0.8, 41 if i % 2 else 46, 0.9)], 60, tail=1.0), b * beat, 0))
    parts += [L(P + "drum_cymbal_hard", sparkle * beat, -14), L(W + "shimmer-long-sparkle", sparkle * beat, -14)]
    return stack(*parts)


def victory():
    n = [(0, 0.3, 65, .9), (0.33, 0.3, 65, .85), (0.66, 0.3, 65, .9), (1, 0.9, 69, 1), (2, 0.6, 67, .95), (2.66, 0.3, 70, .95), (3, 2.6, 72, 1), (3, 2.6, 77, 1)]
    h = chord(0, [41, 53, 60, 65], 0, 0.95) + chord(0, [50, 57, 62, 65], 1, 0.95) + chord(0, [46, 58, 62, 65], 2, 0.95) + chord(0, [41, 53, 57, 60, 65, 69], 3, 2.6)
    return master(reverb(fanfare(n, 132, h, [0, 1, 2, 3], 3), 0.14, 1.5), BIG - 1.5, 0.8, 0.4, tail=0.6)


def triumph():
    """The winner's moment, straight after the last knockout."""
    n = [(0, 0.22, 60, .95), (0.25, 0.22, 65, .95), (0.5, 0.45, 69, 1), (1, 3.4, 72, 1)]
    h = chord(0, [41, 53, 57], 0, 0.9) + chord(0, [41, 53, 57, 60, 65, 69], 1, 3.4)
    x = add(fanfare(n, 100, h, [0, 0.5, 1], 1, 1.8), stack(L(W + "celebration-confetti", 0.6, -11), R(play(52, chord(52, [65, 69, 72, 77], 1, 3.2, 0.8), 100), 0, -4)))
    return master(reverb(x, 0.15, 1.8), BIG - 1, 0.9, 0.4, tail=0.8)


def defeat():
    """Lost, but not a punishment: a soft fall that ends on an open chord."""
    n = [(0, 0.9, 69, .7), (1, 0.9, 67, .7), (2, 0.9, 65, .7), (3, 2.5, 62, .75)]
    h = chord(0, [50, 57, 65], 0, 1.95, .6) + chord(0, [46, 58, 62], 2, 0.95, .6) + chord(0, [43, 50, 58, 62], 3, 2.5, .6)
    x = stack(R(play(60, n, 112), 0, 3), R(play(48, h, 112), 0, 0), R(play(11, [(s, l, k + 12, .5) for s, l, k, _ in n], 112), 0, -5),
              L(W + "boom-hit-soft", 0, -8), L(W + "boom-hit-medium", 3 * 60 / 112, -8))
    return master(reverb(x, 0.14, 1.5), JINGLE - 1, 0.3, 0.4, tail=0.6)


# --- Rewards ------------------------------------------------------------------------------------------

def reward():
    x = stack(L(W + "mechanical-latch-light", 0, -4), L(W + "pop-medium-in", 0, -2), R(bells([77, 81, 84], 0.085, length=0.5, up=.08), 0.02, 2), R(bells([65, 69, 72], 0.085, length=0.4, program=12), 0.02, 2),
              L(W + "shimmer-short-sparkle", 0.16, -10))
    return master(reverb(x, 0.10, 0.9), JINGLE - 1.5, 0.3)


def reward_big():
    """A new hero, rank or border: something heavy opens, then it shines."""
    n = [(0.35, 0.16, 65, .9), (0.52, 0.16, 69, .9), (0.69, 0.16, 72, .95), (0.86, 1.5, 77, 1)]
    h = chord(0, [41, 53, 60, 65, 69], 0.86, 1.5)
    x = stack(L(W + "reverse-whoosh-short-strong", 0, -6), L(W + "impact-deep-firm", 0.4, -1), R(play(56, n, 60), 0.05, 2), R(play(61, n + h, 60), 0.05, 3), R(play(48, h, 60), 0.05, 0),
              R(play(46, [(0.8 + i * 0.035, 1.0, k, .8) for i, k in enumerate([65, 69, 72, 77, 81, 84, 89])], 60), 0.05, 2), L(W + "cinematic-drum-big", 0.91, -3), L(P + "drum_cymbal_soft", 0.91, -12),
              L(W + "shimmer-long-bright", 0.9, -9), R(play(47, [(0, 0.6, 41, 1)], 60), 0.91, 2))
    return master(reverb(x, 0.13, 1.5), JINGLE + 2, 0.7, 0.4, tail=0.6)


def coins(i: int):
    x = stack(L(W + "money-coins-pour", 0, 0, i, dur=0.8), L(K + ("handleCoins" if i % 2 else "handleCoins2"), 0.03, -3, 1), L(W + "money-coin-stack", 0.12, -5, 3 + i),
              R(bells([89, 93], 0.07, length=0.3) * decay(2.37, 0.25), 0.05, -9))
    return master(reverb(x, 0.05, 0.5), SOFT + 0.5, 0.3)


def challenge_done():
    x = stack(L(W + "writing-marker-tick", 0, -8), L(W + "data-number-land", 0, -2), R(bells([77, 84], 0.11, length=0.6, vel=.9), 0.02, 3), R(bells([65, 72], 0.11, length=0.4, program=12), 0.02, 3),
              L(W + "shimmer-short-soft", 0.12, -10))
    return master(reverb(x, 0.10, 0.9), JINGLE - 1.5, 0.3)


def level_up():
    n = [(0, 0.11, 65, .9), (0.11, 0.11, 69, .9), (0.22, 0.11, 72, .95), (0.33, 1.1, 77, 1)]
    h = chord(0, [53, 60, 65, 69, 72], 0.33, 1.1)
    x = stack(L(W + "riser-1s-strong", 0, -13, 9), L(W + "impact-deep-firm", 0.33, -3), R(play(56, n, 60), 0, 2), R(play(61, h, 60), 0, 4), R(bells([77, 81, 84, 89], 0.11, vel=.9), 0, 0),
              L(W + "shimmer-medium-bright", 0.33, -9), L(W + "cinematic-drum-big", 0.33, -5, 2, dur=0.9))
    return master(reverb(x, 0.12, 1.2), JINGLE + 1, 0.6, 0.4, tail=0.4)


def mastery_up():
    """A hero mastered further: a deep gong and warm horns."""
    x = stack(L(W + "cinematic-metal-big", 0, -5, -2), L(W + "impact-deep-firm", 0, -2), R(play(60, chord(0, [50, 57], 0, 0.3) + chord(0, [53, 60, 65, 69], 0.32, 1.2), 60), 0, 5),
              R(play(14, [(0, 1.5, 65, .7), (0.32, 1.5, 72, .8)], 60), 0, 0), L(W + "shimmer-medium-soft", 0.32, -8))
    return master(reverb(x, 0.13, 1.5), JINGLE + 1, 0.6, 0.4, tail=0.5)


def trophies():
    x = stack(*[R(bells([k], 0, length=0.4, vel=.7 + i * .07) * decay(2.4, 0.3), i * 0.085, i * 0.7) for i, k in enumerate([72, 74, 77, 79, 84])],
              *[L(K + "impactMetal_light_00%d" % i, i * 0.085, -12, 4 + i) for i in range(5)], L(W + "shimmer-short-bright", 0.36, -10))
    return master(reverb(x, 0.09, 0.8), JINGLE - 2, 0.3)


def mvp():
    x = stack(L(W + "impact-heavy-hard", 0, 0), L(W + "cinematic-metal-big", 0, -8, 5, dur=1.0), L(K + "impactPlate_heavy_001", 0, -4), R(play(61, chord(0, [53, 60, 65, 69], 0.02, 0.5, 1), 60, tail=1), 0, 4),
              L(W + "shimmer-medium-sparkle", 0.08, -8), L(P + "drum_splash_soft", 0, -14))
    return master(reverb(x, 0.10, 1.0), JINGLE + 1, 0.8, 0.4, tail=0.3)


def drop_land():
    x = stack(L(W + "impact-deep-firm", 0, 0, -2), L(W + "impact-heavy-hard", 0, -2, -3), L(K + "impactPlank_medium_001", 0, -4, -4), L(K + "impactMetal_light_002", 0.03, -14, -5), R(thump(160, 42, 0.14), 0, 0), *rubble(31, 4, 0.1, 0.3, -18))
    return master(reverb(x, 0.08, 0.7), HIT + 1, 1.2, 0.8)


def drop_tap(i: int):
    """Tapping the crate open: each tap shakes it harder."""
    x = stack(L(W + "impact-heavy-firm", 0, 0, i * 2), L(K + "impactWood_heavy_00%d" % i, 0, 0, i), L(W + "mechanical-lock-light", 0.02, -7, i * 2), L(K + "impactMetal_light_00%d" % i, 0, -11, i * 3),
              R(bells([77 + 5 * i], 0, length=0.3) * decay(2.3, 0.2), 0, -7), L(W + "shimmer-short-soft", 0.02, -13 + 2 * i, i * 3))
    return master(reverb(x, 0.07, 0.6), HIT - 1, 0.8, 0.5)


def drop_open():
    x = stack(L(W + "appear-burst", 0, 0), L(W + "impact-deep-hard", 0, -2, 1), L(K + "explosionCrunch_002", 0, -7, 2), L(K + "doorOpen_1", 0, -4), L(W + "shimmer-long-bright", 0.05, -7), L(W + "whoosh-slow-hard", 0, -8, 4, start=0.2),
              R(play(46, [(i * 0.03, 0.8, k, .8) for i, k in enumerate([65, 69, 72, 77, 81, 84])], 60), 0.02, 0))
    return master(reverb(x, 0.10, 1.0), JINGLE + 2, 0.9, 0.6, tail=0.3)


# --- Traps, crates and warnings -----------------------------------------------------------------------

def trap_heal():
    return master(reverb(stack(L(K + "footstep_grass_000", 0, -3), L(W + "transform-grow", 0, -6, 4), R(bells([69, 72, 77, 81], 0.06, length=0.4, program=11), 0, 3), L(W + "shimmer-short-soft", 0.1, -6)), 0.10, 0.9), HIT - 1.5, 0.3)


def trap_power():
    return master(reverb(stack(L(W + "impact-heavy-hard", 0, -4), L(W + "digital-power-up", 0, -8, 9, dur=0.4), R(play(61, chord(0, [50, 57, 62], 0, 0.3, 1), 60, tail=.6), 0, 4), L(K + "forceField_000", 0, -5, 3)), 0.08, 0.7), HIT, 1.0, 0.5)


def trap_launch():
    """Brassworks: the gear flings you."""
    return master(reverb(stack(L(W + "mechanical-ratchet-heavy", 0, 0, 4, dur=0.25), L(K + "impactMetal_medium_001", 0.05, -2, -3), L(W + "whoosh-fast-hard", 0.06, 0), L(W + "move-spring", 0.04, -9, 5, dur=.4), R(thump(), 0.05, -2)), 0.07, 0.6), HIT, 0.9, 0.6)


def trap_warp():
    sweep = tone(glide(240, 1500, 0.35, 1.5) * (1 + 0.03 * np.sin(np.arange(secs(0.35)) * 2 * np.pi * 34 / 44100)), "sine", 15) * swell(0.35, 0.75)
    return master(reverb(stack(R(sweep, 0, -4), L(W + "reverse-whoosh-short-strong", 0, -3, 5), L(W + "pop-large-bubble", 0.33, 0), L(W + "whoosh-fast-hard", 0.33, -4), L(W + "shimmer-short-bright", 0.34, -10)), 0.13, 1.0), HIT - 0.5, 0.5)


def crate_crack():
    return master(stack(L(K + "impactWood_heavy_001", 0, 0), L(K + "impactPlank_medium_002", 0, 0, 1), L(K + "chop", 0.01, -8, -3), L(W + "impact-medium-hard", 0, -4)), HIT - 1, 0.9, 0.5)


def crate_smash():
    x = stack(L(W + "impact-heavy-hard", 0, 0), L(K + "explosionCrunch_002", 0, -5, 4), L(K + "impactPlank_medium_003", 0, -2, -2), L(K + "impactPlank_medium_004", 0.05, -5, 3), L(K + "chop", 0.02, -5, -5),
              L(K + "impactWood_medium_001", 0.13, -8, 4, p=-.5), L(K + "impactWood_light_002", 0.21, -9, 3, p=.6), L(K + "impactWood_light_003", 0.3, -12, 6, p=-.3), R(bells([81], 0, length=.3) * decay(2.3, 0.2), 0.05, -12))
    return master(reverb(x, 0.07, 0.6), HIT + 1, 1.2, 0.6)


def ability_ready():
    """Your ability is charged: small, but you learn to listen for it."""
    return master(reverb(stack(L(W + "zip-in-medium", 0, -8), R(bells([81, 86], 0.08, length=.5, program=11, vel=.9), 0.03, 2), L(W + "shimmer-short-bright", 0.06, -9)), 0.10, 0.8), SOFT, 0.2)


def match_found():
    x = stack(L(W + "impact-deep-hard", 0, 0), R(play(61, chord(0, [50, 57, 62], 0, 0.16, 1) + chord(0, [53, 60, 65, 69], 0.2, 0.7, 1), 60, tail=1), 0, 5), L(W + "cinematic-drum-big", 0.2, -3, 1, dur=1.0), L(W + "shimmer-medium-bright", 0.2, -11))
    return master(reverb(x, 0.10, 1.1), JINGLE + 1.5, 1.0, 0.6, tail=0.3)


def lock_in():
    """A hero picked in the lobby: a stone set into its place."""
    return master(reverb(stack(L(W + "impact-heavy-hard", 0, 0, -1), L(K + "impactPlate_medium_001", 0, -3, -2), L(W + "mechanical-lock-heavy", 0.0, -6, 2, start=.25), R(play(61, chord(0, [50, 57], 0, 0.2, .9), 60, tail=.5), 0, 0)), 0.07, 0.6), JINGLE, 0.9, 0.6)


def heartbeat():
    """One knock from going out."""
    return master(stack(R(thump(120, 52, 0.07, 0.25), 0, 0), R(thump(105, 46, 0.09, 0.35), 0.19, -3), L(W + "impact-deep-soft", 0, -8, 2, dur=.2), L(W + "impact-deep-soft", 0.19, -11, 0, dur=.25)), SOFT + 1, 0.8, 1.0)


def clock_tick():
    """The last ten seconds of a timed match."""
    return master(stack(L(K + "impactWood_light_001", 0, 0, 2), L(W + "mechanical-switch-light", 0, -3), R(play(12, [(0, 0.1, 74, .9)], 60, tail=.4), 0, 0)), SOFT + 1, 0.6)


# --- Abilities: one sound for each of the 36 heroes --------------------------------------------------

def ab_power():
    """Under every ability: a short, hard "on". The hero's own sound does the talking."""
    x = stack(L(W + "impact-deep-hard", 0, -2, 2, dur=.35), L(W + "swish-hard", 0, -3, -3), R(thump(260, 60, 0.09), 0, -1), L(K + "forceField_003", 0, -9, 7, dur=.3))
    return master(x, HIT, 1.0, 0.6)


def hero(x: np.ndarray, room: float = 0.10, size: float = 0.8, sat: float = 0.9, bass: float = 0.6, level: float = ABILITY) -> np.ndarray:
    return master(reverb(x, room, size), level, sat, bass, tail=0.15)


def growl(a: float, b: float, dur: float, seed: int, rough: float = 0.6) -> np.ndarray:
    """A throaty roar: a rough low voice pushed through vowel shapes."""
    rng = np.random.default_rng(seed)
    n = secs(dur)
    wob = 1 + 0.05 * filt(rng.normal(size=(n, 1)), "low", 25, 1)[:, 0] * 20
    v = tone(glide(a, b, dur) * np.clip(wob, .8, 1.25), "saw", 18)
    v *= 1 - rough * (0.5 + 0.5 * np.sin(2 * np.pi * 31 * np.arange(n) / 44100 + 3 * wob))[:, None]
    v += air(dur, seed) * 0.9
    out = sum(filt(v, "band", band) * g for band, g in (((110, 420), 1.0), ((520, 900), 1.1), ((1100, 1700), 0.6), ((2400, 3400), 0.3)))
    return drive(out * 1.6, 1.5) * swell(dur, 0.22, 0.8)


HEROES = {
    # Stampede: hooves, a bull's bellow and a horn
    "rammer": lambda: hero(stack(R(growl(95, 60, 0.95, 1), 0, 2), *[L(W + "impact-deep-firm", t, -4 + i, 2, dur=.22) for i, t in enumerate((0, .13, .26, .39, .50))],
                                 *[L(K + "impactMining_00%d" % i, t, -12, -4, hp=300) for i, t in enumerate((0, .13, .26, .39, .50))], R(play(57, chord(0, [38, 45, 50], 0, .7, 1), 60, tail=.5), 0, 4))),
    # Nitro: ignition, then a jet
    "dash": lambda: hero(stack(L(W + "click-latch-firm", 0, -5), L(K + "thrusterFire_000", 0.03, -1, 5, start=.6, dur=.8), L(W + "whoosh-slow-hard", 0.0, 0, 5), R(tone(glide(180, 900, .5, .5), "saw", 12) * swell(.5, .2), 0.03, -14), R(thump(), 0.03, 0))),
    # Spike Shell: blades springing out all round
    "spike": lambda: hero(stack(*[L(K + "drawKnife%d" % (1 + i % 3), i * .05, -2, 3 - i, p=(-1) ** i * .5) for i in range(4)], *[L(K + "impactMetal_medium_00%d" % i, .04 + i * .05, -7, 2 + i, p=(-1) ** i * .4) for i in range(4)], L(W + "impact-heavy-hard", 0.18, -1))),
    # Chain Lightning
    "volt": lambda: hero(stack(R(zaps(1, .75, 60) * decay(.75, .3), 0, 6), L(W + "cinematic-thunder-big", 0, -1, 5, dur=.9), L(W + "impact-medium-hard", 0, -2, 5), L(K + "laserLarge_000", 0, -10, 4)), .09),
    # Fire Trail: a match the size of a house
    "blaze": lambda: hero(stack(R(wind(1.0, 5, 160, 3800, .18, 1.1), 0, 6), L(K + "explosionCrunch_002", 0, -5, 0), L(W + "whoosh-slow-hard", 0, -2, 1, start=.1), *[L(W + "impact-light-hard", .15 + i * .07 + .03 * (i % 3), -17, 2 + (i * 5) % 7, p=(-1) ** i * .6) for i in range(9)], R(thump(), 0, -1))),
    # Deep Freeze: water turning to ice in half a second
    "frost": lambda: hero(stack(L(K + "impactGlass_medium_001", 0, -3, -3), *[L(K + "impactGlass_light_00%d" % (i % 5), .03 + .045 * i, -6 - i * .5, 8 - i, p=(-1) ** i * .6) for i in range(8)], L(W + "shimmer-medium-bright", 0, -2, 2), R(wind(.8, 6, 900, 7000, .2), 0, -4), L(K + "impactGlass_heavy_002", .36, 0, -5)), .15, 1.2, .5),
    # Toxic Leak: a barrel bursting, then glugging
    "toxic": lambda: hero(stack(L(W + "props-splash", 0, 0, -5), L(W + "impact-heavy-soft", 0, -1), *[L(W + "pop-large-bubble", .15 + i * .1, -1 - i, [-5, -1, -7, 2, -3, 0][i], p=(-1) ** i * .4) for i in range(6)], L(W + "transform-empty", .1, -5, -5, dur=.8), L(K + "slime_000", 0, -14, -8))),
    # Repair: tools at work, then all systems go
    "robo": lambda: hero(stack(L(W + "mechanical-ratchet-light", 0, -2, 2), L(W + "digital-power-up", .1, -2, 5), R(bells([65, 69, 72, 77], .09, program=80, length=.09, vel=.6), .28, -2), R(bells([77, 81, 84, 89], .09, length=.4), .28, -1), L(W + "mechanical-latch-heavy", .28, -4)), .08, .7, .4),
    # Singularity: everything pulled into one point
    "gravity": lambda: hero(stack(L(W + "reverse-whoosh-medium-strong", 0, 0, -3), R(tone(glide(420, 45, 1.0, .7), "saw", 20) * swell(1.0, .55), 0, -8), L(W + "bass-sub-drop-short", .55, 0, 5), L(W + "impact-deep-soft", .72, 0, -2), L(W + "appear-dissolve", .1, -10, -7)), .15, 1.5),
    # Detonate
    "boom": lambda: hero(stack(L(W + "celebration-popper", 0, -9, -8, dur=.2), L(K + "explosionCrunch_000", .0, 0, -2), L(K + "explosionCrunch_003", .0, -1, -1), L(W + "cinematic-drum-big", 0, 0, -1), L(W + "impact-deep-hard", 0, 0), R(thump(240, 34, .3, 1.0), 0, 2), *rubble(41, 8, .2, .8, -14)), .10, 1.1, 1.8, .9, ABILITY + 2),
    # Vanish: a breath, and gone
    "shadow": lambda: hero(stack(L(W + "appear-poof", 0, -2, -5), L(W + "reverse-whoosh-short-soft", 0, 0, -2), R(play(52, chord(0, [50, 53, 56], 0, .5, .7), 60, tail=.6), 0, -2), L(W + "whoosh-medium-soft", .3, -2, -6), R(wind(.8, 8, 300, 2400, .6), 0, -6)), .20, 1.6, .4),
    # Polarity: a magnet's hum snapping on
    "magnet": lambda: hero(stack(R(tone(glide(70, 175, .55, 2) * (1 + .04 * np.sin(np.arange(secs(.55)) * 2 * np.pi * 22 / 44100)), "square", 10) * swell(.55, .8), 0, -6), L(K + "impactMetal_heavy_001", .45, 0, -3), L(K + "impactMetal_medium_003", .45, -4, -7), L(K + "forceField_001", 0, -4, 8), L(W + "cinematic-metal-big", .45, -9, 4, dur=.7))),
    # Body Slam: crowd, bell, weight
    "champ": lambda: hero(stack(L(W + "notification-success-ding-ding", 0, -8, -5), L(W + "celebration-applause-big", 0, -12, 1, start=.3, dur=1.1), R(growl(130, 105, .5, 12, .4), 0, 0), L(W + "whoosh-medium-hard", .1, -3, -4), L(W + "impact-deep-hard", .0, 0))),
    # Buzzsaw
    "saw": lambda: hero(stack(R(filt(tone(glide(90, 330, .9, .35) * (1 + .02 * np.sin(np.arange(secs(.9)) * 2 * np.pi * 60 / 44100)), "saw", 25), "band", (300, 6500)) * swell(.9, .3, .7), 0, 0), L(W + "move-spin", 0, -3, 5, dur=.9), R(filt(air(.9, 13), "band", (3500, 9000)) * swell(.9, .3), 0, -5), L(K + "drawKnife2", 0, -3), L(K + "impactMetal_light_001", 0, -6)), .07),
    # Shockwave: the ground gives
    "quake": lambda: hero(stack(L(W + "impact-deep-firm", 0, 0, -3), L(W + "cinematic-slam-big", 0, -2, -3), L(W + "bass-rumble-short", .03, -1, 3), L(K + "impactMining_002", 0, -3, -7), R(thump(170, 30, .3, .9), 0, 2), *rubble(51, 14, .08, .9, -9)), .08, .9, 1.6, .9, ABILITY + 1),
    # Spore Cloud: a big soft puff
    "spore": lambda: hero(stack(L(W + "appear-poof", 0, 0, -8), L(W + "pop-large-out", 0, 0, -5), L(W + "transform-deflate", .02, -7, -8, dur=.7), *[L(W + "pop-small-bubble", .12 + i * .07, -7, -4 + (i * 7) % 9, p=(-1) ** i * .7) for i in range(8)], R(wind(.9, 15, 220, 1700, .12), 0, -2)), .12, 1.0, .4),
    # Riptide: a wave breaking
    "tide": lambda: hero(stack(R(wind(1.1, 16, 180, 4200, .45, 1.2), 0, 3), L(W + "props-splash", .3, 0, -6), L(W + "props-splash", .42, -3, -2, p=.5), L(W + "whoosh-slow-hard", 0, -4, -4), L(W + "impact-deep-soft", .38, -1), L(W + "transform-fill", .3, -10, 0, dur=.6)), .11, 1.1),
    # Blink: out, and in again
    "void": lambda: hero(stack(L(W + "zip-in-hard", 0, -2, -4, back=True), L(W + "pop-large-in", .16, 0, -4), R(tone(glide(900, 130, .16), "sine", 20) * swell(.16, .7), 0, -5), L(W + "whoosh-fast-hard", .17, -1), R(tone(glide(130, 1400, .2), "sine", 20) * swell(.2, .2), .17, -7), L(W + "shimmer-short-bright", .18, -6, -5), L(W + "impact-heavy-hard", .17, -5)), .16, 1.2, .6),
    # Bloodbite: a hiss and a snap of teeth
    "fang": lambda: hero(stack(R(filt(air(.4, 18), "band", (2600, 8500)) * swell(.4, .7), 0, -4), R(growl(75, 58, .5, 18, .9), 0, -1), L(K + "impactWood_medium_002", .36, -1, 5), L(K + "chop", .36, 0, -1), L(W + "impact-medium-hard", .37, -1), L(K + "knifeSlice", .3, -8, -4), R(play(49, chord(0, [50, 53, 56], .3, .6, .8), 60, tail=.5), 0, -5))),
    # Overpressure: a whistle and a boiler letting go
    "steam": lambda: hero(stack(R(tone(glide(620, 780, .55, .3), "saw", 6) * swell(.55, .25, .7), 0, -9), R(tone(glide(740, 930, .55, .3), "saw", 6) * swell(.55, .25, .7), 0, -11), R(filt(air(1.0, 19), "band", (1800, 9000)) * decay(1.0, .35, .02), 0, 2), L(W + "whoosh-slow-hard", .02, -3), *[L(K + "impactMetal_heavy_00%d" % i, .1 + i * .14, -4, -2, dur=.15) for i in range(4)], R(thump(), 0, 0))),
    # Curse: an old, bad chord
    "pharaoh": lambda: hero(stack(R(play(52, chord(0, [50, 51, 57], 0, .9, .9), 60, tail=.8), 0, 3), R(play(107, [(0, .12, 74, .9), (.12, .12, 75, .9), (.24, .12, 78, .9), (.36, .6, 75, .9)], 60, tail=.6), 0, 0), L(W + "cinematic-metal-big", 0, -5, -5, dur=1.2), L(W + "reverse-whoosh-short-soft", 0, -6, -5), L(W + "impact-deep-soft", 0, -2)), .18, 1.6),
    # Tailwind: a gust that opens up
    "storm": lambda: hero(stack(R(wind(1.1, 21, 280, 5200, .3, 1.0), 0, 5), L(W + "whoosh-slow-medium", 0, 0, -3), R(tone(glide(500, 900, .8, .5), "sine", 9) * swell(.8, .4), .05, -20), L(W + "cinematic-thunder-big", 0.1, -10, 3, dur=.9)), .12, 1.2),
    # Brambles: vines tearing up through stone
    "thorn": lambda: hero(stack(L(W + "transform-grow", 0, -2, -5), *[L(K + "creak%d" % (1 + i % 3), i * .1, -7, [-3, 2, -6][i % 3], p=(-1) ** i * .4) for i in range(4)], *[L(K + "footstep_grass_00%d" % i, .05 + i * .09, -4, -2 + i, p=(-1) ** i * .5) for i in range(5)], L(K + "chop", .4, -5, -4), L(W + "impact-heavy-firm", 0, -1))),
    # Groove: one bar of the best party in town
    "disco": lambda: hero(stack(L(P + "bd_haus", 0, 0), L(W + "click-clap-firm", .24, -2), L(P + "bd_haus", .48, 0), L(P + "drum_cymbal_open", .12, -13, dur=.12), L(P + "drum_cymbal_open", .36, -13, dur=.12), R(play(62, chord(0, [62, 65, 69, 74], 0, .1, 1) + chord(0, [62, 65, 69, 74], .24, .08, .8) + chord(0, [65, 69, 72, 77], .48, .35, 1), 60, tail=.5), 0, 4),
                                R(play(38, [(0, .1, 38, 1), (.12, .08, 50, .8), (.24, .1, 38, .9), (.36, .08, 50, .8), (.48, .25, 41, 1)], 60, tail=.4), 0, 2)), .06, .6),
    # Dragon Scales: armour plates, and what wears them
    "draco": lambda: hero(stack(R(growl(82, 52, .9, 25, .7), 0, 2), *[L(K + "impactPlate_medium_00%d" % i, i * .06, -4, -3 + i, p=(-1) ** i * .5) for i in range(5)], R(wind(.8, 25, 200, 2600, .3), .1, -5), L(W + "impact-deep-hard", .28, -2))),
    # Switcheroo: a drum roll and a pop
    "jester": lambda: hero(stack(R(play(13, [(i * .045, .1, k, .9) for i, k in enumerate([74, 77, 81, 84, 81, 86])], 60, tail=.5), 0, 3), L(W + "zip-in-hard", 0, -4), L(W + "pop-large-in", .27, 1), L(W + "move-spring", .27, -7, 4, dur=.5), L(W + "props-shop-bell", .27, -11, 4, dur=.7)), .09, .7, .5, .3),
    # Bubblegum: chew, stretch, pop
    "candy": lambda: hero(stack(L(W + "transform-stretch", 0, -7, 0, dur=.4), L(W + "transform-inflate", .0, -9, 4, dur=.4), L(W + "pop-large-in", .36, 2, -2), L(W + "pop-medium-bubble", .44, -3, 2), L(W + "pop-medium-bubble", .54, -5, 6), R(bells([77, 84, 89], .07, program=12, length=.2), .36, 0)), .08, .6, .5, .3),
    # Iaido: silence, steel, and a bell
    "shogun": lambda: hero(stack(L(K + "drawKnife1", 0, 0, -2), L(K + "knifeSlice", .24, 0, 1), L(W + "swish-hard", .26, 0, 1), L(K + "impactBell_heavy_001", .27, -6, 8), R(tone(glide(2349, 2349, 1.0), "sine", 5) * decay(1.0, .3), .27, -15), R(play(107, [(0.27, .5, 62, 1)], 60, tail=.6), 0, 0), L(W + "impact-heavy-hard", .27, -4)), .15, 1.4),
    # Tractor Beam: a flying saucer locking on
    "alien": lambda: hero(stack(R(tone(620 + 260 * np.sin(np.arange(secs(1.0)) * 2 * np.pi * 9 / 44100), "sine", 12) * swell(1.0, .15, .6), 0, -3), R(tone(310 + 130 * np.sin(np.arange(secs(1.0)) * 2 * np.pi * 9 / 44100), "square", 12) * swell(1.0, .15, .6), 0, -14), L(K + "forceField_002", 0, -3, 4), L(K + "laserLarge_002", 0, -8, -3), L(W + "digital-scan-clear", 0, -8, 0)), .14, 1.1, .5),
    # Bulwark: a shield set in the ground
    "knight": lambda: hero(stack(L(K + "impactMetal_heavy_002", 0, 0, -5), L(K + "impactBell_heavy_000", 0, -2, -3), L(K + "impactPlate_heavy_003", 0, -1, -3), L(W + "impact-deep-firm", 0, 0), L(W + "cinematic-metal-big", 0, -4, 0, dur=1.2), R(play(60, chord(0, [50, 57], 0, .6, .9), 60, tail=.5), 0, 0)), .12, 1.0),
    # Swarm: they are awake
    "hive": lambda: hero(stack(*[R(filt(tone(f * (1 + .07 * np.sin(np.arange(secs(1.0)) * 2 * np.pi * r / 44100 + i)), "saw", 9), "high", 260) * swell(1.0, .3 + .1 * i, .8), i * .04, -9, (-1) ** i * .8) for i, (f, r) in enumerate(((190, 7), (228, 9), (251, 6), (310, 11), (164, 5)))], L(W + "impact-medium-firm", 0, -3), L(P + "perc_swash", 0, -6)), .05, .5, .8, .3),
    # Hot Feet: ow, ow, ow, go
    "chilli": lambda: hero(stack(*[L(W + "impact-medium-soft", t, 0, 5 + i) for i, t in enumerate((0, .08, .16, .24))], *[R(filt(air(.12, 30 + i), "band", (2500, 9000)) * decay(.12, .04), t, -3) for i, t in enumerate((0, .08, .16, .24))], R(wind(.8, 31, 220, 5000, .2), .26, 4), L(W + "whoosh-medium-hard", .24, -2, 2), R(play(56, [(.0, .07, 74, .9), (.08, .07, 77, .9), (.16, .07, 80, .9), (.26, .25, 81, 1)], 60, tail=.4), 0, 0))),
    # Rewind: time running backwards
    "wizard": lambda: hero(stack(R(play(14, [(0, 1.0, 74, .8), (0, 1.0, 81, .8)], 60, tail=.2)[::-1][:secs(.65)] * np.linspace(0, 1, secs(.65))[:, None], 0, 4), *[L(W + "time-clock-fast", t, -5, 3 + i * 2, dur=.07) for i, t in enumerate((0, .16, .29, .39, .47, .53, .58))], L(W + "reverse-whoosh-short-strong", .15, -4), L(W + "shimmer-medium-sparkle", .63, -4), R(bells([74, 81], .0, length=.6), .64, 2)), .16, 1.4, .4, .3),
    # Swerve: throttle, tyres
    "biker": lambda: hero(stack(R(drive(filt(tone(np.concatenate([glide(58, 150, .35), glide(105, 175, .5)]), "saw", 22), "low", 2600) * 1.5, 2.0) * swell(.85, .3, .5)[:secs(.35) + secs(.5)], 0, 0), R(filt(tone(np.random.default_rng(2).normal(1, .012, secs(.3)) * 1150, "saw", 30), "band", (900, 5000)) * swell(.3, .3), .33, -10), L(W + "whoosh-medium-hard", .3, -5)), .06, .5, 1.2),
    # Airstrike: radio, lock, and the whistle coming down
    "target": lambda: hero(stack(L(W + "digital-interference", 0, -14, 4, dur=.15), *[R(tone(glide(1480, 1480, .06), "square", 4) * swell(.06, .2, .3), t, -12) for t in (.05, .15, .25)], R(tone(glide(1900, 620, .8, 1.2), "sine", 10) * swell(.8, .75), .3, -5), L(W + "faller-1s-strong", .3, -5), L(W + "impact-medium-hard", 0, -4)), .10, 1.0, .5, .3),
    # Frenzy: two low notes everybody knows to fear, then teeth
    "shark": lambda: hero(stack(R(play(43, [(0, .16, 38, 1), (.18, .16, 39, 1), (.36, .1, 38, 1), (.47, .1, 39, 1), (.58, .3, 38, 1)], 60, tail=.4), 0, 6), R(play(58, [(0, .16, 38, 1), (.18, .16, 39, 1), (.36, .1, 38, 1), (.47, .1, 39, 1), (.58, .3, 38, 1)], 60, tail=.4), 0, 4), L(W + "props-splash", .56, -3, -4), L(K + "chop", .6, -2, -4), R(growl(100, 70, .4, 36, .8), .56, 0))),
}


# --- When an ability lands ------------------------------------------------------------------------------

FINISHERS = {
    "fin_crash": lambda: hero(stack(L(W + "impact-deep-hard", 0, 0, -2), L(W + "cinematic-slam-big", 0, -1, 0, dur=1.1), L(K + "explosionCrunch_000", 0, -3), L(K + "impactPlate_heavy_004", 0, -2, -3), R(thump(200, 34, .25, .8), 0, 2), *rubble(61, 10, .1, .8, -11)), .10, .9, 1.9, .9, BIG),
    "fin_slam": lambda: hero(stack(L(W + "impact-deep-firm", 0, 0, -1), L(K + "impactPunch_heavy_003", 0, 0), L(W + "cinematic-drum-big", 0, -1, 2, dur=1.0), L(K + "impactMining_003", 0, -5, -3), R(thump(230, 40, .2, .7), 0, 1)), .09, .8, 1.7, .9, BIG),
    "fin_boom": lambda: hero(stack(L(K + "explosionCrunch_003", 0, 0, 0), L(K + "explosionCrunch_001", 0, -3, -3), L(W + "cinematic-drum-massive", 0, -1, 1, dur=1.5), L(W + "impact-deep-hard", 0, 0), R(thump(250, 32, .3, 1.0), 0, 2), *rubble(63, 10, .2, 1.0, -13)), .11, 1.2, 1.9, .9, BIG + .5),
    "fin_zap": lambda: hero(stack(R(zaps(7, .45, 90) * decay(.45, .16), 0, 6), L(W + "impact-heavy-hard", 0, -1, 4), L(W + "digital-interference", 0, -10, 5, dur=.3), L(W + "cinematic-thunder-big", 0, -4, 7, dur=.5)), .07, .6, 1.2, .5, HIT + 1.5),
    "fin_freeze": lambda: hero(stack(L(K + "impactGlass_heavy_004", 0, 0, -6), L(K + "impactGlass_medium_002", 0, 0, -2), *[L(K + "impactGlass_light_00%d" % (i % 5), .04 + .04 * i, -5 - i, 3 + i, p=(-1) ** i * .6) for i in range(6)], L(W + "impact-heavy-hard", 0, -2), L(W + "shimmer-medium-bright", .05, -5)), .14, 1.1, .7, .5, HIT + 1.5),
    "fin_curse": lambda: hero(stack(L(W + "cinematic-metal-big", 0, -3, -7, dur=1.0), R(play(52, chord(0, [50, 51, 56], 0, .5, 1), 60, tail=.6), 0, 3), L(W + "impact-deep-soft", 0, 0), L(W + "faller-1s-soft", 0, -7, -6)), .16, 1.4, .7, .5, HIT + .5),
    "fin_heal": lambda: hero(stack(L(W + "transform-fill", 0, -9, 6, dur=.4), R(bells([69, 74, 77, 81], .06, program=11, length=.5), 0, 3), R(bells([81, 86, 89], .06, length=.4), .06, -3), L(W + "shimmer-short-soft", .08, -5)), .12, 1.0, .3, .0, HIT),
    "fin_spike": lambda: hero(stack(L(K + "impactMetal_medium_002", 0, 0, 1), L(K + "knifeSlice2", 0, -2), L(K + "impactMetal_light_003", .02, -5, 3), L(W + "impact-medium-hard", 0, 0), L(W + "impact-heavy-hard", 0, -4)), .06, .5, 1.0, .4, HIT + .5),
    "fin_well": lambda: hero(stack(L(W + "bass-sub-drop-medium", 0, 0, 6, dur=1.4), L(W + "reverse-whoosh-short-strong", 0, -3, -5), L(W + "impact-deep-hard", .4, 0, -4), R(tone(glide(300, 40, 1.0), "saw", 25) * swell(1.0, .4), 0, -9), L(K + "explosionCrunch_001", .4, -7, -5)), .15, 1.6, 1.2, .8, HIT + 1.5),
    "fin_slash": lambda: hero(stack(L(K + "knifeSlice", 0, 1, 2, start=.08), L(W + "swish-hard", 0, 0, 3), L(W + "impact-heavy-hard", .04, 0), L(K + "impactMetal_medium_004", .04, -3, 4), L(W + "cinematic-metal-big", .04, -8, 7, dur=.9), L(K + "impactPunch_heavy_001", .04, -2)), .12, 1.1, 1.1, .6, HIT + 1.5),
    "fin_ambush": lambda: hero(stack(L(W + "swish-hard", 0, 0, -2), L(W + "impact-heavy-hard", .05, 0), L(W + "appear-poof", .05, -4, -4), L(K + "impactPunch_medium_001", .05, -1), R(play(49, chord(0, [62, 63, 68], .05, .2, 1), 60, tail=.5), 0, 0)), .12, 1.0, .9, .6, HIT + 1),
    "fin_steam": lambda: hero(stack(R(filt(air(.7, 71), "band", (1600, 9000)) * decay(.7, .22, .005), 0, 2), L(K + "impactMetal_heavy_003", 0, 0, -3), L(W + "impact-heavy-hard", 0, -2)), .07, .6, .9, .5, HIT),
}


# --- Daily side game ----------------------------------------------------------------------------------------

def tt_land(i: int):
    return master(stack(L(W + "impact-medium-hard", 0, 0, -2 + i), L(K + "impactMining_00%d" % i, 0, -4, 3, hp=500), L(K + "impactPlate_light_00%d" % (i + 1), 0, -8), R(thump(240, 100, .04, .2), 0, -3)), HIT - 1, 0.8, 0.5)


def tt_pop():
    """One token smashing. The game raises the pitch along a chain, so it carries a clear note."""
    x = stack(L(W + "pop-large-in", 0, 0), L(W + "impact-medium-hard", 0, -2, 2), L(K + "impactMining_004", 0, -6, 5, hp=600), R(bells([77], 0, length=.35, program=12, vel=1), 0, 5), R(bells([89], 0, length=.3) * decay(2.3, .15), 0, -5), *rubble(81, 3, .05, .16, -15))
    return master(reverb(x, .06, .5), HIT - 1, 0.7, 0.3)


def tt_tumble():
    rng = np.random.default_rng(82)
    hits = [L(K + ["impactMining_00%d", "impactPlate_medium_00%d", "impactPlank_medium_00%d"][i % 3] % rng.integers(0, 5), .02 + .08 * i + .006 * i * i * .5, -i * .8, rng.uniform(-6, 3), p=rng.uniform(-.7, .7), dur=.3) for i in range(9)]
    return master(reverb(stack(L(W + "bass-rumble-short", 0, -3, 4, dur=1.1), *hits, *[(a, h * .6) for a, h in rubble(83, 10, .1, .9, -8)]), .08, .8), HIT + .5, 1.1, 0.7)


def tt_push():
    """The stone wall grinds one step in and stops with a thud."""
    g = air(.6, 84)
    grind = (filt(g, "band", (160, 700)) + filt(g, "band", (1200, 3200)) * .35) * (0.55 + .45 * np.abs(np.sin(np.arange(secs(.6)) * 2 * np.pi * 15 / 44100)))[:, None] * swell(.6, .5, .5)
    return master(reverb(stack(R(grind, 0, 4), L(W + "foley-wood-slide", 0, -10, -8, dur=.6), L(W + "impact-deep-hard", .52, 0, -2), L(W + "cinematic-slam-big", .52, -4, -2, dur=.9), R(thump(170, 36, .18, .6), .52, 1), *[(a + .55, h) for a, h in rubble(85, 6, 0, .4, -14)]), .09, .8), HIT + 1.5, 1.3, 0.8)


# --- The list ---------------------------------------------------------------------------------------------------

SINGLE = [ui_click, ui_back, ui_select, ui_confirm, ui_start, ui_denied, screen_change, aim_tick, settled, slide, ko_final, count, go, victory, triumph,
          defeat, reward, reward_big, challenge_done, level_up, mastery_up, trophies, mvp, drop_land, drop_open, trap_heal, trap_power,
          trap_launch, trap_warp, crate_crack, crate_smash, ability_ready, match_found, lock_in, heartbeat, clock_tick, ab_power,
          tt_pop, tt_tumble, tt_push]

SFX = {f.__name__: f for f in SINGLE}
SFX |= FINISHERS
SFX |= {"ab_" + name: f for name, f in HEROES.items()}
# Sounds you hear all the time come in several takes: name_1, name_2...
for fn, takes in ((launch, 3), (hit_light, 4), (hit_heavy, 4), (smash, 2), (bumper, 2), (ko, 2), (coins, 2), (drop_tap, 3), (tt_land, 3)):
    for take in range(takes):
        SFX["%s_%d" % (fn.__name__, take + 1)] = lambda fn=fn, take=take: fn(take)
for surface in ("stone", "ice", "brass"):
    for take in range(3):
        SFX["wall_%s_%d" % (surface, take + 1)] = lambda take=take, surface=surface: wall(take, surface)
