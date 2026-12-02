#!/usr/bin/env python3
"""v4 "Overdrive" sheets -> tools/atlas_prep.json (sheets + units).

The v4 Google Flow sheets are labelled grids (one pose per cell, a white
uppercase caption under each pose, sometimes a thin grey ground line). This
script finds the captions on the keyed sheet, turns every caption into a cell
(between the previous caption row and this caption, split halfway between
neighbouring captions), erases captions + ground lines, and writes one hand
rect per pose into atlas_prep.json. The hero turnaround has no captions: its
eight figures are taken left to right as components.

  python tools/gen_v4_atlas.py            # rewrite the v4 entries in atlas_prep.json
  python tools/atlas_prep.py --unit sumo  # then build atlases + manifests

Cells are listed row-major; UNITS maps animation names onto cell indices.
"""
import json
import os
import sys

import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import atlas_prep as ap  # noqa: E402

CONFIG = ap.CONFIG_PATH
WATERMARK = None
KEY = {"lum": [0, 24], "max_sat": 16, "hole_min_area": 150, "feather": 2}

# sheet -> expected caption grid (rows, cols); used to sanity-check detection.
SHEETS = {
    "boss_listener": (3, 5),
    "sumo": (3, 5),
    "blade": (3, 5),
    "speedster": (3, 5),
    "electro": (3, 5),
    "hero_powers": (4, 5),
}

# Cells (row-major) per sheet, for reference:
#  boss_listener: idle glide listen windup slam / sweep scream dash transition enraged / stagger defeat blade_fx ring_fx bell_fx
#  sumo:          idle walk1 walk2 stomp_raise stomp_impact / windup charge slap grab body_slam / hurt stagger defeat shockwave dust
#  blade:         idle run1 run2 wall_cling backflip / l_slash r_slash spin lunge x_cut / throw parry hurt defeat x_fx
#  speedster:     idle sprint1 sprint2 sprint3 slide / windup dash knee flurry spin_kick / hurt dizzy defeat afterimage burst
#  electro:       idle walk1 walk2 hover teleport / charging blast slam chain discharge / hurt stagger defeat orb pillar
#  hero_powers:   raise full_shield block shatter bubble / assembly armour armour_walk punch armour_block /
#                 reactor charging firing beam impact / normal growing giant giant_stomp shrinking


def A(cells, fps=8, loop=False, anchor=None, proc=None, events=None, blend=None, isolate=False):
    d = {"cells": cells, "fps": fps}
    if loop:
        d["loop"] = True
    if anchor:
        d["anchor"] = anchor
    if proc:
        d["procedural"] = proc
    if events:
        d["events"] = events
    if blend:
        d["blend"] = blend
    if isolate:
        d["isolate"] = True
    return d


BREATHE = {"breathe": 0.025, "period": 1.6}
WARN = {"shake": 2.0, "tint": "warning"}

