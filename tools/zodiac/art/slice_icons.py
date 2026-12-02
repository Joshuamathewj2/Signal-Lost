"""Flow icon sheet (flat magenta background, items in a grid) -> one PNG per item.

    python tools/zodiac/art/slice_icons.py masks      # entries in icons.json

Each item is keyed (same key as sheet_to_atlas.py), cropped to a square with
padding, scaled to `size` px and saved under the name ZodiacArt.tex() looks for
(assets/zodiac/masks/mask_<id>.png, assets/zodiac/stones/stone_<id>_icon.png ...).
Optional per-sheet: erase_below_frac (captions), ink_rects, locked=True also writes
a dark silhouette variant (<name>_locked.png) for unowned stones."""
import json
import os
import sys

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, HERE)
sys.path.insert(0, os.path.join(ROOT, 'tools'))
from sheet_to_atlas import key_magenta, find_poses, sort_rows, keep_main  # noqa: E402

ICONS = os.path.join(HERE, 'icons.json')


def build(name, spec):
    rgb = np.asarray(Image.open(os.path.join(ROOT, spec['source'])).convert('RGB')).astype(np.float32)
    H, W = rgb.shape[:2]
    for (x0, y0, x1, y1) in spec.get('ink_rects', []):
        reg = rgb[y0:y1, x0:x1]
        grey = (reg.max(-1) - reg.min(-1) < 30) & (reg.max(-1) > 60)
        reg[grey] = tuple(float(c) for c in spec.get('ink_color', [20, 20, 20]))
    col, alpha = key_magenta(rgb)
    if spec.get('erase_below_frac'):
        alpha[int(H * float(spec['erase_below_frac'])):, :] = 0.0
    boxes = find_poses(alpha, H, spec.get('join', 4), spec.get('min_h_frac', 0.1), spec.get('min_area', 800))
    boxes = sort_rows(boxes, spec['rows'])
    ids = spec['ids']
    if len(boxes) != len(ids):
        raise SystemExit('%s: found %d items, expected %d' % (name, len(boxes), len(ids)))
    out_dir = os.path.join(ROOT, spec['out_dir'])
    os.makedirs(out_dir, exist_ok=True)
    size = int(spec.get('size', 256))
    for item_id, (x0, y0, x1, y1, _ids) in zip(ids, boxes):
        a = keep_main(alpha[y0:y1, x0:x1])
        rgba = np.dstack([col[y0:y1, x0:x1], a * 255.0]).clip(0, 255).astype(np.uint8)
        rgba[a <= 0.0, :3] = 0
        im = Image.fromarray(rgba, 'RGBA')
        side = int(max(im.width, im.height) * 1.08)
        sq = Image.new('RGBA', (side, side), (0, 0, 0, 0))
        sq.paste(im, ((side - im.width) // 2, (side - im.height) // 2), im)
        sq = sq.resize((size, size), Image.LANCZOS)
        fname = spec['pattern'] % item_id
        sq.save(os.path.join(out_dir, fname))
        if spec.get('locked'):
            arr = np.asarray(sq).astype(np.float32)
            # A silhouette you can still read on a dark screen: grey stone, the glyph only hinted.
            dark = arr.copy()
            lum = arr[..., :3].mean(-1, keepdims=True)
            dark[..., :3] = 28.0 + lum * 0.28 + np.array([0.0, 0.0, 6.0], dtype=np.float32)
            dark[..., 3] *= 0.95
            Image.fromarray(dark.astype(np.uint8), 'RGBA').save(os.path.join(out_dir, fname.replace('_icon', '_locked')))
        print(os.path.join(spec['out_dir'], fname))


def main(argv):
    icons = json.load(open(ICONS, encoding='utf8'))
    for n in (list(icons) if '--all' in argv else argv):
        build(n, icons[n])


if __name__ == '__main__':
    main(sys.argv[1:])
