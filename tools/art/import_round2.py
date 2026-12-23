# One-off helper used to cut Conor's round 2 art uploads into assets/ (D-039).
# H = folder of uploads, ORDER = upload order (file names sorted by upload time).
# Not part of the game build (tools/ is excluded from export).
import os, sys
import numpy as np
from PIL import Image, ImageEnhance
H = sys.argv[1] if len(sys.argv) > 1 else '/mnt/project-files/uploads/hearth/'
ORDER = sys.argv[2] if len(sys.argv) > 2 else '/tmp/r2/order.txt'
R = os.path.join(os.path.dirname(__file__), '../../assets/')
fs = open(ORDER).read().split()
for d in ('ui/borders', 'ui/cards', 'ui/results', 'props'):
    os.makedirs(R + d, exist_ok=True)

def trim(im):
    a = np.array(im)[..., 3]
    ys, xs = np.where(a > 8)
    return im.crop((xs.min(), ys.min(), xs.max() + 1, ys.max() + 1))

def save(im, path, box):
    im = trim(im.convert('RGBA'))
    im.thumbnail(box, Image.LANCZOS)
    im.save(R + path)
    print(path, im.size)

def square(im, side):
    im = trim(im.convert('RGBA'))
    s = max(im.size)
    sq = Image.new('RGBA', (s, s))
    sq.paste(im, ((s - im.width) // 2, (s - im.height) // 2))
    return sq.resize((side, side), Image.LANCZOS)

def segs(profile):
    on = profile > 0.01; out = []; s = None
    for i, v in enumerate(on):
        if v and s is None: s = i
        if not v and s is not None:
            if i - s > 40: out.append((s, i))
            s = None
    if s is not None: out.append((s, len(on)))
    return out

borders = ['classic', 'steel', 'ice', 'lava', 'neon', 'gold', 'crimson', 'ricochet', 'last_one', 'collector', 'mastery']
for name, f in zip(borders, fs[0:11]):
    im = square(Image.open(H + f), 512)
    if name == 'mastery':
        # Lightened to near-white so the game can tint it with each fighter's colour
        rgb = ImageEnhance.Color(im.convert('RGB')).enhance(0.0)
        rgb = ImageEnhance.Brightness(rgb).enhance(1.35)
        rgb.putalpha(im.getchannel('A'))
        im = rgb
    im.save(R + 'ui/borders/border_%s.png' % name)

props = ['stone_pad', 'stone_crate', 'stone_block', 'lava_pad', 'lava_crate', 'lava_rune', 'ice_pad', 'ice_crate', 'ice_crystal',
         'sunken_pad', 'sunken_crate', 'sunken_block', 'desert_pad', 'desert_urn', 'desert_tablet', 'vine_pad', 'gear_pad', 'vortex_pad']
k = 0
for g in (11, 12):
    im = Image.open(H + fs[g]).convert('RGBA'); a = np.array(im)[..., 3] > 40
    cs = segs(a.mean(0)); rs = segs(a.mean(1))
    assert len(cs) == 3 and len(rs) == 3, (g, cs, rs)
    for r in rs:
        for c in cs:
            square(im.crop((c[0], r[0], c[1], r[1])), 256).save(R + 'props/%s.png' % props[k]); k += 1

# D-070: the frames painted as Starter, Road, Rare, Epic, Legendary now serve four
# rarities. Road's green is COMMON, Starter's steel turned blue is RARE, and the
# gold star frame (fs[15]) is spare.
def blue(im):
    im = im.convert('RGBA'); a = np.array(im); l = np.array(im.convert('RGB').convert('L'))
    for ch, tones in enumerate([(4, 38, 190), (14, 128, 235), (50, 238, 255)]):
        a[..., ch] = np.interp(l, (0, 153, 255), tones)
    return Image.fromarray(a)

for name, f in zip(['rare', 'common', 'epic', 'legendary'], [fs[13], fs[14], fs[16], fs[17]]):
    im = Image.open(H + f)
    save(blue(im) if name == 'rare' else im, 'ui/cards/card_%s.png' % name, (448, 560))
for name, f in zip(['podium_1', 'podium_2', 'podium_3', 'medal_1', 'medal_2', 'medal_3'], fs[18:24]):
    save(Image.open(H + f), 'ui/results/%s.png' % name, (512, 512) if name.startswith('podium') else (256, 256))
for name, f in zip(['banner_victory', 'banner_defeat', 'tag_mvp'], fs[24:27]):
    save(Image.open(H + f), 'ui/results/%s.png' % name, (1200, 300) if name.startswith('banner') else (320, 120))
for name, f in zip(['button_dark', 'button_green', 'badge_pill', 'window_frame', 'hud_card', 'ability_ring', 'healthbar_frame'], fs[27:34]):
    box = {'button_dark': (360, 140), 'button_green': (360, 140), 'badge_pill': (240, 80), 'window_frame': (800, 450),
           'hud_card': (360, 100), 'ability_ring': (384, 384), 'healthbar_frame': (256, 48)}[name]
    save(Image.open(H + f), 'ui/%s.png' % name, box)
