# Cuts Conor's two trap sheets (3x3 on magenta) into assets/props/<name>_cracked.png
# and <name>_broken.png, on the same 256 px canvas as the whole objects (D-050).
#   python3 tools/art/import_trap_sheets.py damaged.jpg broken.jpg [all]
# Only the pieces the game uses are written unless "all" is given.
# Not part of the game build (tools/ is not exported).
import os, sys
import numpy as np
from PIL import Image, ImageFilter
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/props/')
DAMAGED = ['stone_crate_cracked', 'ice_crate_cracked', 'lava_crate_cracked', 'sunken_crate_cracked', 'stone_block_cracked',
           'sunken_block_cracked', 'ice_crystal_cracked', 'lava_pad_cooled', 'sand_patch']
BROKEN = ['stone_crate_broken', 'ice_crate_broken', 'lava_crate_broken', 'sunken_crate_broken', 'stone_block_broken',
          'sunken_block_broken', 'ice_crystal_broken', 'desert_urn_broken', None]
USED = {'stone_crate_cracked', 'ice_crate_cracked', 'lava_crate_cracked', 'sunken_crate_cracked',
        'stone_crate_broken', 'ice_crate_broken', 'lava_crate_broken', 'sunken_crate_broken', 'desert_urn_broken'}


# Soft-edged pieces with no blue in them: how far blue sits below green in their own
# colour. Blue then measures the background much better than pinkness does.
SOFT = {'lava_crate_broken': 0.0, 'sand_patch': 50.0}


def key_soft(cell, offset):
    a = np.asarray(cell.convert('RGB')).astype(np.float32)
    alpha = np.clip(1.0 - (a[..., 2] - a[..., 1] + offset) / (255.0 + offset), 0.0, 1.0)
    alpha = np.clip((alpha - 0.12) / 0.8, 0.0, 1.0)
    back = np.array([255.0, 0.0, 255.0])
    colour = np.clip((a - back * (1 - alpha[..., None])) / np.maximum(alpha, 0.05)[..., None], 0, 255)
    colour[..., 2] = np.minimum(colour[..., 2], np.maximum(colour[..., 1] - offset * 0.5, 0))
    return Image.fromarray(np.dstack([colour, alpha * 255]).astype(np.uint8), 'RGBA')


def key(cell):
    """Magenta to transparent. How pink a pixel is says how much background shows
    through it, so soft edges and scorch marks keep their own colour."""
    a = np.asarray(cell.convert('RGB')).astype(np.float32)
    r, g, b = a[..., 0], a[..., 1], a[..., 2]
    pink = np.clip((np.minimum(r, b) - g) / 255.0, 0.0, 1.0)
    # Purple coral is a little pink too: only count what is close to pure magenta,
    # or is joined to the background
    solid = pink < 0.12
    alpha = np.clip(1.0 - pink * 1.06, 0.0, 1.0)
    alpha[solid] = 1.0
    back = np.stack([np.full_like(r, 255), np.zeros_like(r), np.full_like(r, 255)], -1)
    colour = np.clip((a - back * (1 - alpha[..., None])) / np.maximum(alpha, 0.05)[..., None], 0, 255)
    # Whatever pink is left at the edges goes to the level of the green channel
    limit = np.maximum(colour[..., 1], 0)
    near = np.asarray(Image.fromarray(np.uint8(alpha < 0.5) * 255).filter(ImageFilter.MaxFilter(7))) > 0
    spill = near & (np.minimum(colour[..., 0], colour[..., 2]) > limit)
    over = np.minimum(colour[..., 0], colour[..., 2]) - limit
    for c in (0, 2):
        colour[..., c] = np.where(spill, colour[..., c] - over, colour[..., c])
    alpha[alpha < 0.06] = 0.0
    return Image.fromarray(np.dstack([colour, alpha * 255]).astype(np.uint8), 'RGBA')


def main():
    everything = 'all' in sys.argv[3:]
    out = sys.argv[4] if len(sys.argv) > 4 else OUT
    for path, names in zip(sys.argv[1:3], (DAMAGED, BROKEN)):
        sheet = Image.open(path)
        step = sheet.width / 3.0
        for i, name in enumerate(names):
            if name is None or not (everything or name in USED):
                continue
            x, y = (i % 3) * step, (i // 3) * step
            cell = sheet.crop((round(x), round(y), round(x + step), round(y + step)))
            im = key_soft(cell, SOFT[name]) if name in SOFT else key(cell)
            box = im.getchannel('A').point(lambda v: 255 if v > 60 else 0).getbbox()
            cx, cy = (box[0] + box[2]) / 2.0, (box[1] + box[3]) / 2.0
            side = max(box[2] - box[0], box[3] - box[1]) + 2
            im = im.crop((round(cx - side / 2), round(cy - side / 2), round(cx + side / 2), round(cy + side / 2)))
            im.resize((256, 256), Image.LANCZOS).save(os.path.join(out, name + '.png'))
            print(name, box, side)


if __name__ == '__main__':
    main()
