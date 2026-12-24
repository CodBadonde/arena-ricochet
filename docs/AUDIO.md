# Audio

How the sound of the game is made, mixed and played (D-093). Licences: `assets/audio/CREDITS.md`.

## Rebuilding

```
apt install fluidsynth musescore-general-soundfont-lossless ffmpeg
pip install numpy scipy
python3 tools/audio/build_audio.py            # everything, about a minute
python3 tools/audio/build_audio.py ko_1 go    # only these
```

| File | What |
|---|---|
| `tools/audio/sounds.py` | One short recipe per effect: which recordings, how loud, how high, when |
| `tools/audio/music.py` | The music, written out as notes and drum patterns |
| `tools/audio/mixkit.py` | The desk: loading, reverb, saturation, limiter, loudness |
| `tools/audio/sources/` | The recordings (all CC0) |
| `scripts/data/sound_bank.gd` | The names the game knows. A new sound goes here too |
| `scripts/autoload/sound.gd` | Plays them |

## Rules

- **Loudness is set in one place**: the families at the top of `sounds.py` (buttons quietest, then rewards and abilities, hits, big hits, the last knockout). Volumes in the game code say how near or important something is, not how loud the file is.
- **It has to work on a phone speaker**, which plays almost nothing under 250 Hz. `master()` adds overtones to deep sounds and makes sure no effect loses more than about 5.5 dB there.
- **One key**: music, jingles, countdown and rewards are in D minor or F major.
- **Often heard means several takes** (`SoundBank.TAKES`); the same take never plays twice in a row.
- **Every hero has their own ability sound**, `ab_<hero id>`. A new hero needs one.

## What the game does with it

- Music has two layers in a battle. The second (war drums, racing strings) comes in when two are left out of a crowd, when somebody in a duel is nearly out, or in the last 15 seconds (`BattleFeel.is_close`).
- The music dips for a moment under loud effects (a compressor on the Music bus that listens to SFX).
- Your own stone rumbles while it slides. Walls sound like rock, ice or brass, by arena.
- You hear your heartbeat at 25% health, a tick for each of the last 10 seconds, and a chime when your ability is charged.
- The menu backdrop battle stays silent.
