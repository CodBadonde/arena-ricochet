"""Turns films of the game into upright 1080x1920 videos for TikTok, Shorts and Reels.

  python3 tools/community/edit_clips.py FILMS OUT [names]

FILMS holds the .avi films and .log files made by film_clips.sh. The words sit
where the apps' own buttons and captions don't cover them.
"""
import re
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FONT = str(ROOT / "assets/fonts/RussoOne-Regular.ttf")
W, H = 1080, 1920
GAME_Y = 330  # the 1080x1350 film starts here
END = 1.8  # seconds of end card

# name: (words at the top, speed, seconds to drop at the start and the end)
CLIPS = {
    "bull": (["1 BULL.", "4 KNOCKOUTS."], 1.0, 0.0, 0.9),
    "bank": (["NOBODY IS SAFE", "BEHIND A WALL"], 1.0, 0.0, 0.0),
    "powers": (["WHICH POWER", "WOULD YOU PICK?"], 1.0, 0.0, 0.0),
    "royale": (["8 HEROES. WHO WINS?", "Guess before the end"], 1.3, 0.0, 0.0),
    "paint": (["MOST COLOUR WINS"], 2.5, 0.0, 0.0),
}


def run(*args: object) -> None:
    subprocess.run(["ffmpeg", "-nostdin", "-v", "error", "-y", *map(str, args)], check=True)


def words(d: ImageDraw.ImageDraw, lines: list[str], top: int, bottom: int, most: int = 92) -> None:
    fonts = []
    for i, line in enumerate(lines):
        size = most if line.isupper() else 54
        while ImageFont.truetype(FONT, size).getlength(line) > W - 130:
            size -= 2
        fonts.append(ImageFont.truetype(FONT, size))
    gap = 12
    tall = sum(f.size for f in fonts) + gap * (len(lines) - 1)
    y = (top + bottom - tall) / 2
    for i, (line, f) in enumerate(zip(lines, fonts)):
        d.text((W / 2, y + f.size / 2), line, font=f, anchor="mm", fill="#ffd54a" if i == 0 else "white",
               stroke_width=9, stroke_fill="#10131f")
        y += f.size + gap


def end_card(path: Path) -> None:
    art = Image.open(ROOT / "assets/ui/key_art.jpg").convert("RGB")
    k = H / art.height
    art = art.resize((round(art.width * k), H))
    x = (art.width - W) // 2
    art = ImageEnhance.Brightness(art.crop((x, 0, x + W, H)).filter(ImageFilter.GaussianBlur(10))).enhance(0.5)
    logo = Image.open(ROOT / "assets/ui/logo.png")
    logo = logo.resize((940, round(940 * logo.height / logo.width)))
    art.paste(logo, (70, 560), logo)
    words(ImageDraw.Draw(art), ["COMING TO ANDROID", "Follow to watch it get made"], 1080, 1260, 76)
    art.save(path)


def seconds(films: Path, name: str) -> list[tuple[float, float]]:
    log = (films / f"{name}.log").read_text()
    return [(float(a), float(b)) for a, b in re.findall(r"clip from ([\d.]+) to ([\d.]+)", log)]


ENCODE = ["-r", "60", "-c:v", "libx264", "-preset", "veryfast", "-crf", "24", "-pix_fmt", "yuv420p", "-color_range", "tv",
          "-c:a", "aac", "-b:a", "160k", "-ar", "48000", "-movflags", "+faststart"]
LOUD = "loudnorm=I=-15:TP=-1.5:LRA=11,aresample=48000"


def tail(n_video: str, n_audio: str, end: int) -> str:
    """Joins the end card on and evens out the sound."""
    return (f"[{end}:v]fps=60,format=yuv420p,setsar=1,setpts=PTS-STARTPTS[e];anullsrc=r=48000:cl=stereo,atrim=0:{END}[es];"
            f"[{n_audio}]{LOUD},aformat=channel_layouts=stereo[s];[{n_video}][s][e][es]concat=n=2:v=1:a=1[v][a]")


def make(films: Path, out: Path, tmp: Path, name: str) -> None:
    lines, speed, cut_in, cut_out = CLIPS[name]
    over = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    words(ImageDraw.Draw(over), lines, 130, GAME_Y - 10)
    over.save(tmp / f"{name}.png")
    args, graph, parts = [], "", seconds(films, name)
    for i, (a, b) in enumerate(parts):
        args += ["-ss", a + cut_in, "-t", b - cut_out - a - cut_in, "-i", films / f"{name}.avi"]
        graph += f"[{i}:v]setpts=PTS-STARTPTS[p{i}];[{i}:a]asetpts=PTS-STARTPTS[q{i}];"
    n = len(parts)
    args += ["-loop", 1, "-t", 200, "-i", tmp / f"{name}.png", "-loop", 1, "-t", END, "-i", tmp / "end.png"]
    graph += "".join(f"[p{i}][q{i}]" for i in range(n)) + f"concat=n={n}:v=1:a=1[j][ja];"
    graph += f"[j]setpts=PTS/{speed},fps=60,format=yuv420p,setsar=1,split[g][b];[ja]atempo={speed}[sound];"
    graph += (f"[b]scale=270:338,crop=190:338,gblur=sigma=8,scale={W}:{H},eq=brightness=-0.09[bg];"
              f"[bg][g]overlay=0:{GAME_Y}[m];[m][{n}:v]overlay=shortest=1,format=yuv420p,setsar=1[t];")
    run(*args, "-filter_complex", graph + tail("t", "sound", n + 1), "-map", "[v]", "-map", "[a]", *ENCODE, out / f"{name}.mp4")


