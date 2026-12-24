# Brings Conor's winner poses into the game (D-098): the picture the winner has on
# the results podium.
#   python3 tools/art/import_win_poses.py FOLDER      with FOLDER/<hero id>_win.png
#   python3 tools/art/import_win_poses.py --runes     only repairs Void's standing picture and portrait
# Writes assets/poses/win/<id>.webp, and the same in new colours for the recoloured
# skins. The whole canvas is kept, so no glow is ever cut; whatever runs into the
# border fades out before it. Every pose needs a row in CharacterRoster.WINNER_STANCES.
# Needs opencv for Void's runes. Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
A = os.path.join(HERE, '../../assets/')

FADE = 14  # px, towards every border
# Art that really is cut off by the border needs a longer way out: left, top, right, bottom
LONG_FADE = {'void': (14, 90, 14, 14), 'quake': (60, 14, 14, 14), 'fang': (14, 40, 14, 14), 'pharaoh': (14, 30, 14, 14)}

# Runes in Void's portal that could be mistaken for a swastika: middle and half size
# of the box each one is in. They are painted over with what is around them.
VOID_WIN_RUNES = [(737, 325, 18, 25), (758, 674, 13, 20), (314, 178, 15, 15)]
VOID_POSE_RUNES = [(666, 248, 18, 24), (687, 580, 13, 20)]
VOID_PORTRAIT_RUNES = [(296, 137, 10, 15)]


def without_runes(im, runes):
    import cv2
    a = np.array(im.convert('RGBA'))
    mask = np.zeros(a.shape[:2], np.uint8)
    for x, y, w, h in runes:
        box = (slice(y - h, y + h), slice(x - w, x + w))
        lit = a[box][..., :3].min(axis=2) > 95  # pink strokes on dark purple
        mask[box] = np.uint8(lit & (a[box][..., 3] > 40)) * 255
    mask = cv2.dilate(mask, np.ones((5, 5), np.uint8))
    rgb = cv2.inpaint(a[..., :3].copy(), mask, 5, cv2.INPAINT_TELEA)
    alpha = cv2.inpaint(a[..., 3].copy(), mask, 5, cv2.INPAINT_TELEA)
    return Image.fromarray(np.dstack([rgb, alpha]))


def faded(im, sides):
    a = np.array(im.convert('RGBA'))
    h, w = a.shape[:2]
    a[..., 3][a[..., 3] <= 3] = 0  # specks the eye can't see
    left, top, right, bottom = sides
    x, y = np.arange(w), np.arange(h)
    across = np.clip(np.minimum(x / left, (w - 1 - x) / right), 0, 1)
    down = np.clip(np.minimum(y / top, (h - 1 - y) / bottom), 0, 1)
    k = np.outer(down * down * (3 - 2 * down), across * across * (3 - 2 * across))
    a[..., 3] = np.uint8(a[..., 3] * k + 0.5)
    return Image.fromarray(a)


def main(folder):
    from recolor_skins import SKINS, recolor
    os.makedirs(A + 'poses/win', exist_ok=True)
    for name in sorted(os.listdir(folder)):
        if not name.endswith('_win.png'):
            continue
        hero = name[:-len('_win.png')]
        im = Image.open(os.path.join(folder, name))
        if hero == 'void':
            im = without_runes(im, VOID_WIN_RUNES)
        im = faded(im, LONG_FADE.get(hero, (FADE,) * 4))
        im.save(A + 'poses/win/%s.webp' % hero, quality=95, method=4)
        for skin, (of, *how) in SKINS.items():
            if of == hero:
                recolor(im, *how).save(A + 'skins/%s_win.webp' % skin, quality=95, method=4)
        print(hero, im.size)


if __name__ == '__main__':
    if sys.argv[1] == '--runes':
        for path, runes in (('poses/void.png', VOID_POSE_RUNES), ('portraits/void.png', VOID_PORTRAIT_RUNES)):
            without_runes(Image.open(A + path), runes).save(A + path)
    else:
        main(sys.argv[1])
