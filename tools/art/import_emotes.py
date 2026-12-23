# One-off helper that cuts Conor's emote sheets and tutorial coach into assets/,
# and builds the boot splash from the key art (D-040).
#   python3 tools/art/import_emotes.py UPLOADS_DIR ORDER_FILE
# ORDER_FILE lists the 37 upload names in the order they were sent: 36 emote
# sheets, then the coach. Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image
H, ORDER = sys.argv[1], sys.argv[2]
R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/')
fs = open(ORDER).read().split()
# Matched by eye; Conor's order differs from the roster in a few places.
ids = ('spike frost rammer dash blaze volt toxic robo gravity boom champ magnet shadow saw quake spore tide void '
       'fang steam pharaoh storm thorn disco draco jester candy alien shogun knight hive chilli wizard biker target shark').split()
assert len(set(ids)) == 36 and len(fs) == 37
CELL = 256  # each sheet becomes 3x2 cells: laugh, angry, cry / shock, thumbs up, salute
os.makedirs(R + 'emotes', exist_ok=True)

def cut_row(profile, n):
    """n-1 cut positions at the emptiest line near each even split."""
    size = len(profile); cuts = [0]
    for i in range(1, n):
        mid = size * i // n; w = size // (n * 6)
        win = profile[mid - w:mid + w]
        best = np.flatnonzero(win == win.min())
        cuts.append(mid - w + int(best[np.argmin(abs(best - w))]))
    return cuts + [size]

def trim(im):
    a = np.array(im)[..., 3] > 12
    ys, xs = np.where(a)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

for cid, f in zip(ids, fs):
    im = Image.open(os.path.join(H, f)).convert('RGBA')
    a = np.array(im)[..., 3] > 40
    out = Image.new('RGBA', (CELL * 3, CELL * 2))
    rows = cut_row(a.sum(1), 2); worst = a.sum(1)[rows[1]]
    for r in range(2):
        band = a[rows[r]:rows[r + 1]]
        cols = cut_row(band.sum(0), 3)
        worst = max(worst, band.sum(0)[cols[1]], band.sum(0)[cols[2]])
        for c in range(3):
            face = trim(im.crop((cols[c], rows[r], cols[c + 1], rows[r + 1])))
            k = (CELL - 10) / max(face.size)
            face = face.resize((round(face.width * k), round(face.height * k)), Image.LANCZOS)
            out.paste(face, (c * CELL + (CELL - face.width) // 2, r * CELL + (CELL - face.height) // 2))
    out.save(R + 'emotes/%s.webp' % cid, quality=92, method=4)
    if worst > 0: print('check', cid, 'cut crosses', worst, 'px')

coach = trim(Image.open(os.path.join(H, fs[36])).convert('RGBA'))
coach.thumbnail((640, 640), Image.LANCZOS)
coach.save(R + 'ui/coach.png'); print('coach', coach.size)

# Boot splash: the key art at full brightness with the logo in its dark corner.
# LoadingScreen draws the same picture (same LOGO rect), so there is no jump.
key = Image.open(R + 'ui/key_art.jpg').convert('RGB').resize((1600, 900), Image.LANCZOS)
logo = Image.open(R + 'ui/logo.png').convert('RGBA')
w = round(1600 * 0.29); logo = logo.resize((w, round(w * logo.height / logo.width)), Image.LANCZOS)
key.paste(logo, (round(1600 * 0.045), round(900 * 0.15)), logo)
key.save(R + 'ui/splash.png')