UNITS = {
    "boss_listener": {
        "sheet": "boss_listener",
        "notes": "THE LAST LISTENER (v4 Chapter III finale). Google Flow sheet, one pose per action; motion is procedural.",
        "scale": 0.36, "collision": {"shape": "capsule", "radius": 26, "height": 120},
        "animations": {
            "idle": A([0], loop=True, proc={"breathe": 0.03, "period": 2.2}),
            "walk": A([1], loop=True, proc={"bob": 6}),
            "listen": A([2], loop=True, proc={"breathe": 0.02, "period": 1.2}),
            "windup": A([3], fps=2, proc=WARN),
            "slam": A([4], fps=6),
            "sweep": A([5], fps=6),
            "scream": A([6], fps=4, proc={"shake": 3.0}),
            "dash": A([7], fps=6),
            "transition": A([8], fps=2, proc={"shake": 3.5}),
            "enraged": A([9], loop=True, proc={"breathe": 0.035, "period": 0.9}),
            "stagger": A([10], fps=4, proc={"shake": 1.5}),
            "defeat": A([11], fps=4),
            "sound_blade": A([12], loop=True, anchor="center", blend="add"),
            "scream_ring": A([13], anchor="center", blend="add"),
            "bell": A([14], loop=True, anchor="center"),
        },
    },
    "sumo": {
        "sheet": "sumo",
        "notes": "THE SUMO - Iron Mountain (v4 villain).",
        "scale": 0.18, "collision": {"shape": "capsule", "radius": 18, "height": 56},
        "animations": {
            "idle": A([0], loop=True, proc=BREATHE),
            "walk": A([1, 2], fps=4, loop=True, proc={"bob": 3},
                      events=[{"frame": 0, "event": "footstep_heavy"}, {"frame": 1, "event": "footstep_heavy"}]),
            "stomp_raise": A([3], fps=2, proc=WARN),
            "stomp": A([4], fps=6),
            "windup": A([5], fps=2, proc=WARN),
            "charge": A([6], fps=6, loop=True, proc={"bob": 2}),
            "slap": A([7], fps=6),
            "grab": A([8], fps=6),
            "body_slam": A([9], fps=6),
            "hit": A([10], fps=8),
            "stagger": A([11], fps=4),
            "defeat": A([11, 12], fps=4),
            "shockwave": A([13], anchor="center", blend="add"),
            "dust": A([14], anchor="center"),
        },
    },
    "blade": {
        "sheet": "blade",
        "notes": "THE BLADE - Twin Fang (v4 villain). Knife on each hand.",
        "scale": 0.115, "collision": {"shape": "capsule", "radius": 8, "height": 28},
        "animations": {
            "idle": A([0], loop=True, proc=BREATHE),
            "run": A([1, 2], fps=8, loop=True),
            "wall_cling": A([3], fps=4),
            "roll": A([4], fps=6),
            "ready": A([10], fps=2, proc=WARN),
            "l_slash": A([5], fps=8),
            "r_slash": A([6], fps=8),
            "spin": A([7], fps=8, proc={"shake": 1.0}),
            "lunge": A([8], fps=8),
            "x_cut": A([9], fps=6),
            "throw": A([10], fps=6),
            "parry": A([11], fps=6),
            "hit": A([12], fps=8),
            "defeat": A([12, 13], fps=4),
            "x_slash": A([14], anchor="center", blend="add"),
        },
    },
    "speedster": {
        "sheet": "speedster",
        "notes": "THE SPEEDSTER - Red Streak (v4 villain).",
        "scale": 0.095, "collision": {"shape": "capsule", "radius": 8, "height": 28},
        "animations": {
            "idle": A([0], loop=True, proc={"bob": 2}),
            "run": A([1, 2, 3], fps=12, loop=True),
            "slide": A([4], fps=6),
            "ready": A([5], fps=2, proc=WARN),
            "dash": A([6], fps=10),
            "knee": A([7], fps=8),
            "flurry": A([8], fps=10, proc={"shake": 1.5}),
            "spin_kick": A([9], fps=8),
            "hit": A([10], fps=8),
            "stagger": A([11], fps=4),
            "defeat": A([11, 12], fps=4),
            "afterimage": A([13], fps=8),
            "burst": A([14], anchor="center", blend="add"),
        },
    },
    "electro": {
        "sheet": "electro",
        "notes": "ELECTRO - The Storm Priest (v4 villain).",
        "scale": 0.135, "collision": {"shape": "capsule", "radius": 10, "height": 34},
        "animations": {
            "idle": A([0], loop=True, proc={"breathe": 0.02, "period": 0.8}),
            "walk": A([1, 2], fps=5, loop=True, proc={"bob": 2}),
            "hover": A([3], loop=True, proc={"bob": 4}),
            "teleport": A([4], fps=6),
            "charge": A([5], fps=2, proc=WARN),
            "blast": A([6], fps=6),
            "slam": A([7], fps=6),
            "chain": A([8], fps=6),
            "discharge": A([9], fps=4, proc={"shake": 2.0}),
            "hit": A([10], fps=8),
            "stagger": A([11], fps=4),
            "defeat": A([11, 12], fps=4),
            "orb": A([13], loop=True, anchor="center", blend="add"),
            "pillar": A([14], anchor="feet", blend="add"),
        },
    },
    "hero_powers": {
        "sheet": "hero_powers",
        "notes": "Hero hidden powers (v4): Echo Shield, Iron Veil armour, Arc Reactor blaster, Colossus.",
        "scale": 0.115, "collision": None,
        "animations": {
            "shield_raise": A([0], fps=6),
            "shield_bubble": A([4], loop=True, anchor="center", blend="add",
                               proc={"breathe": 0.04, "period": 0.7}),
            "shield_shatter": A([3], fps=6, anchor="center"),
            "armour_assemble": A([5], fps=6),
            "armour_idle": A([6], loop=True, proc=BREATHE),
            "armour_walk": A([7], fps=6, loop=True, proc={"bob": 2}),
            "armour_punch": A([8], fps=8),
            "armour_block": A([9], fps=6),
            "reactor": A([10], loop=True),
            "reactor_charge": A([11], fps=4, proc={"shake": 1.0}),
            "reactor_fire": A([12], fps=6),
            "beam": A([13], loop=True, anchor="center", blend="add"),
            "impact": A([14], anchor="center", blend="add"),
            "grow": A([16], fps=6),
            "giant": A([17], loop=True, proc=BREATHE),
            "giant_stomp": A([18], fps=6),
        },
    },
}


def text_comps(sheet):
    comps = ap.find_components(sheet, (0, 0, sheet.w, sheet.h), join=2, min_area=20)
    return [c for c in comps if _white_caption(sheet, c)]


