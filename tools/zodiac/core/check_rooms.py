"""Reachability check for every built Zodiac chapter (data/zodiac/chapters/chNN.json):
from each room's default spawn, the hero (rise <= 2 tiles, gap <= 3) must reach every
villain, wave spawn, talisman seal and door. Exit 1 on any failure.
    python tools/zodiac/core/check_rooms.py [chapter ...]"""
import glob
import json
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import ROOT, check_room  # noqa: E402

FLYERS = ('batkhan', 'boss_kiiro')  # spawn in the air


def grid_of(res_path):
    path = os.path.join(ROOT, res_path.replace('res://', ''))
    with open(path) as f:
        return [ln for ln in f.read().split('\n') if ln and not ln.startswith(';')]


def points(info):
    pts = {}
    for i, en in enumerate(info.get("enemies", [])):
        if not en["type"].startswith("boss_") and en["type"] not in FLYERS:
            pts['enemy%d %s' % (i, en["type"])] = tuple(en["position"])
    for wi, wv in enumerate(info.get("waves", [])):
        for i, en in enumerate(wv["enemies"]):
            if en["type"] not in FLYERS:
                pts['wave%d.%d' % (wi, i)] = tuple(en["position"])
    for p in info.get("props", []):
        if "pos" in p:
            pts[p["type"]] = tuple(p["pos"])
    for d in info.get("doors", []):
        x, y, w, hh = d["trigger_rect"]
        pts['door ' + d["name"]] = (x if x > 0 else x + 1, y + hh - 1)
    return pts


def main(chapters):
    files = sorted(glob.glob(os.path.join(ROOT, 'data', 'zodiac', 'chapters', 'ch*.json')))
    failed = False
    for f in files:
        num = int(os.path.basename(f)[2:4])
        if chapters and num not in chapters:
            continue
        data = json.load(open(f, encoding='utf8'))
        for rid, info in data["rooms"].items():
            try:
                check_room(rid, grid_of(info["txt_file"]), tuple(info["spawns"]["default"]), points(info))
            except SystemExit as ex:
                print(ex)
                failed = True
        print('ch%02d checked' % num)
    sys.exit(1 if failed else 0)


if __name__ == '__main__':
    main([int(a) for a in sys.argv[1:]])
