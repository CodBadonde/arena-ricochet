# Cuts the round expression faces that arena tokens show (D-041) out of Conor's
# emote sheets: assets/emotes/<id>.webp -> assets/token_faces/<id>.webp.
#   python3 tools/art/make_token_faces.py
# Each strip has 4 discs in TokenFaces order: laugh, angry, cry, shock.
# Not used right now: Conor is making new token art. Running this turns the
# expressions back on with faces cut from the emotes.
# Not part of the game build (tools/ is not exported).
import os, re
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../')
CELL = 176
SS = 3              # supersampling for clean disc edges
EROSION = 11        # removes the white sticker outline (px in a 256 px cell)
# Head centre and half-width of the crop, as fractions of the emote cell.
CROP = (0.5, 0.42, 0.40)
CROPS = {'spore': (0.5, 0.56, 0.43), 'wizard': (0.5, 0.52, 0.42), 'knight': (0.5, 0.46, 0.42)}

roster = open(R + 'scripts/data/character_roster.gd').read()
accents = dict(re.findall(r'"id": "(\w+)".*?"color": Color\("#?(\w{6})', roster))
os.makedirs(R + 'assets/token_faces', exist_ok=True)

def disc(sheet, index, cid):
    w, h = sheet.width // 3, sheet.height // 2
    x, y = index % 3 * w, index // 3 * h
    face = sheet.crop((x, y, x + w, y + h))
    # Pad first, so erosion also works at the cell border
    pad = Image.new('RGBA', (w * 2, h * 2)); pad.paste(face, (w // 2, h // 2))
    alpha = pad.getchannel('A').filter(ImageFilter.MinFilter(EROSION)).filter(ImageFilter.GaussianBlur(0.8))
    pad.putalpha(alpha)
    cx, cy, r = CROPS.get(cid, CROP)
    cx, cy, r = w / 2 + cx * w, h / 2 + cy * h, r * w
    n = CELL * SS
    pad = pad.resize((n, n), Image.LANCZOS, box=(cx - r, cy - r, cx + r, cy + r))
    accent = np.array([int(accents[cid][i:i + 2], 16) for i in (0, 2, 4)], float)
    yy, xx = np.mgrid[0:n, 0:n]
    d = np.hypot(xx - n / 2, yy - n / 2) / (n / 2)
    k = np.clip(1.0 - d, 0, 1)[..., None]
    base = np.uint8(np.clip(accent * (0.16 + 0.5 * k), 0, 255))
    out = Image.fromarray(base).convert('RGBA')
    out.alpha_composite(pad)
    # Metal-like rim in the fighter's colour, dark on both sides
    ring = ImageDraw.Draw(out)
    lite = tuple(int(v) for v in accent * 0.6 + 255 * 0.4)
    ring.ellipse((0, 0, n - 1, n - 1), outline=(14, 16, 24, 255), width=round(n * 0.055))
    ring.ellipse((n * .018,) * 2 + (n * .982,) * 2, outline=lite + (255,), width=round(n * 0.028))
    mask = Image.new('L', (n, n)); ImageDraw.Draw(mask).ellipse((1, 1, n - 2, n - 2), fill=255)
    out.putalpha(mask)
    return out.resize((CELL, CELL), Image.LANCZOS)

if __name__ == '__main__':
    for f in sorted(os.listdir(R + 'assets/emotes')):
        if not f.endswith('.webp'):
            continue
        cid = f[:-5]
        sheet = Image.open(R + 'assets/emotes/' + f).convert('RGBA')
        strip = Image.new('RGBA', (CELL * 4, CELL))
        for i in range(4):
            strip.paste(disc(sheet, i, cid), (i * CELL, 0))
        strip.save(R + 'assets/token_faces/' + f, quality=90, method=4)
