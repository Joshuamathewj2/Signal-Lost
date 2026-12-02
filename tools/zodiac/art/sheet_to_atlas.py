"""Google Flow sheet (flat magenta #FF00FF background) -> game atlas + manifest.

    python tools/zodiac/art/sheet_to_atlas.py <unit>            # one unit from units.json
    python tools/zodiac/art/sheet_to_atlas.py --all

Steps: chroma-key the magenta (soft edge + despill), find the poses as connected
components (dilated so a pose's smoke / claws stay together), drop captions and
stray marks (short or tiny components), sort poses into rows then left to right,
crop each pose, put its pivot at the feet (bottom centre of the lowest solid run),
shelf-pack an atlas and write a manifest in the schema of data/manifests/*.json:
  assets/zodiac/atlases/<unit>.png  +  data/zodiac/manifests/<unit>.json
The display scale is set so the unit's first idle frame is `height_px` tall in the
world (hero ~38 px). Animation -> pose indices (row-major) live in units.json.
Debug: assets/zodiac/_build/<unit>_poses.png (numbered poses on grey)."""
import json
import os
import sys

import numpy as np
from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(HERE)))
sys.path.insert(0, os.path.join(ROOT, 'tools'))
import atlas_prep as ap  # noqa: E402  (label / component_boxes / dilate / shelf_pack)

UNITS = os.path.join(HERE, 'units.json')
KEY = np.array([255.0, 0.0, 255.0])


def key_magenta(rgb):
    """Alpha from distance to magenta; despill the soft edge."""
    d = np.sqrt(((rgb - KEY) ** 2).sum(-1))
    a = np.clip((d - 70.0) / 90.0, 0.0, 1.0)
    out = rgb.copy()
    # Magenta spill: red and blue both well above green. Pull them down toward green
    # (keeps crimson rims, which have little blue).
    spill = (out[..., 2] > out[..., 1] + 30) & (out[..., 0] > out[..., 1] + 30)
    g = out[..., 1]
    out[..., 2] = np.where(spill, np.minimum(out[..., 2], g + 10), out[..., 2])
    out[..., 0] = np.where(spill & (a < 0.95), np.minimum(out[..., 0], g + 60), out[..., 0])
    return out, a


def find_poses(alpha, H, join, min_h_frac, min_area, with_labels=False):
    """Pose boxes [x0, y0, x1, y1, {label ids}] (+ the label map when with_labels):
    crops are later masked to their own labels, so overlapping boxes never bleed."""
    solid = alpha > 0.5
    lab, n = ap.label(ap.dilate(solid, join))
    boxes = ap.component_boxes(lab, n)
    poses = []
    for lid, (x0, y0, x1, y1, _area) in boxes.items():
        h = y1 - y0
        area = int(solid[y0:y1, x0:x1].sum())
        if h < H * min_h_frac or area < min_area:
            continue  # caption text, watermark sparkle, specks
        poses.append([x0, y0, x1, y1, {lid}])
    return (poses, lab) if with_labels else poses


def erase_grid_lines(alpha, cover=0.55, reach=3):
    """Flow sometimes draws thin cell borders. A row / column that is solid across most
    of the sheet is a border: clear its pixels, except where a pose crosses it (solid
    `reach` px on both sides)."""
    a = alpha.copy()
    solid = alpha > 0.5
    H, W = a.shape
    for y in np.flatnonzero(solid.mean(1) > cover):
        up = solid[max(0, y - reach)]
        dn = solid[min(H - 1, y + reach)]
        a[y, ~(up & dn)] = 0.0
    for x in np.flatnonzero(solid.mean(0) > cover):
        lf = solid[:, max(0, x - reach)]
        rt = solid[:, min(W - 1, x + reach)]
        a[~(lf & rt), x] = 0.0
    return a


def merge_extras(poses, want):
    """More pieces than cells (a thrown fin, a smoke wisp drifting off a pose): fold the
    smallest piece into the nearest box until the count is right."""
    poses = [list(p) for p in poses]
    while len(poses) > want:
        i = min(range(len(poses)), key=lambda k: (poses[k][2] - poses[k][0]) * (poses[k][3] - poses[k][1]))
        a = poses.pop(i)

        def gap(b):
            dx = max(0, max(a[0], b[0]) - min(a[2], b[2]))
            dy = max(0, max(a[1], b[1]) - min(a[3], b[3]))
            return dx + dy * 2

        j = min(range(len(poses)), key=lambda k: gap(poses[k]))
        b = poses[j]
        poses[j] = [min(a[0], b[0]), min(a[1], b[1]), max(a[2], b[2]), max(a[3], b[3]), set(b[4]) | set(a[4])]
    return poses


