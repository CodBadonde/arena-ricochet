"""Cuts the crown for Crown Rush (D-097) out of Conor's painted Champion badge.

Run from the repo root: python3 tools/art/import_crown.py
"""
from PIL import Image, ImageDraw, ImageFilter

SOURCE = 'assets/ui/ranks/rank_champion.png'
OUT = 'assets/ui/crown.png'
BOX = (112, 24, 272, 140)  # the crown in the 384 px badge
SCALE = 4  # draw it larger than it was painted, with smooth edges
# The lower edge, left to right, in badge pixels: under it are the shield and the fire.
RIM = [(112, 96), (139, 112), (142.4, 130.4), (146, 131.2), (155, 128.2), (166, 126), (178, 124.8), (192, 124.4),
       (206, 124.8), (218, 126), (229, 128.2), (238, 131.2), (241.6, 130.4), (245, 112), (272, 96)]

art = Image.open(SOURCE).convert('RGBA').crop(BOX)
big = art.resize((art.width * SCALE, art.height * SCALE), Image.LANCZOS)
mask = Image.new('L', big.size, 0)
rim = [((x - BOX[0]) * SCALE, (y - BOX[1]) * SCALE) for x, y in RIM]
ImageDraw.Draw(mask).polygon([(0, 0)] + rim + [(big.width, 0)], fill=255)
mask = mask.filter(ImageFilter.GaussianBlur(1.2))
# The badge's soft yellow glow goes; the painted outline stays
alpha = big.getchannel('A').point(lambda a: max(0, min(255, int((a - 170) * 255 / 70))))
big.putalpha(Image.composite(alpha, Image.new('L', big.size, 0), mask))
big = big.crop(big.getbbox()).resize((384, round(384 * (big.getbbox()[3] - big.getbbox()[1]) / (big.getbbox()[2] - big.getbbox()[0]))), Image.LANCZOS)
big = big.filter(ImageFilter.UnsharpMask(2, 60, 2))
out = Image.new('RGBA', (400, big.height + 16))
out.alpha_composite(big, (8, 8))
out.save(OUT)
print(out.size)