def _white_caption(sheet, c):
    """Caption-height component that is mostly white / light grey (bold fonts are
    too dense for atlas_prep's text_like)."""
    x0, y0, x1, y1, _ = c
    if not 14 <= y1 - y0 <= 40:
        return False
    sub = sheet.rgba[y0:y1, x0:x1].astype(np.int32)
    op = sub[..., 3] > 128
    if op.sum() == 0:
        return False
    mx = sub[..., :3].max(2)
    white = op & (mx - sub[..., :3].min(2) < 50) & (mx > 150)
    return white.sum() / op.sum() > 0.6


def cluster(vals, gap):
    vals = sorted(vals, key=lambda v: v[0])
    groups = []
    for v in vals:
        if groups and v[0] - groups[-1][-1][0] <= gap:
            groups[-1].append(v)
        else:
            groups.append([v])
    return groups


# Sheets whose art is itself white (the hero): captions only count inside these y bands.
CAPTION_BANDS = {"hero_powers": [(358, 394), (737, 773), (1116, 1152), (1495, 1531)]}


def detect_captions(sheet):
    """Caption boxes grouped into rows: [[(x0, y0, x1, y1), ...], ...] top to bottom."""
    texts = text_comps(sheet)
    bands = CAPTION_BANDS.get(sheet.name)
    if bands:
        texts = [c for c in texts if any(b0 <= c[1] and c[3] <= b1 for b0, b1 in bands)]
    rows = cluster([((c[1] + c[3]) / 2, c) for c in texts], 18)
    out = []
    for r in rows:
        cs = [c for _, c in r]
        if len(cs) < 4:
            continue
        words = cluster([(c[0], c) for c in sorted(cs, key=lambda c: c[0])], 1)
        # merge letters into captions: x-gap < 100 px (columns are ~550 px apart)
        caps = []
        for c in sorted(cs, key=lambda c: c[0]):
            if caps and c[0] - caps[-1][2] < 100:
                caps[-1] = (min(caps[-1][0], c[0]), min(caps[-1][1], c[1]), max(caps[-1][2], c[2]), max(caps[-1][3], c[3]))
            else:
                caps.append(tuple(c[:4]))
        out.append(caps)
        del words
    return out


def ground_line_erases(sheet_rgb, y_top, y_bot, width):
    """Thin grey ground lines between y_top and y_bot (exclusive) -> only_if erase rects."""
    sub = sheet_rgb[y_top:y_bot]
    mx = sub.max(2)
    sat = mx - sub.min(2)
    frac = ((sat < 30) & (mx > 45)).mean(1)
    out = []
    for i in np.flatnonzero(frac > 0.18):
        y = y_top + int(i)
        if out and y - out[-1][3] <= 2:
            out[-1][3] = y + 1
        else:
            out.append([0, y, width, y + 1])
    return [{"rect": [r[0], r[1] - 2, r[2], r[3] + 2], "only_if": {"max_sat": 40},
             "reason": "ground line"} for r in out]


def build_sheet(name, expect):
    cfg = {"key": dict(KEY)}
    raw = ap.KeyedSheet(name, cfg, os.path.join(ap.BASE_DIR, "assets", "sprites", "_source"), None)
    rows = detect_captions(raw)
    sizes = [len(r) for r in rows]
    full = [r for r in rows if len(r) == expect[1]]
    if len(rows) != expect[0] or not full or any(n > expect[1] for n in sizes):
        raise SystemExit(f"[gen_v4_atlas] {name}: expected {expect}, found caption rows {sizes}")
    # A caption that touches art is not text-like; rebuild it from the grid's
    # column centres (complete rows) and erase only white pixels in its band.
    centres = [sum((r[i][0] + r[i][2]) / 2 for r in full) / len(full) for i in range(expect[1])]
    erase = []
    for ri, caps in enumerate(rows):
        if len(caps) == expect[1]:
            continue
        top = min(c[1] for c in caps)
        bottom = max(c[3] for c in caps)
        have = [(c[0] + c[2]) / 2 for c in caps]
        for cx in centres:
            if all(abs(cx - h) > 150 for h in have):
                caps.append((int(cx) - 60, top, int(cx) + 60, bottom))
                erase.append({"rect": [int(cx) - 190, top - 6, int(cx) + 190, bottom + 6],
                              "only_if": {"max_sat": 60}, "reason": "caption (inferred from grid)"})
        caps.sort(key=lambda c: c[0])
    cells = []
    prev_bottom = 0
    for caps in rows:
        top = min(c[1] for c in caps)
        bottom = max(c[3] for c in caps)
        for c in caps:
            erase.append({"rect": [c[0] - 6, c[1] - 6, c[2] + 6, c[3] + 6], "reason": "caption"})
        erase += ground_line_erases(raw.rgb, max(prev_bottom, top - 60), top, raw.w)
        xs = [(c[0] + c[2]) / 2 for c in caps]
        for i, c in enumerate(caps):
            x0 = 0 if i == 0 else int((xs[i - 1] + xs[i]) / 2)
            x1 = raw.w if i == len(caps) - 1 else int((xs[i] + xs[i + 1]) / 2)
            cells.append([x0, prev_bottom + 4, x1, top - 4])
        prev_bottom = bottom + 6
    return {"key": dict(KEY), "erase": erase}, cells


