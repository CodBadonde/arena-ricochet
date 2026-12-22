# Cuts Conor's Token Tumble art (D-067) into the game:
#   python3 tools/art/import_tumble.py scene.jpg circle.jpg wall.jpg
# scene  -> assets/tumble/hall.jpg   (TumbleField knows where its floor, torches and furnace are)
# circle -> assets/tumble/pad.png    (launch circle, on green, exactly centred)
# wall   -> assets/tumble/press.jpg  (only the iron face: the scene already has the machine behind it)
# Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from import_lobby import shrink
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/tumble/')
FACE = (1014, 1526)  # left and right edge of the iron face in the 3024 wide picture


def off_green(img):
    a = np.asarray(img).astype(np.int16)
    most = np.maximum(a[..., 0], a[..., 2])
    alpha = np.clip(255 - (a[..., 1] - most - 12) * 1.6, 0, 255)
    rgb = np.stack([a[..., 0], np.minimum(a[..., 1], most), a[..., 2]], -1)
    return Image.fromarray(np.concatenate([rgb, alpha[..., None]], -1).astype(np.uint8), 'RGBA')


def main():
    scene, circle, wall = (Image.open(p).convert('RGB') for p in sys.argv[1:4])
    os.makedirs(OUT, exist_ok=True)
    scene.resize((3072, round(3072 * scene.height / scene.width)), Image.LANCZOS).save(OUT + 'hall.jpg', quality=88)
    pad = off_green(circle)
    x0, y0, x1, y1 = pad.getchannel('A').point(lambda v: 255 if v > 100 else 0).getbbox()
    half = max(x1 - x0, y1 - y0) // 2 + 3
    cx, cy = (x0 + x1) // 2, (y0 + y1) // 2
    shrink(pad.crop((cx - half, cy - half, cx + half, cy + half)), (384, 384)).save(OUT + 'pad.png')
    wall.crop((FACE[0], 0, FACE[1], wall.height)).resize((160, round(160 * wall.height / (FACE[1] - FACE[0]))), Image.LANCZOS).save(OUT + 'press.jpg', quality=90)


if __name__ == '__main__':
    main()
