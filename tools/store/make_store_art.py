"""Builds the Google Play pictures from game art and screenshots.

  godot --path . --resolution 1920x1080 --fixed-fps 30 -- --ui-tour --screens=store,tumble --shots=SHOTS
  python3 tools/store/make_store_art.py SHOTS OUT

Google's rules (checked 2026-12-23): icon 512x512 PNG; banner 1024x500 without
alpha; screenshots 16:9, at least 1920x1080, words on at most 20% of a picture,
no "best", "free", "play now" or rankings.
"""
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageFont

ROOT = Path(__file__).resolve().parents[2]
FONT = str(ROOT / "assets/fonts/RussoOne-Regular.ttf")
W, H = 1920, 1080
BAND = 150

# screenshot, words above it, part of it to use (the film bars of the last knockout go)
PHONE = [
    ("store_smash_027", "BIG HITS, BIGGER KNOCKOUTS", None),
    ("store_aim_4", "PULL BACK, AIM, LET GO", None),
    ("store_blast_013", "EVERY HERO HAS A POWER", None),
    ("store_finish_220", "LAST ONE STANDING WINS", (222, 125, 1698, 955)),
    ("store_capture_6", "CAPTURE THE MOST FLOOR", None),
    ("store_heroes_draco", "36 HEROES TO UNLOCK", None),
    ("store_results_320", "COINS, XP AND TROPHIES", None),
    ("tumble_big_3", "A NEW PUZZLE EVERY DAY", None),
]
TABLET = ["store_smash_027", "store_aim_4", "store_blast_013", "store_capture_6", "store_heroes_draco", "store_results_320"]


def save(img: Image.Image, path: Path) -> None:
    img.convert("RGB").save(path)
    print(path.name, img.size, path.stat().st_size // 1024, "KB")


def words(text: str, size: int) -> Image.Image:
    """Gold letters with a dark edge, like the game's own headings."""
    font = ImageFont.truetype(FONT, size)
    edge = size // 9
    x0, y0, x1, y1 = font.getbbox(text, stroke_width=edge)
    box = (x1 - x0, y1 - y0)
    layer = Image.new("RGBA", box, (0, 0, 0, 0))
    ImageDraw.Draw(layer).text((-x0, -y0), text, font=font, fill="#10131f", stroke_width=edge, stroke_fill="#10131f")
    letters = Image.new("L", box, 0)
    ImageDraw.Draw(letters).text((-x0, -y0), text, font=font, fill=255)
    gold = Image.linear_gradient("L").resize(box)
    gold = Image.composite(Image.new("RGB", box, "#f59a1b"), Image.new("RGB", box, "#ffe27a"), gold)
    layer.paste(gold, (0, 0), letters)
    return layer


def framed(shot: Image.Image, text: str) -> Image.Image:
    back = shot.resize((W // 8, H // 8)).filter(ImageFilter.GaussianBlur(7)).resize((W, H))
    out = ImageEnhance.Brightness(back).enhance(0.42)
    h = H - BAND - 24
    w = h * 16 // 9
    x = (W - w) // 2
    ImageDraw.Draw(out).rounded_rectangle((x - 7, BAND - 7, x + w + 6, BAND + h + 6), 24, fill="#f5a623")
    mask = Image.new("L", (w, h), 0)
    ImageDraw.Draw(mask).rounded_rectangle((0, 0, w - 1, h - 1), 18, fill=255)
    out.paste(shot.resize((w, h), Image.LANCZOS), (x, BAND), mask)
    title = words(text, 88)
    out.paste(title, ((W - title.width) // 2, (BAND - 7 - title.height) // 2), title)
    return out


def figure(name: str, height: int, flip: bool, glow: str) -> Image.Image:
    img = Image.open(ROOT / f"assets/poses/{name}.png").convert("RGBA")
    img = img.crop(img.getbbox())
    img = img.resize((img.width * height // img.height, height), Image.LANCZOS)
    if flip:
        img = img.transpose(Image.FLIP_LEFT_RIGHT)
    pad = 60
    out = Image.new("RGBA", (img.width + 2 * pad, img.height + 2 * pad), (0, 0, 0, 0))
    shape = Image.new("L", out.size, 0)
    shape.paste(img.getchannel("A"), (pad, pad))
    light = shape.filter(ImageFilter.GaussianBlur(26))
    out.paste(Image.new("RGBA", out.size, glow), (0, 0), light)
    out.alpha_composite(img, (pad, pad))
    return out


def banner() -> Image.Image:
    """Drawn at twice the size. The logo stays in the middle: Google may cut the edges."""
    w, h = 2048, 1000
    # Blue on the left and orange on the right, the logo's two colours, meeting in a burst
    out = Image.composite(Image.new("RGB", (w, h), "#f27a12"), Image.new("RGB", (w, h), "#1557c0"),
                          Image.linear_gradient("L").rotate(90).resize((w, h))).convert("RGBA")
    rays = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(rays)
    for turn in range(0, 360, 15):
        draw.pieslice((w // 2 - 1300, h // 2 - 1300, w // 2 + 1300, h // 2 + 1300), turn + 2, turn + 9, fill=70)
    out.paste(Image.new("RGBA", (w, h), "#fff0b8"), (0, 0), rays)
    floor = Image.open(ROOT / "assets/arenas/arena_02.jpg").convert("L").resize((w, w * 9 // 16)).crop((0, 76, w, 76 + h))
    out = ImageChops.overlay(out.convert("RGB"), ImageEnhance.Contrast(floor).enhance(1.2).convert("RGB")).convert("RGBA")
    light = Image.radial_gradient("L").resize((1700, 1300)).point(lambda v: max(0, 200 - v * 5 // 4))
    out.paste(Image.new("RGBA", light.size, "#fff2c0"), ((w - 1700) // 2, -150), light)
    for name, height, x, y, flip, glow in FIGURES:
        hero = figure(name, height, flip, glow)
        out.paste(hero, (x, y), hero)
    logo = Image.open(ROOT / "assets/ui/logo.png").convert("RGBA")
    logo = logo.crop(logo.getbbox())
    logo = logo.resize((1060, logo.height * 1060 // logo.width), Image.LANCZOS)
    x, y = (w - logo.width) // 2, (h - logo.height) // 2
    shade = Image.new("L", (w, h), 0)
    shade.paste(logo.getchannel("A"), (x, y + 14))
    shade = shade.resize((w // 4, h // 4)).filter(ImageFilter.GaussianBlur(7)).resize((w, h))
    out.paste(Image.new("RGBA", (w, h), "#0a0c18"), (0, 0), shade)
    out.alpha_composite(logo, (x, y))
    return out.resize((1024, 500), Image.LANCZOS)


# hero, height, left, top, flipped, light round them; back to front
FIGURES = [
    ("rammer", 1000, -110, 0, False, "#ffc04a"),
    ("draco", 960, 1330, 20, True, "#ffe9a0"),
]


def main() -> None:
    shots, out = Path(sys.argv[1]), Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    save(banner(), out / "banner_1024x500.png")
    # Our icon has no see-through parts, but Google asks for a 32-bit file
    icon = out / "icon_512.png"
    Image.open(ROOT / "icon.png").convert("RGBA").save(icon)
    print(icon.name, icon.stat().st_size // 1024, "KB")
    for i, (name, text, part) in enumerate(PHONE, 1):
        shot = Image.open(shots / f"{name}.jpg").convert("RGB")
        save(framed(shot.crop(part) if part else shot, text), out / f"phone_{i}.png")
    for i, name in enumerate(TABLET, 1):
        save(Image.open(shots / f"{name}.jpg"), out / f"tablet_{i}.png")


main()
