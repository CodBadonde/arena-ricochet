#!/usr/bin/env python3
"""Builds every sound effect and music track in assets/audio/. See docs/AUDIO.md.

    python3 tools/audio/build_audio.py              everything
    python3 tools/audio/build_audio.py ko_1 go      only these

Needs numpy, scipy, ffmpeg, fluidsynth and the MuseScore General SoundFont
(on Ubuntu: apt install fluidsynth musescore-general-soundfont-lossless).
"""

from __future__ import annotations

import os
import sys
from concurrent.futures import ProcessPoolExecutor

import mixkit
import music
import sounds

OUT_DIR = os.path.join(mixkit.HERE, "..", "..", "assets", "audio")


def build(name: str) -> str:
    is_music = name in music.MUSIC
    x = (music.MUSIC if is_music else sounds.SFX)[name]()
    mixkit.write_ogg(os.path.join(OUT_DIR, name + ".ogg"), x, 4 if is_music else 5)
    return "%-16s %5.2f s  %5.1f loud" % (name, len(x) / mixkit.SR, mixkit.loudness(x))


def main() -> None:
    if not mixkit.have_instruments():
        sys.exit("fluidsynth or the SoundFont is missing: see the top of this file")
    names = sys.argv[1:] or list(sounds.SFX) + list(music.MUSIC)
    with ProcessPoolExecutor() as pool:
        for line in pool.map(build, names):
            print(line)


if __name__ == "__main__":
    main()