def day1(films: Path, out: Path, tmp: Path) -> None:
    """The first playable build above today's, side by side in time."""
    a_old = float(re.search(r"clip from ([\d.]+)", (films / "old.log").read_text()).group(1))
    a, b = seconds(films, "now")[0]
    length = min(b - a, 7.7)
    over = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    d = ImageDraw.Draw(over)
    words(d, ["SAME GAME.", "4 DAYS APART."], 130, 320)
    for y, text in ((330, "DAY 1"), (1010, "DAY 5")):
        d.rounded_rectangle((30, y + 24, 250, y + 100), 18, fill="#10131fe0")
        d.text((140, y + 62), text, font=ImageFont.truetype(FONT, 54), anchor="mm", fill="#ffd54a")
    over.save(tmp / "day1.png")
    graph = (f"[1:v]setpts=PTS-STARTPTS,fps=60,split[n][b];[b]scale=608:342,crop=192:342,gblur=sigma=8,scale={W}:{H},eq=brightness=-0.1[bg];"
             f"[0:v]setpts=PTS-STARTPTS,fps=60,scale={W}:-2[o];[n]scale={W}:-2[n2];"
             f"[bg][o]overlay=0:330[x];[x][n2]overlay=0:1010[y];[y][2:v]overlay=shortest=1,format=yuv420p,setsar=1[t];")
    run("-ss", a_old, "-t", length, "-i", films / "old.avi", "-ss", a, "-t", length, "-i", films / "now.avi",
        "-loop", 1, "-t", 200, "-i", tmp / "day1.png", "-loop", 1, "-t", END, "-i", tmp / "end.png",
        "-filter_complex", graph + tail("t", "1:a", 3), "-map", "[v]", "-map", "[a]", *ENCODE, out / "day1.mp4")


def pause(out: Path, tmp: Path) -> None:
    """All 36 heroes, ten a second, to pause on. The ground stays still, so nothing flashes. Loops."""
    ids = re.findall(r'"id": "(\w+)"', (ROOT / "scripts/data/character_roster.gd").read_text())
    ids = [i for n, i in enumerate(ids) if i not in ids[:n] and (ROOT / f"assets/poses/{i}.png").exists()]
    ids = [ids[(n * 7) % len(ids)] for n in range(len(ids))]
    assert len(set(ids)) == 36, ids
    bg = Image.open(ROOT / "assets/ui/lobby.jpg").convert("RGB")
    k = H / bg.height
    bg = bg.resize((round(bg.width * k), H))
    x = (bg.width - W) // 2
    bg = ImageEnhance.Brightness(bg.crop((x, 0, x + W, H)).filter(ImageFilter.GaussianBlur(14))).enhance(0.55)
    words(ImageDraw.Draw(bg), ["PAUSE TO GET", "YOUR HERO"], 130, 340)
    for n, i in enumerate(ids):
        pose = Image.open(ROOT / f"assets/poses/{i}.png").convert("RGBA")
        pose = pose.crop(pose.getbbox())
        k = min(900 / pose.width, 1000 / pose.height)
        pose = pose.resize((round(pose.width * k), round(pose.height * k)))
        frame = bg.copy()
        frame.paste(pose, ((W - pose.width) // 2, 1390 - pose.height), pose)
        words(ImageDraw.Draw(frame), [i.upper()], 1400, 1540, 110)
        frame.save(tmp / f"hero_{n:02d}.jpg", quality=93)
    tick = ROOT / "assets/audio/aim_tick.ogg"
    run("-stream_loop", 1, "-framerate", 10, "-i", tmp / "hero_%02d.jpg", "-i", tick, "-i", ROOT / "assets/audio/music_menu.ogg",
        "-filter_complex", "[1:a]aresample=48000,apad,atrim=0:0.1,aloop=loop=71:size=4800,volume=0.5[k];[2:a]atrim=0:7.2,aresample=48000[m];"
        f"[m][k]amix=inputs=2:normalize=0,{LOUD}[a];[0:v]scale=out_range=tv,format=yuv420p[v]",
        "-map", "[v]", "-map", "[a]", "-t", 7.2, *ENCODE, out / "pause.mp4")


def main() -> None:
    films, out = Path(sys.argv[1]), Path(sys.argv[2])
    tmp = films / "parts"
    out.mkdir(parents=True, exist_ok=True)
    tmp.mkdir(exist_ok=True)
    end_card(tmp / "end.png")
    for name in sys.argv[3:] or [*CLIPS, "day1", "pause"]:
        if name == "day1":
            day1(films, out, tmp)
        elif name == "pause":
            pause(out, tmp)
        else:
            make(films, out, tmp, name)
        print(name, (out / f"{name}.mp4").stat().st_size // 1024, "KB")


main()
