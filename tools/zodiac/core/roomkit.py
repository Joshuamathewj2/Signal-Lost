"""Shared helpers for the Zodiac Shadows chapter generators (gen_chNN.py).
Room ASCII legend as levels/rooms/*.txt: '#' solid, '.' air, '=' one-way platform,
'P' hero spawn. Floor is the row h-2 (the hero stands on row h-3).
LevelRoot's validator: width <= 48. Hero limits: rise <= 2 tiles, gap <= 3 tiles.
Schema of the chapter JSON: docs/CONTRACTS.md §4."""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
ROOM_SCENE = 'res://scenes/zodiac/zodiac_room.tscn'
MAX_W = 48


class Room:
    def __init__(self, w, h=20):
        assert w <= MAX_W, 'room wider than the LevelRoot validator allows'
        self.w, self.h = w, h
        self.g = [['.'] * w for _ in range(h)]
        for x in range(w):
            self.g[0][x] = '#'
            self.g[h - 1][x] = '#'
            self.g[h - 2][x] = '#'
        for y in range(h):
            self.g[y][0] = '#'
            self.g[y][w - 1] = '#'

    @property
    def stand(self):
        return self.h - 3

    def fill(self, x0, y0, x1, y1, ch='#'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = ch

    def plat(self, x0, x1, y):
        self.fill(x0, y, x1, y, '=')

    def pit(self, x0, x1):
        """A gap in the floor (one row deep onto the bedrock)."""
        self.fill(x0, self.h - 2, x1, self.h - 2, '.')

    def door_gap(self, side, rows=3, top=None):
        x = 0 if side < 0 else self.w - 1
        y1 = (self.h - 3) if top is None else top + rows - 1
        for y in range(y1 - rows + 1, y1 + 1):
            self.g[y][x] = '.'

    def write(self, folder, rid, title, spawn, theme='temple'):
        os.makedirs(folder, exist_ok=True)
        self.g[spawn[1]][spawn[0]] = 'P'
        lines = [';name=%s' % title, ';room=%s' % rid, ';theme=%s' % theme] + [''.join(r) for r in self.g]
        with open(os.path.join(folder, rid + '.txt'), 'w', newline='\n') as f:
            f.write('\n'.join(lines) + '\n')


def door(name, x, stand_row, target, spawn, label, seals=0):
    d = {"name": name, "trigger_rect": [x, stand_row - 2, 2, 3], "target_room": target,
         "target_spawn": spawn, "label": label}
    if seals:
        d["requires_seals"] = seals
    return d


def e(kind, x, y):
    return {"type": kind, "position": [x, y]}


def wave(enemies, when_alive=1, at=None, text=None):
    w = {"when_alive": when_alive, "enemies": enemies}
    if at is not None:
        w["at"] = at
    if text:
        w["text"] = text
    return w


def write_chapter(num, meta, rooms):
    """rooms: {rid: info}. Fills txt_file / scene_file and writes data/zodiac/chapters/chNN.json."""
    for rid, info in rooms.items():
        info["txt_file"] = "res://levels/zodiac/ch%02d/%s.txt" % (num, rid)
        info["scene_file"] = ROOM_SCENE
    chapter = dict(meta)
    chapter.update({"chapter": num, "zodiac": True, "room_count": len(rooms), "rooms": rooms})
    out = os.path.join(ROOT, 'data', 'zodiac', 'chapters', 'ch%02d.json' % num)
    os.makedirs(os.path.dirname(out), exist_ok=True)
    with open(out, 'w', encoding='utf8', newline='\n') as f:
        json.dump(chapter, f, indent=1, ensure_ascii=False)
        f.write('\n')
    return out


def level_dir(num):
    return os.path.join(ROOT, 'levels', 'zodiac', 'ch%02d' % num)


# --- Reachability (hero: rise <= 2 tiles per jump, gap <= 3 tiles) ------------------

RISE = 2
GAP = 3


def _segments(grid):
    """Standable runs: (row, x0, x1) where the hero's feet rest on '#' or '='."""
    h, w = len(grid), len(grid[0])
    segs = []
    for y in range(1, h - 1):
        x = 0
        while x < w:
            ok = grid[y][x] in '.P' and grid[y + 1][x] in '#=' and grid[y - 1][x] != '#'
            if ok:
                x0 = x
                while x + 1 < w and grid[y][x + 1] in '.P' and grid[y + 1][x + 1] in '#=' and grid[y - 1][x + 1] != '#':
                    x += 1
                segs.append((y, x0, x))
            x += 1
    return segs


def _hgap(a, b):
    return max(0, max(a[1], b[1]) - min(a[2], b[2]) - 1)


def _overlap(a, b):
    return min(a[2], b[2]) - max(a[1], b[1]) + 1


def can_move(grid, a, b):
    """Comfortable moves only (the hero's apex is ~2.75 tiles; 2-tile diagonal hops
    onto an edge need a perfect jump). a, b: (row, x0, x1) standable segments.
      same height  gap <= 3
      1 tile up    gap <= 2
      2 tiles up   straight up THROUGH a one-way platform overlapping by >= 2 tiles
      drop         gap <= 3 + drop // 2"""
    up = a[0] - b[0]
    g = _hgap(a, b)
    if up == 0:
        return g <= GAP
    if up == 1:
        return g <= 2
    if up == 2:
        ov = _overlap(a, b)
        if ov < 2:
            return False
        x0, x1 = max(a[1], b[1]), min(a[2], b[2])
        return all(grid[b[0] + 1][x] == '=' for x in range(x0, x1 + 1))
    if up < 0:
        return g <= GAP + (-up) // 2
    return False


def reachable_segments(grid, start):
    segs = _segments(grid)
    seen, todo = set(), []
    for s in segs:
        if s[0] == start[1] and s[1] <= start[0] <= s[2]:
            seen.add(s)
            todo.append(s)
    while todo:
        a = todo.pop()
        for b in segs:
            if b not in seen and can_move(grid, a, b):
                seen.add(b)
                todo.append(b)
    return seen


def check_room(rid, grid, start, points):
    """points: {label: (x, y)} tiles the hero must be able to stand on / next to."""
    seen = reachable_segments(grid, start)
    bad = []
    for label, (x, y) in points.items():
        if not any(s[0] == y and s[1] - 1 <= x <= s[2] + 1 for s in seen):
            bad.append('%s %s' % (label, (x, y)))
    if bad:
        raise SystemExit('UNREACHABLE in %s: %s' % (rid, ', '.join(bad)))


def check_chapter(rooms, grids):
    """grids: {rid: Room}. Checks enemies, waves, seals and doors from the default spawn."""
    for rid, info in rooms.items():
        g = grids[rid].g
        start = tuple(info["spawns"]["default"])
        pts = {}
        for i, en in enumerate(info.get("enemies", [])):
            if not en["type"].startswith("boss_"):
                pts['enemy%d' % i] = tuple(en["position"])
        for wi, wv in enumerate(info.get("waves", [])):
            for i, en in enumerate(wv["enemies"]):
                pts['wave%d.%d' % (wi, i)] = tuple(en["position"])
        for p in info.get("props", []):
            if "pos" in p:
                pts[p["type"]] = tuple(p["pos"])
        for d in info.get("doors", []):
            x, y, w, hh = d["trigger_rect"]
            pts['door ' + d["name"]] = (x if x > 0 else x + 1, y + hh - 1)
        check_room(rid, g, start, pts)
    print('reachability OK:', ', '.join(rooms))
