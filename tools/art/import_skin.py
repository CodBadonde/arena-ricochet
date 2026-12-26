# Brings a skin with its own drawings into the game (D-071). Pictures on
# white or see-through: the token sheet (3x2, six expressions), the hero picture and,
# if there is one, the winner pose.
#   python3 tools/art/import_skin.py skin_rammer_iron_bull tokens.jpg hero.png winner.png
# Writes assets/skins/<id>_tokens.webp, _pose.png, _portrait.png and _win.webp. The skin must be
# listed in SkinCatalog, and appears in the game once these files are imported.
# The hero should stand like in the original picture, as it shares its POSE_ANCHORS.
# Not part of the game build (tools/ is not exported).
import os, shutil, subprocess, sys, tempfile
import numpy as np
from PIL import Image
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
OUT = os.path.join(HERE, '../../assets/skins/')
TALLEST = 1100  # like assets/poses


def cut_out(path):
    """The picture cut out, without the faint specks some tools leave around it."""
    from import_token_sheets import cutout
    im = Image.open(path)
    if im.mode != 'RGBA' or im.getchannel('A').getextrema()[0] > 0:
        im = cutout(im)
    im.putalpha(im.getchannel('A').point(lambda v: v if v > 12 else 0))
    return im


def main(skin, sheet, hero, winner=''):
    from import_token_sheets import OUT as STRIPS
    subprocess.run([sys.executable, os.path.join(HERE, 'import_token_sheets.py'), '%s=%s' % (skin, sheet)], check=True)
    shutil.move(STRIPS + skin + '.webp', OUT + skin + '_tokens.webp')
    im = cut_out(hero)
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 40 else 0).getbbox())
    im.thumbnail((TALLEST, TALLEST), Image.LANCZOS)
    im.save(OUT + skin + '_pose.png')
    # Head and shoulders, like portraits.py
    a = np.asarray(im.getchannel('A')) > 60
    h, w = a.shape
    side = int(min(w, h * 0.5))
    xs = np.nonzero(a[:int(h * 0.35)])[1]
    x = min(max(0, int(np.median(xs)) - side // 2), w - side)
    im.crop((x, 0, x + side, side)).resize((320, 320), Image.LANCZOS).save(OUT + skin + '_portrait.png')
    print(skin, 'pose', im.size)
    if winner:  # keeps its whole canvas, so no glow is cut; see CharacterRoster.WINNER_STANCES
        win = cut_out(winner)
        win.save(OUT + skin + '_win.webp', quality=95, method=4)
        print(skin, 'winner', win.size)


main(*sys.argv[1:5])