def sort_rows(poses, rows):
    cy = np.array([(p[1] + p[3]) / 2.0 for p in poses])
    order = np.argsort(cy)
    # split into `rows` groups at the biggest gaps in centre-y
    gaps = np.diff(cy[order])
    cut = sorted(np.argsort(gaps)[-(rows - 1):]) if rows > 1 else []
    groups, start = [], 0
    for c in cut:
        groups.append([poses[i] for i in order[start:c + 1]])
        start = c + 1
    groups.append([poses[i] for i in order[start:]])
    return [p for g in groups for p in sorted(g, key=lambda b: b[0])]


def keep_main(alpha_crop, min_frac=0.02):
    """Inside one pose crop, drop small detached bits (watermark sparkles, specks)."""
    solid = alpha_crop > 0.5
    lab, n = ap.label(solid)
    if n <= 1:
        return alpha_crop
    sizes = np.bincount(lab.ravel(), minlength=n + 1)
    sizes[0] = 0
    keep = sizes >= max(sizes.max() * min_frac, 12)
    keep[0] = True
    return np.where(keep[lab], alpha_crop, 0.0)


def pivot(alpha_crop):
    h, w = alpha_crop.shape
    rows = np.flatnonzero((alpha_crop > 0.5).any(1))
    if rows.size == 0:
        return w // 2, h
    bottom = rows[-1]
    band = alpha_crop[max(0, bottom - max(3, h // 20)):bottom + 1] > 0.5
    cols = np.flatnonzero(band.any(0))
    return int((cols[0] + cols[-1]) / 2), int(bottom + 1)


def build(unit, spec):
    src = os.path.join(ROOT, spec['source'])
    img = Image.open(src).convert('RGB')
    rgb = np.asarray(img).astype(np.float32)
    H, W = rgb.shape[:2]
    # Generator watermark sparkles that sit on a body: paint their grey back to ink.
    for (fx0, fy0, fx1, fy1) in spec.get('ink_rects', []):
        reg = rgb[fy0:fy1, fx0:fx1]
        grey = (reg.max(-1) - reg.min(-1) < 30) & (reg.max(-1) > 60)
        reg[grey] = tuple(float(c) for c in spec.get('ink_color', [12, 10, 12]))
    out_rgb, alpha = key_magenta(rgb)
    # Generator badges / marks that are not grey: cleared outright.
    for (ex0, ey0, ex1, ey1) in spec.get('erase_rects', []):
        alpha[ey0:ey1, ex0:ex1] = 0.0
    if spec.get('grid_lines'):
        alpha = erase_grid_lines(alpha)
    # Captions Flow adds under the last row despite "no text": a band below every pose's feet.
    if spec.get('erase_below_frac'):
        alpha[int(H * float(spec['erase_below_frac'])):, :] = 0.0
    poses, labels = find_poses(alpha, H, spec.get('join', 6), spec.get('min_h_frac', 0.09), spec.get('min_area', 600), True)
    want = spec['rows'] * spec['cols']
    poses = merge_extras(poses, want)
    poses = sort_rows(poses, spec['rows'])
    if len(poses) != want:
        raise SystemExit('%s: found %d poses, expected %d (see _build debug)' % (unit, len(poses), want))
    crops = []
    for (x0, y0, x1, y1, ids) in poses:
        pad = int(spec.get('outline', {}).get('px', 0)) + 2
        x0, y0, x1, y1 = max(0, x0 - pad), max(0, y0 - pad), min(W, x1 + pad), min(H, y1 + pad)
        own = np.isin(labels[y0:y1, x0:x1], list(ids))
        a = keep_main(np.where(own, alpha[y0:y1, x0:x1], 0.0))
        col = out_rgb[y0:y1, x0:x1].copy()
        if spec.get('lift'):
            col = col + float(spec['lift']) * (a[..., None] > 0)
        if spec.get('outline'):
            # Readability at game scale: a solid outline (tri-colour crimson) behind the pose.
            o = spec['outline']
            r = int(o.get('px', 8))
            grown = np.clip(ap.box_sum(a, r) / float((2 * r + 1) ** 2) * 6.0, 0.0, 1.0)
            ring = np.clip(grown - a, 0.0, 1.0) * float(o.get('alpha', 0.9))
            oc = np.array(o.get('color', [224, 0, 0]), dtype=np.float32)
            out_a = a + ring * (1.0 - a)
            col = np.where(out_a[..., None] > 0, (col * a[..., None] + oc * ring[..., None] * (1.0 - a[..., None])) / np.maximum(out_a[..., None], 1e-4), 0.0)
            a = out_a
        rgba = np.dstack([col, a * 255.0]).clip(0, 255).astype(np.uint8)
        rgba[a <= 0.0, :3] = 0
        crops.append((rgba, (x0, y0, x1, y1)))
    # Atlas
    sizes = [(c.shape[1], c.shape[0]) for c, _ in crops]
    places, (aw, ah) = pack(sizes)
    atlas = Image.new('RGBA', (aw, ah), (0, 0, 0, 0))
    frames = []
    for i, ((c, src_rect), (px, py)) in enumerate(zip(crops, places)):
        atlas.paste(Image.fromarray(c, 'RGBA'), (px, py))
        ox, oy = pivot(c[..., 3].astype(np.float32) / 255.0)
        frames.append({"id": "%s:%d" % (unit, i), "x": px, "y": py, "w": c.shape[1], "h": c.shape[0],
                       "ox": ox, "oy": oy, "override": None, "sheet": unit, "src": list(src_rect)})
    atlas_rel = 'assets/zodiac/atlases/%s.png' % unit
    os.makedirs(os.path.join(ROOT, os.path.dirname(atlas_rel)), exist_ok=True)
    atlas.save(os.path.join(ROOT, atlas_rel))
    idle_h = frames[spec['anims']['idle']['cells'][0]]['oy']
    scale = round(float(spec['height_px']) / max(idle_h, 1), 4)
    anims = {}
    for name, a in spec['anims'].items():
        fr = [frames[i] for i in a['cells']]
        fps = a.get('fps', 8)
        anim = {"frames": fr, "durations": [round(1.0 / fps, 4)] * len(fr), "loop": bool(a.get('loop', False)),
                "fps": fps, "blend": "mix", "anchor": "feet"}
        if a.get('procedural'):
            anim['procedural'] = a['procedural']
        anims[name] = anim
    manifest = {
        "version": 1, "unit": unit, "atlas": "res://" + atlas_rel, "atlas_size": [aw, ah],
        "scale": scale, "foot_offset": 0,
        "collision": {"shape": "capsule", "radius": 8, "height": 28, "units": "world px (after scale)"},
        "notes": spec.get('notes', ''), "sources": {unit: os.path.basename(src)}, "erased_regions": [],
        "animations": anims,
    }
    mpath = os.path.join(ROOT, 'data', 'zodiac', 'manifests', unit + '.json')
    os.makedirs(os.path.dirname(mpath), exist_ok=True)
    with open(mpath, 'w', encoding='utf8', newline='\n') as f:
        json.dump(manifest, f, indent=1)
        f.write('\n')
    debug(unit, crops, frames)
    print('%s: %d poses, atlas %dx%d, scale %.4f -> %s' % (unit, len(frames), aw, ah, scale, mpath))


def pack(sizes, max_w=2048, pad=2):
    x = y = shelf = 0
    places = []
    width = 0
    for (w, h) in sizes:
        if x + w + pad > max_w:
            x = 0
            y += shelf + pad
            shelf = 0
        places.append((x + pad, y + pad))
        x += w + pad
        shelf = max(shelf, h)
        width = max(width, x + pad)
    return places, (width + pad, y + shelf + 2 * pad)


def debug(unit, crops, frames):
    d = os.path.join(ROOT, 'assets', 'zodiac', '_build')
    os.makedirs(d, exist_ok=True)
    cell = 200
    sheet = Image.new('RGB', (cell * 5, cell * ((len(crops) + 4) // 5)), (90, 90, 96))
    dr = ImageDraw.Draw(sheet)
    for i, ((c, _), fr) in enumerate(zip(crops, frames)):
        im = Image.fromarray(c, 'RGBA')
        k = min((cell - 20) / im.width, (cell - 20) / im.height)
        im = im.resize((max(1, int(im.width * k)), max(1, int(im.height * k))))
        ox, oy = (i % 5) * cell + 10, (i // 5) * cell + 10
        sheet.paste(im, (ox, oy), im)
        px, py = ox + int(fr['ox'] * k), oy + int(fr['oy'] * k)
        dr.line([(px - 6, py), (px + 6, py)], fill=(255, 255, 0))
        dr.text((ox, oy), str(i), fill=(255, 255, 0))
    sheet.save(os.path.join(d, unit + '_poses.png'))


def main(argv):
    units = json.load(open(UNITS, encoding='utf8'))
    names = list(units) if '--all' in argv else argv
    for n in names:
        build(n, units[n])


if __name__ == '__main__':
    main(sys.argv[1:])
