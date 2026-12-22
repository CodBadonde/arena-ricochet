# Cuts Conor's token sheets (3x2, six whole tokens on white) into
# assets/token_faces/<id>.webp, a strip in TokenFace order: normal, launching,
# landing a hit, getting hit, low health, knocked out (D-041).
#   python3 tools/art/import_token_sheets.py rammer=sheet1.jpg dash=sheet2.jpg
# The round body is found by a circle fit, averaged over the six cells, and every
# fighter is scaled to the same body size with one shared box per sheet, so tokens
# match their hit circle and the faces cannot jump when swapped.
# Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/token_faces/')
CELL = 256
BODY_FILL = 0.84  # same as TokenFace.BODY_FILL
# Small white gaps closed off by the art, outside the body, that must be see-through
OPEN_LOOPS = ('magnet', 'steam', 'volt')

def cutout(cell):
    """White that touches the border becomes transparent, with a soft edge."""
    rgb = cell.convert('RGB')
    w, h = rgb.size
    # A white frame joins all the background, and hides grid lines at the border
    pad = Image.new('RGB', (w + 8, h + 8), 'white')
    pad.paste(rgb.crop((4, 4, w - 4, h - 4)), (8, 8))
    flat = pad.copy()
    ImageDraw.floodfill(flat, (0, 0), (255, 0, 255), thresh=70)
    a = np.array(flat)
    bg = (a[..., 0] == 255) & (a[..., 1] == 0) & (a[..., 2] == 255)
    alpha = Image.fromarray(np.uint8(~bg) * 255).filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(0.8))
    out = pad.convert('RGBA'); out.putalpha(alpha)
    return out.crop((4, 4, w + 4, h + 4))

def body_circle(tok):
    """Centre and radius of the round body, ignoring horns, spikes and fuses."""
    a = np.array(tok.getchannel('A')) > 128
    ys, xs = np.nonzero(a)
    cx, cy = a.shape[1] / 2, a.shape[0] / 2
    mid = (np.arange(180) + 0.5) / 90 * np.pi - np.pi
    for _ in range(12):
        slot = ((np.arctan2(ys - cy, xs - cx) + np.pi) / (2 * np.pi) * 180).astype(int) % 180
        reach = np.zeros(180)
        np.maximum.at(reach, slot, np.hypot(ys - cy, xs - cx))
        k = reach <= np.percentile(reach, 55)
        px, py = cx + reach[k] * np.cos(mid[k]), cy + reach[k] * np.sin(mid[k])
        fit = np.linalg.lstsq(np.c_[2 * px, 2 * py, np.ones(k.sum())], px ** 2 + py ** 2, rcond=None)[0]
        cx, cy = (cx + fit[0]) / 2, (cy + fit[1]) / 2
    return cx, cy, float(np.median(reach[k]))

def open_loops(tok, circle):
    """Clears pure white patches outside the body (wire loops, pipe handles, sparks)."""
    a = np.array(tok)
    yy, xx = np.mgrid[:a.shape[0], :a.shape[1]]
    out = np.hypot(xx - circle[0], yy - circle[1]) > circle[2] * 0.97
    white = Image.fromarray(np.uint8(out & (a[..., :3].min(axis=2) > 243)) * 255)
    grown = np.array(white.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.MaxFilter(5)).filter(ImageFilter.GaussianBlur(0.8)))
    a[..., 3] = np.minimum(a[..., 3], 255 - grown)
    return Image.fromarray(a)

os.makedirs(OUT, exist_ok=True)
for arg in sys.argv[1:] if __name__ == '__main__' else []:
    cid, path = arg.split('=', 1)
    sheet = Image.open(path)
    w, h = sheet.width / 3, sheet.height / 2
    toks = []
    for i in range(6):
        x, y = round(i % 3 * w), round(i // 3 * h)
        toks.append(cutout(sheet.crop((x, y, x + round(w), y + round(h)))))
    circles = np.array([body_circle(t) for t in toks])
    cx, cy, r = circles.mean(axis=0)
    half = r / BODY_FILL
    strip = Image.new('RGBA', (CELL * 6, CELL))
    for i, tok in enumerate(toks):
        if cid in OPEN_LOOPS:
            tok = open_loops(tok, (cx, cy, r))
        # Twice the size first, then down, so the edges stay smooth
        big = tok.transform((CELL * 2, CELL * 2), Image.AFFINE, (half / CELL, 0, cx - half, 0, half / CELL, cy - half), Image.BICUBIC)
        strip.paste(big.resize((CELL, CELL), Image.LANCZOS), (i * CELL, 0))
    strip.save(OUT + cid + '.webp', quality=92, method=4)
    left, top, right, bottom = strip.crop((0, 0, CELL, CELL)).getchannel('A').point(lambda v: 255 if v > 128 else 0).getbbox()
    print('%-8s body r=%.0f, cells differ by %.1f px, margin %d px' % (cid, r, np.ptp(circles, axis=0).max(), min(left, top, CELL - right, CELL - bottom)))
