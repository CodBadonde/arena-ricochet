"""Cuts Conor's round 3 art (D-049) into assets/: the Brassworks and Twin Shrines
arenas, six rank badges, fourteen achievement badges, the Season 1 border, the
matchmaking background and the Android icon layers.
Needs Pillow, numpy and scipy. Run from the repo root:
    python3 tools/art/import_round3.py FOLDER_OF_UPLOADS
Not part of the game build (tools/ is excluded from export).
"""
import glob
import os
import sys

import numpy as np
from PIL import Image, ImageDraw
from scipy import ndimage

SRC = sys.argv[1]


def find(number):
    """Uploads are named <something>-1000134<number>.<ext>."""
    return Image.open(glob.glob(os.path.join(SRC, '*1000134%d.*' % number))[0])


def trim(im, floor=8):
    ys, xs = np.where(np.asarray(im)[..., 3] > floor)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))


def square(im, side, fill=1.0):
    """Centres `im` on a transparent square; `fill` is how much of it is used."""
    s = round(max(im.size) / fill)
    out = Image.new('RGBA', (s, s))
    out.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
    return out.resize((side, side), Image.LANCZOS)


# --- Arenas and the matchmaking background ----------------------------------------
find(701).convert('RGB').resize((2560, 1440), Image.LANCZOS).save('assets/arenas/arena_08.jpg', quality=90)
find(711).convert('RGB').resize((2560, 1440), Image.LANCZOS).save('assets/arenas/arena_07.jpg', quality=90)
find(531).convert('RGB').resize((1920, 1080), Image.LANCZOS).save('assets/ui/matchmaking.jpg', quality=90)

# --- Rank badges (already transparent) --------------------------------------------
for name, number in {'champion': 687, 'diamond': 686, 'platinum': 685, 'gold': 684, 'silver': 683, 'bronze': 682}.items():
    im = find(number).convert('RGBA')
    if name == 'platinum':
        # Platinum and Silver look alike when small: tint the grey metal teal, the
        # colour the game uses for Platinum. The gem keeps its own colour.
        a = np.asarray(im).astype(np.float32)
        rgb = a[..., :3]
        grey = 1.0 - np.clip((rgb.max(-1) - rgb.min(-1)) / 90.0, 0, 1)
        k = (grey * 0.75)[..., None]
        rgb = rgb * (1 - k) + np.clip(rgb * np.array([0.62, 1.12, 1.06]), 0, 255) * k
        im = Image.fromarray(np.dstack([rgb, a[..., 3]]).astype('uint8'), 'RGBA')
    square(trim(im), 384).save('assets/ui/ranks/rank_%s.png' % name)

# --- Achievement badges: round, on white. Cut each along its own gold rim ----------
SHEETS = [
    (716, ['a_kos', 'a_dmg', 'a_best', 'a_bank', 'a_bankhit', 'a_double', 'a_wins', 'a_flawless', 'a_eight']),
    (717, ['a_streak', 'a_paint', 'a_capture', 'a_owned', 'a_mastery']),
]
for number, ids in SHEETS:
    im = find(number).convert('RGB')
    solid = ndimage.binary_fill_holes(np.asarray(im).min(-1) < 200)
    solid = ndimage.binary_opening(solid, iterations=3)
    labels, _ = ndimage.label(solid)
    boxes = [s for s in ndimage.find_objects(labels) if s[0].stop - s[0].start > 100]
    assert len(boxes) == len(ids), (number, len(boxes))
    boxes.sort(key=lambda s: (round(s[0].start / 150), s[1].start))
    for id_, (ys, xs) in zip(ids, boxes):
        cx, cy = (xs.start + xs.stop) / 2, (ys.start + ys.stop) / 2
        r = (xs.stop - xs.start + ys.stop - ys.start) / 4 - 1.5  # inside the white fringe
        side = 256
        badge = im.resize((side, side), Image.LANCZOS, box=(cx - r, cy - r, cx + r, cy + r)).convert('RGBA')
        yy, xx = np.mgrid[0:side, 0:side] + 0.5
        d = np.hypot(xx - side / 2, yy - side / 2)
        badge.putalpha(Image.fromarray((np.clip(side / 2 - d, 0, 1) * 255).astype('uint8')))
        badge.save('assets/ui/achievements/%s.png' % id_)

# --- Season 1 border: white outside and in the middle, lightning over the white ----
im = find(720).convert('RGB')
a = np.asarray(im).astype(np.float32)
h, w = a.shape[:2]
# Everything outside the metal frame, and the opening in the middle, is air. The
# frame is a rectangle with a bigger plate on each corner, plus the trophy on top
shape = Image.new('L', (w, h))
draw = ImageDraw.Draw(shape)
draw.rectangle((134, 144, 890, 888), fill=255)
for flip_x in (False, True):
    for flip_y in (False, True):
        plate = [(151, 127), (280, 127), (280, 290), (117, 290), (117, 160)]
        draw.polygon([(1024 - x if flip_x else x, 1033 - y if flip_y else y) for x, y in plate], fill=255)
dark = a.min(-1) < 90
dark = ndimage.binary_opening(ndimage.binary_closing(dark, iterations=3), iterations=7)
metal = dark | (np.asarray(shape) > 0)
white, _ = ndimage.label(a.min(-1) > 225)
hole = ndimage.binary_dilation(white == white[h // 2, w // 2], iterations=2)
metal = ndimage.binary_fill_holes(metal | hole)
# In the air, turn "how far from white" into opacity, so glows stay glows. The
# white core of a bolt would vanish with that, so close it up again
alpha = 1.0 - a.min(-1) / 255.0
alpha[alpha < 0.04] = 0
closed = ndimage.grey_closing(alpha, size=(9, 9))
safe = np.maximum(alpha, 1e-3)[..., None]
rgb = np.clip((a - 255.0 * (1 - safe)) / safe, 0, 255)
peak = rgb.max(-1)
rgb = rgb * np.where(peak > 130, 255.0 / np.maximum(peak, 1.0), 1.0)[..., None]  # light, not paint (the dark outline stays dark)
core = np.clip((closed - alpha) / np.maximum(closed, 1e-3), 0, 1)[..., None]
rgb = rgb * (1 - core) + np.array([225.0, 250.0, 255.0]) * core
alpha = np.where(metal, 1.0, np.clip(closed * 1.25, 0, 1))
rgb = np.where(metal[..., None], a, rgb)
alpha[hole] = 0
out = Image.fromarray(np.dstack([rgb, alpha * 255]).astype('uint8'), 'RGBA')
square(trim(out, 40), 512).save('assets/ui/borders/border_season_1.png')

# --- Android icon layers (432 px, the launcher shows the middle 288) ---------------
find(689).convert('RGB').save('assets/icon/icon_background.png')
fg = trim(find(688).convert('RGBA'))  # already fills the part a launcher shows
layer = Image.new('RGBA', (432, 432))
layer.paste(fg, ((432 - fg.width) // 2, (432 - fg.height) // 2))
layer.save('assets/icon/icon_foreground.png')
# One-colour version for phones that tint icons to match the wallpaper
g = np.asarray(layer).astype(np.float32)
lum = g[..., :3].mean(-1) / 255.0
mono = np.zeros_like(g)
mono[..., :3] = 255
mono[..., 3] = g[..., 3] * np.clip(0.25 + lum * 1.3, 0, 1)
Image.fromarray(mono.astype('uint8'), 'RGBA').save('assets/icon/icon_monochrome.png')
