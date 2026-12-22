"""Builds the title screen's room (D-052) from Conor's Twin Shrines arena:
its stone becomes the wall and, seen in perspective, the floor.

    python3 tools/art/make_lobby.py      (needs Pillow and numpy)

Writes assets/ui/lobby.jpg (2400x1080) and assets/ui/lobby_dais.png, the round
stone the fighter stands on. A painted room can simply replace lobby.jpg: keep
the size, the floor line at 57% and the torches where LobbyScene.TORCHES says.
"""
from pathlib import Path

import numpy as np
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter, ImageOps

ROOT = Path(__file__).resolve().parents[2]
W, H = 2400, 1080
HORIZON = 616
TORCHES = [(150, 300), (862, 300), (1724, 300), (2250, 300)]
BANNERS = [(920, 60), (1510, 60)]


def stone() -> Image.Image:
    """The arena's floor without its shrines: the clean strips above and below."""
    a = Image.open(ROOT / "assets/arenas/arena_07.jpg").convert("RGB")
    top = a.crop((200, 175, 2360, 495))
    low = a.crop((200, 960, 2360, 1290))
    out = Image.new("RGB", (2160, 610))
    out.paste(top, (0, 0))
    fade = gradient((2160, 330), [(0, 0), (40, 255), (330, 255)])
    out.paste(low, (0, 280), fade)
    return flatten(out)


