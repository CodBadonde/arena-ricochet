# Cuts Conor's title screen art (D-052, D-053) into the game:
#   python3 tools/art/import_lobby.py room.jpg button.jpg icons.jpg
# room   -> assets/ui/lobby.jpg          (LobbyScene knows where its circle and torches are)
# button -> assets/ui/button_battle.png  (blank gold plate, on magenta)
# icons  -> assets/ui/icons/<name>.png   (3x2 sheet, on magenta)
# His stone platform is not used: the fighter stands on the circle painted in the room.
# Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image, ImageFilter
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_trap_sheets import key
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/ui/')
ICONS = ['home', 'heroes', 'missions', 'shop', 'progress', 'flag']


def cut(img):
    """Background out, the outermost pixel (where JPEG smears the pink) too, then trimmed."""
    out = key(img)
    out.putalpha(out.getchannel('A').filter(ImageFilter.MinFilter(3)))
    solid = out.getchannel('A').point(lambda v: 255 if v > 100 else 0)
    return out.crop(solid.getbbox())


def shrink(img, size):
    """Resizes with the colour weighted by alpha, so no pink creeps in at the edges."""
    a = np.asarray(img).astype(np.float32)
    k = a[..., 3:] / 255.0
    pre = [Image.fromarray(c).resize(size, Image.LANCZOS) for c in np.moveaxis(np.concatenate([a[..., :3] * k, a[..., 3:]], -1), -1, 0)]
    b = np.stack([np.asarray(c) for c in pre], -1)
    b[..., :3] /= np.maximum(b[..., 3:] / 255.0, 0.01)
    return Image.fromarray(np.clip(b, 0, 255).astype(np.uint8), 'RGBA')


def main():
    room, button, icons = (Image.open(p).convert('RGB') for p in sys.argv[1:4])
    room.resize((2880, 1620), Image.LANCZOS).save(OUT + 'lobby.jpg', quality=90)
    plate = cut(button)
    shrink(plate, (960, round(960 * plate.height / plate.width))).save(OUT + 'button_battle.png')
    w, h = icons.width // 3, icons.height // 2
    for i, name in enumerate(ICONS):
        x, y = i % 3 * w, i // 3 * h
        art = cut(icons.crop((x, y, x + w, y + h)))
        s = 156 / max(art.size)
        art = shrink(art, (round(art.width * s), round(art.height * s)))
        tile = Image.new('RGBA', (160, 160))
        tile.paste(art, ((160 - art.width) // 2, (160 - art.height) // 2))
        tile.save(OUT + 'icons/%s.png' % name)


if __name__ == '__main__':
    main()
