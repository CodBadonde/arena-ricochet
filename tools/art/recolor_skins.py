# Makes the "new colours" skins (D-071) from Conor's own art: one band of hues in
# the pose, portrait and token strip is turned to another colour, the rest stays.
#   python3 tools/art/recolor_skins.py          (all of them)
# Skins with their own drawings come in through import_skin.py instead.
# Not part of the game build (tools/ is not exported).
import os
import numpy as np
from PIL import Image
A = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../assets/')

# skin id: hero, hue band (from, to, soft edge; degrees), least saturation,
# least brightness, turn (degrees), saturation x, brightness x
SKINS = {
    'skin_rammer_red_alert': ('rammer', 37, 62, 3, 0.55, 0.10, -46, 1.05, 0.92),
    'skin_robo_lime': ('robo', 12, 44, 5, 0.45, 0.10, 62, 1.0, 0.95),
    'skin_dash_ultraviolet': ('dash', 180, 225, 8, 0.25, 0.0, 78, 0.95, 1.0),
    'skin_spike_cold_steel': ('spike', -14, 8, 4, 0.50, 0.12, 215, 1.0, 1.05),
}


# Skin tones close to the hue band: the face in the middle of the token keeps its own
KEEP_FACE = ('skin_spike_cold_steel',)
FACE = 0.6  # share of the body's radius
BODY_FILL = 0.84  # same as TokenFace.BODY_FILL


def recolor(im, lo, hi, soft, sat, val, turn, ks, kv, keep_face=False):
    a = np.asarray(im.convert('RGBA'))
    hsv = np.asarray(Image.fromarray(a[..., :3]).convert('HSV')).astype(np.float32)
    h, s, v = hsv[..., 0] * 360 / 256, hsv[..., 1] / 255, hsv[..., 2] / 255
    off = np.abs((h - (lo + hi) / 2 + 180) % 360 - 180) - (hi - lo) / 2
    w = np.clip(1 - off / soft, 0, 1) * np.clip((s - sat) / 0.12 + 1, 0, 1) * np.clip((v - val) / 0.08 + 1, 0, 1)
    if keep_face:
        y, x = np.mgrid[:a.shape[0], :a.shape[1]]
        half = a.shape[0] / 2
        w = w * np.clip((np.hypot(x % (2 * half) - half, y - half) / (half * BODY_FILL) - FACE) / 0.02, 0, 1)
    turned = np.stack([((h + turn) % 360) * 256 / 360, np.clip(s * ks, 0, 1) * 255, np.clip(v * kv, 0, 1) * 255], -1)
    new = np.asarray(Image.fromarray(turned.astype(np.uint8), 'HSV').convert('RGB')).astype(np.float32)
    rgb = a[..., :3] * (1 - w[..., None]) + new * w[..., None]
    return Image.fromarray(np.dstack([np.clip(rgb + 0.5, 0, 255).astype(np.uint8), a[..., 3]]))


if __name__ == '__main__':
    os.makedirs(A + 'skins', exist_ok=True)
    for skin, (hero, *how) in SKINS.items():
        for src, name in (('poses/%s.png', '_pose.png'), ('portraits/%s.png', '_portrait.png'), ('token_faces/%s.webp', '_tokens.webp')):
            out = recolor(Image.open(A + src % hero), *how, keep_face=skin in KEEP_FACE and 'token' in src)
            out.save(A + 'skins/' + skin + name, **({'quality': 92, 'method': 4} if name.endswith('webp') else {}))
        print(skin)