def trim_cells(name, sheet_cfg, cells):
    """Shrink each cell to its art, dropping small fragments of neighbouring poses
    that poke in through the cell's left / right edge."""
    sh = ap.KeyedSheet(name, sheet_cfg, os.path.join(ap.BASE_DIR, "assets", "sprites", "_source"), WATERMARK)
    out = []
    for x0, y0, x1, y1 in cells:
        a = sh.rgba[y0:y1, x0:x1, 3] > 60
        labels, n = ap.label(ap.dilate(a, 6))
        labels = np.where(a, labels, 0)
        boxes = ap.component_boxes(labels, n)
        total = float(a.sum()) or 1.0
        keep = []
        for lab, (bx0, by0, bx1, by1, area) in boxes.items():
            edge = bx0 <= 1 or bx1 >= (x1 - x0) - 1
            if area < 40 or (edge and area < 0.15 * total):
                continue
            keep.append((bx0, by0, bx1, by1))
        if not keep:
            out.append([x0, y0, x1, y1])
            continue
        out.append([x0 + min(k[0] for k in keep), y0 + min(k[1] for k in keep),
                    x0 + max(k[2] for k in keep), y0 + max(k[3] for k in keep)])
    return out


def turnaround():
    cfg = {"key": dict(KEY)}
    sh = ap.KeyedSheet("hero_turnaround", cfg, os.path.join(ap.BASE_DIR, "assets", "sprites", "_source"), None)
    # Neighbouring scarves touch, so split the row at the 7 emptiest columns
    # near the even spacing instead of trusting connected components.
    occ = (sh.rgba[..., 3] > 60).sum(0).astype(np.float64)
    cols = np.flatnonzero(occ > 0)
    x_lo, x_hi = int(cols.min()), int(cols.max()) + 1
    step = (x_hi - x_lo) / 8.0
    cuts = [x_lo]
    for k in range(1, 8):
        c = x_lo + k * step
        w0, w1 = int(c - step * 0.3), int(c + step * 0.3)
        cuts.append(w0 + int(np.argmin(occ[w0:w1])))
    cuts.append(x_hi)
    rects = [list(ap.tight_rect(sh, (cuts[i], 0, cuts[i + 1], sh.h))) for i in range(8)]
    unit = {
        "notes": "Hero 360 turnaround for the title screen: 8 views in 45 degree steps, left to right "
                 "(front, front-3/4 R, right profile, back-3/4, back, back-3/4, left profile, front-3/4 L).",
        "scale": 0.30, "foot_offset": 0, "fps": 8, "collision": None,
        "animations": {
            "turn": {"sheet": "hero_turnaround", "fps": 6, "loop": True, "rects": rects},
        },
    }
    return {"key": dict(KEY)}, unit


def main():
    global WATERMARK
    with open(CONFIG, "r", encoding="utf-8") as f:
        cfg = json.load(f)
    WATERMARK = cfg.get("watermark")
    cells_by_sheet = {}
    for name, expect in SHEETS.items():
        sheet_cfg, cells = build_sheet(name, expect)
        cells = trim_cells(name, sheet_cfg, cells)
        cfg["sheets"][name] = sheet_cfg
        cells_by_sheet[name] = cells
        print(f"[gen_v4_atlas] {name}: {len(cells)} cells, {len(sheet_cfg['erase'])} erase rects")
    for uname, u in UNITS.items():
        cells = cells_by_sheet[u["sheet"]]
        anims = {}
        for an, spec in u["animations"].items():
            d = {k: v for k, v in spec.items() if k != "cells"}
            d["sheet"] = u["sheet"]
            d["rects"] = [cells[i] for i in spec["cells"]]
            anims[an] = d
        cfg["units"][uname] = {"notes": u["notes"], "scale": u["scale"], "foot_offset": 0, "fps": 8,
                               "collision": dict(u["collision"], units="world px (after scale)") if u["collision"] else None,
                               "animations": anims}
    sheet_cfg, unit = turnaround()
    cfg["sheets"]["hero_turnaround"] = sheet_cfg
    cfg["units"]["hero_turnaround"] = unit
    with open(CONFIG, "w", encoding="utf-8") as f:
        json.dump(cfg, f, indent=1)
        f.write("\n")
    print("[gen_v4_atlas] wrote", CONFIG)


if __name__ == "__main__":
    main()