def flatten(img: Image.Image) -> Image.Image:
    """Evens out big light and dark patches, so repeats don't show."""
    small = img.resize((img.width // 10, img.height // 10)).filter(ImageFilter.GaussianBlur(9)).resize(img.size, Image.BICUBIC)
    a = np.asarray(img, np.float32) * (np.array([74.0, 76.0, 128.0], np.float32) / np.maximum(np.asarray(small, np.float32), 8.0))
    return Image.fromarray(np.clip(a, 0, 255).astype(np.uint8))


def tile(src: Image.Image, w: int, h: int) -> Image.Image:
    """Repeats src, mirrored every other time so the joins line up."""
    out = Image.new("RGB", (w, h))
    for j in range(h // src.height + 1):
        for i in range(w // src.width + 1):
            t = src
            if i % 2:
                t = ImageOps.mirror(t)
            if j % 2:
                t = ImageOps.flip(t)
            out.paste(t, (i * src.width, j * src.height))
    return out


def coeffs(dst, src):
    """Perspective coefficients that map output points dst to source points src."""
    rows = []
    for (x, y), (u, v) in zip(dst, src):
        rows.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u])
        rows.append([0, 0, 0, x, y, 1, -v * x, -v * y, v])
    n = 8
    for i in range(n):
        p = max(range(i, n), key=lambda r: abs(rows[r][i]))
        rows[i], rows[p] = rows[p], rows[i]
        rows[i] = [c / rows[i][i] for c in rows[i]]
        for r in range(n):
            if r != i:
                f = rows[r][i]
                rows[r] = [c - f * d for c, d in zip(rows[r], rows[i])]
    return [r[8] for r in rows]


def glow(size, at, radius, color, strength=1.0):
    """A soft round light on black, drawn small and scaled up."""
    s = 8
    g = Image.new("L", (size[0] // s, size[1] // s))
    ImageDraw.Draw(g).ellipse([(at[0] - radius[0]) / s, (at[1] - radius[1]) / s, (at[0] + radius[0]) / s, (at[1] + radius[1]) / s], fill=int(255 * strength))
    g = g.filter(ImageFilter.GaussianBlur(min(radius) / s * 0.55)).resize(size, Image.BICUBIC)
    return Image.merge("RGB", [g.point(lambda v, c=c: v * c // 255) for c in color])


def gradient(size, stops):
    """Vertical grey gradient from [(y, value)]."""
    g = Image.new("L", (1, size[1]))
    for y in range(size[1]):
        for (y0, v0), (y1, v1) in zip(stops, stops[1:]):
            if y0 <= y <= y1:
                g.putpixel((0, y), int(v0 + (v1 - v0) * (y - y0) / max(1, y1 - y0)))
                break
    return g.resize(size)


def banner() -> Image.Image:
    s = 2
    b = Image.new("RGBA", (150 * s, 330 * s))
    d = ImageDraw.Draw(b)
    shape = [(8, 14), (142, 14), (142, 250), (75, 322), (8, 250)]
    d.polygon([(x * s, y * s) for x, y in shape], fill=(74, 40, 118, 255))
    for i in range(3):
        d.polygon([((22 + i * 44) * s, 14 * s), ((36 + i * 44) * s, 14 * s), ((36 + i * 44) * s, 290 * s), ((22 + i * 44) * s, 290 * s)], fill=(60, 31, 99, 255))
    cut = Image.new("L", b.size)
    ImageDraw.Draw(cut).polygon([(x * s, y * s) for x, y in shape], fill=255)
    b.putalpha(cut)
    d = ImageDraw.Draw(b)
    d.line([(x * s, y * s) for x, y in shape[1:] + shape[:1]], fill=(188, 138, 66, 255), width=6 * s, joint="curve")
    bull = Image.open(ROOT / "assets/icon/icon_monochrome.png").convert("RGBA").getchannel("A").resize((150 * s, 150 * s))
    b.paste((150, 100, 200, 255), (0, 62 * s), bull)
    d.rounded_rectangle([0, 4 * s, 150 * s - 1, 20 * s], 6 * s, fill=(110, 78, 52, 255), outline=(40, 26, 20, 255), width=2 * s)
    return b.resize((150, 330), Image.LANCZOS)


def room() -> Image.Image:
    st = stone()
    img = Image.new("RGB", (W, H))
    # Wall, with the arena's rim as a ledge along its foot
    wall = tile(st.resize((1620, 488), Image.LANCZOS), W, HORIZON)
    img.paste(wall, (0, 0))
    arena = Image.open(ROOT / "assets/arenas/arena_07.jpg").convert("RGB")
    ledge = arena.crop((330, 0, 2230, 128)).resize((W, 118), Image.LANCZOS)
    img.paste(ledge, (0, HORIZON - 112))
    img = ImageChops.multiply(img, Image.merge("RGB", [gradient((W, H), [(0, 60), (330, 165), (HORIZON - 114, 120), (HORIZON - 112, 190), (H, 255)])] * 3))
    d = ImageDraw.Draw(img)
    shadow = Image.new("L", (W, H))
    ImageDraw.Draw(shadow).rectangle([0, HORIZON - 150, W, HORIZON - 113], fill=170)
    img.paste((10, 8, 22), (0, 0), ImageChops.multiply(shadow.filter(ImageFilter.GaussianBlur(14)), gradient((W, H), [(0, 255), (HORIZON - 113, 255), (HORIZON - 112, 0), (H, 0)])))
    d.rectangle([0, HORIZON - 118, W, HORIZON - 108], fill=(74, 74, 116))
    d.line([0, HORIZON - 119, W, HORIZON - 119], fill=(14, 12, 28), width=4)
    d.line([0, HORIZON - 107, W, HORIZON - 107], fill=(40, 38, 72), width=3)
    # Floor in perspective: narrow far away, wide close up
    floor = tile(st, 4320, 1300)
    k = coeffs([(0, HORIZON), (W, HORIZON), (W, H), (0, H)], [(0, 0), (4320, 0), (2960, 1300), (1360, 1300)])
    far = floor.transform((W, H), Image.PERSPECTIVE, k, Image.BICUBIC)
    far = ImageChops.multiply(far, Image.merge("RGB", [gradient((W, H), [(0, 0), (HORIZON, 90), (HORIZON + 60, 165), (900, 185), (H, 120)])] * 3))
    img.paste(far.crop((0, HORIZON, W, H)), (0, HORIZON))
    # Banners with a soft shadow
    b = banner()
    for x, y in BANNERS:
        sh = Image.new("L", (W, H))
        sh.paste(b.getchannel("A").point(lambda v: v * 150 // 255), (x + 12, y + 16))
        img.paste((8, 6, 20), (0, 0), sh.filter(ImageFilter.GaussianBlur(10)))
        dark = Image.merge("RGBA", [*ImageEnhance.Brightness(b.convert("RGB")).enhance(0.66).split(), b.getchannel("A")])
        img.paste(dark, (x, y), dark)
    # Night colours, then warm light where the torches hang
    img = ImageEnhance.Color(img).enhance(0.85)
    img = ImageEnhance.Brightness(img).enhance(1.1)
    light = Image.new("RGB", (W, H))
    for x, y in TORCHES:
        light = ImageChops.add(light, glow((W, H), (x, y - 20), (190, 210), (255, 140, 50), 0.6))
        light = ImageChops.add(light, glow((W, H), (x, HORIZON + 40), (240, 60), (255, 130, 50), 0.22))
    lit = ImageChops.multiply(ImageEnhance.Brightness(img).enhance(2.2), light)
    img = ImageChops.add(img, lit)
    # Mist where the floor meets the wall
    img = ImageChops.screen(img, glow((W, H), (W // 2, HORIZON + 10), (1500, 60), (70, 70, 130), 0.45))
    d = ImageDraw.Draw(img)
    for x, y in TORCHES:
        d.polygon([(x - 30, y), (x + 30, y), (x + 15, y + 34), (x - 15, y + 34)], fill=(66, 58, 70), outline=(20, 16, 26))
        d.rectangle([x - 36, y - 8, x + 36, y + 4], fill=(104, 90, 92), outline=(20, 16, 26), width=2)
        d.rectangle([x - 7, y + 34, x + 7, y + 92], fill=(54, 46, 56), outline=(20, 16, 26), width=2)
    return img


def dais() -> Image.Image:
    """A low round stone: Stone Ruins' carved rings, tinted, on a thick edge."""
    a = Image.open(ROOT / "assets/arenas/arena_02.jpg").convert("RGB")
    c, r = (1280, 704), 636
    top = a.crop((c[0] - r, c[1] - r, c[0] + r, c[1] + r)).resize((1000, 1000), Image.LANCZOS)
    inner = tile(stone(), 700, 700).resize((560, 560))
    hole = Image.new("L", (1000, 1000))
    ImageDraw.Draw(hole).ellipse([225, 225, 775, 775], fill=255)
    grey = ImageOps.colorize(ImageOps.grayscale(top), (14, 12, 30), (150, 146, 200), (76, 72, 124))
    layer = Image.new("RGB", (1000, 1000))
    layer.paste(ImageOps.colorize(ImageOps.grayscale(inner), (14, 12, 30), (150, 146, 200), (76, 72, 124)), (220, 220))
    grey.paste(layer, (0, 0), hole.filter(ImageFilter.GaussianBlur(3)))
    top = grey.resize((1000, 280), Image.LANCZOS)
    ell = Image.new("L", (2000, 560))
    ImageDraw.Draw(ell).ellipse([4, 4, 1995, 555], fill=255)
    ell = ell.resize((1000, 280), Image.LANCZOS)
    out = Image.new("RGBA", (1000, 340))
    side = ImageEnhance.Brightness(top).enhance(0.38)
    for y in range(44, 0, -1):
        out.paste(side, (0, y), ell)
    out.paste(ImageEnhance.Brightness(top).enhance(0.92), (0, 0), ell)
    ImageDraw.Draw(out).arc([3, 2, 996, 277], 0, 180, fill=(168, 164, 214, 255), width=3)
    return out


if __name__ == "__main__":
    room().save(ROOT / "assets/ui/lobby.jpg", quality=90)
    dais().save(ROOT / "assets/ui/lobby_dais.png")
