"""Zodiac Shadows Chapter I "The Crimson Oni" (vertical slice): ASCII rooms in
levels/zodiac/ch01/ and data/zodiac/chapters/ch01.json (schema: docs/CONTRACTS.md §4).
Every room uses the generic scenes/zodiac/zodiac_room.tscn. Hero limits: rise <= 2
tiles per jump, gap <= 3 tiles. Re-run after edits:
    python tools/zodiac/core/gen_ch01.py"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
LEVELS = os.path.join(ROOT, 'levels', 'zodiac', 'ch01')
OUT_JSON = os.path.join(ROOT, 'data', 'zodiac', 'chapters', 'ch01.json')
os.makedirs(LEVELS, exist_ok=True)
os.makedirs(os.path.dirname(OUT_JSON), exist_ok=True)
ROOM_SCENE = 'res://scenes/zodiac/zodiac_room.tscn'


class Room:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [['.'] * w for _ in range(h)]
        for x in range(w):
            self.g[0][x] = '#'
            self.g[h - 1][x] = '#'
            self.g[h - 2][x] = '#'            # floor: stand row h-3
        for y in range(h):
            self.g[y][0] = '#'
            self.g[y][w - 1] = '#'

    def fill(self, x0, y0, x1, y1, ch='#'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = ch

    def plat(self, x0, x1, y):               # one-way platform on row y, stand row y-1
        self.fill(x0, y, x1, y, '=')

    def door_gap(self, side, rows=3):         # opening in the side wall above the floor
        x = 0 if side < 0 else self.w - 1
        for y in range(self.h - 2 - rows, self.h - 2):
            self.g[y][x] = '.'

    def write(self, fname, title, spawn):
        self.g[spawn[1]][spawn[0]] = 'P'
        lines = [';name=%s' % title, ';room=%s' % fname.split('.')[0], ';theme=temple'] + [''.join(r) for r in self.g]
        with open(os.path.join(LEVELS, fname), 'w', newline='\n') as f:
            f.write('\n'.join(lines) + '\n')


def door(name, room, x, floor_row, target, spawn, label, seals=0):
    d = {"name": name, "trigger_rect": [x, floor_row - 3, 2, 3], "target_room": target,
         "target_spawn": spawn, "label": label}
    if seals:
        d["requires_seals"] = seals
    return d


def e(kind, x, y):
    return {"type": kind, "position": [x, y]}


ROOMS = {}
H = 20
FLOOR = H - 2          # solid row; stand row 17

# R1 TORII GATE - first contact: a pack of three, then three more. Teaches stones + Full Flash.
r = Room(44, H)
r.door_gap(1)
r.plat(12, 17, 14)
r.plat(24, 30, 12)
r.plat(34, 38, 14)
r.write('zd1_r1_torii.txt', 'Torii Gate', (3, 17))
ROOMS['zd1_r1_torii'] = {
    "index": 1, "name": "Torii Gate", "grid_size": [44, H],
    "intro": "TORII GATE - the shadows move in packs. [1] OX makes your stars pierce. Hold Pulse PAST full charge for a FULL FLASH.",
    "spawns": {"default": [3, 17], "from_hall": [41, 17]},
    "doors": [door("to_hall", None, 42, FLOOR, "zd1_r2_lanterns", "from_torii", "Lantern Hall")],
    "checkpoint": [3, 17], "seal": True,
    "enemies": [e("shadowkhan", 20, 17), e("shadowkhan", 26, 11), e("shadowkhan", 33, 17)],
    "waves": [{"when_alive": 1, "at": 30,
               "enemies": [e("shadowkhan", 40, 17), e("shadowkhan", 36, 13), e("shadowkhan", 15, 13)]}],
    "props": [],
}

# R2 LANTERN HALL - ROOSTER sealed on the high shelf. Elite leads the pack.
r = Room(48, H)
r.door_gap(-1)
r.door_gap(1)
r.plat(8, 13, 15)
r.plat(16, 21, 13)
r.plat(24, 29, 11)
r.fill(31, 9, 38, 9)                    # high shelf (solid), stand row 8
r.plat(40, 44, 14)
r.write('zd1_r2_lanterns.txt', 'Lantern Hall', (2, 17))
ROOMS['zd1_r2_lanterns'] = {
    "index": 2, "name": "Lantern Hall", "grid_size": [48, H],
    "intro": "LANTERN HALL - something glimmers on the high shelf. Only a Full Flash can break a talisman's seal.",
    "spawns": {"default": [2, 17], "from_torii": [2, 17], "from_court": [45, 17]},
    "doors": [door("to_torii", None, 0, FLOOR, "zd1_r1_torii", "from_hall", "Torii Gate"),
              door("to_court", None, 46, FLOOR, "zd1_r3_court", "from_hall", "Bell Courtyard")],
    "checkpoint": [2, 17], "seal": True,
    "enemies": [e("shadowkhan", 18, 17), e("shadowkhan", 22, 12), e("shadowkhan_elite", 34, 8),
                e("shadowkhan", 41, 13)],
    "waves": [{"when_alive": 1, "at": 35,
               "enemies": [e("shadowkhan", 44, 17), e("shadowkhan", 27, 10), e("shadowkhan", 10, 14)]}],
    "props": [{"type": "talisman_seal", "pos": [35, 8], "stone": "rooster"}],
}

# R3 BELL COURTYARD - the widest room, reinforcements on a timer: keep moving.
r = Room(48, H)                          # LevelRoot validator: width <= 48
r.door_gap(-1)
r.door_gap(1)
r.fill(17, 15, 21, 17)                  # bell plinth
r.plat(5, 10, 14)
r.plat(12, 16, 12)
r.plat(24, 29, 13)
r.plat(31, 36, 11)
r.plat(39, 44, 14)
r.write('zd1_r3_court.txt', 'Bell Courtyard', (2, 17))
ROOMS['zd1_r3_court'] = {
    "index": 3, "name": "Bell Courtyard", "grid_size": [48, H],
    "intro": "BELL COURTYARD - more keep coming. Do not stand in your own light.",
    "spawns": {"default": [2, 17], "from_hall": [2, 17], "from_mirrors": [45, 17]},
    "doors": [door("to_hall", None, 0, FLOOR, "zd1_r2_lanterns", "from_court", "Lantern Hall"),
              door("to_mirrors", None, 46, FLOOR, "zd1_r4_mirrors", "from_court", "Shrine of Mirrors")],
    "checkpoint": [2, 17], "seal": True,
    "enemies": [e("shadowkhan", 14, 11), e("shadowkhan", 19, 14), e("shadowkhan", 27, 12),
                e("shadowkhan_elite", 34, 10), e("shadowkhan", 41, 17)],
    "waves": [{"when_alive": 2, "at": 22,
               "enemies": [e("shadowkhan", 44, 17), e("shadowkhan", 42, 13), e("shadowkhan", 4, 17)]},
              {"when_alive": 1, "at": 50,
               "enemies": [e("shadowkhan_elite", 23, 17), e("shadowkhan", 27, 12), e("shadowkhan", 8, 13)]}],
    "props": [],
}

# R4 SHRINE OF MIRRORS - SNAKE sealed at the far end; two elites guard it.
r = Room(46, H)
r.door_gap(-1)
r.plat(7, 12, 14)
r.plat(15, 20, 12)
r.plat(23, 28, 14)
r.plat(31, 36, 12)
r.fill(39, 14, 44, 17)                  # altar block, stand row 13
r.write('zd1_r4_mirrors.txt', 'Shrine of Mirrors', (2, 17))
ROOMS['zd1_r4_mirrors'] = {
    "index": 4, "name": "Shrine of Mirrors", "grid_size": [46, H],
    "intro": "SHRINE OF MIRRORS - a second stone sleeps on the altar. Flash with the room clear, or flash and fight.",
    "spawns": {"default": [2, 17], "from_court": [2, 17], "from_sanctum": [2, 17]},
    "doors": [door("to_court", None, 0, FLOOR, "zd1_r3_court", "from_mirrors", "Bell Courtyard"),
              {"name": "to_sanctum", "trigger_rect": [42, 11, 2, 3], "target_room": "zd1_r5_sanctum",
               "target_spawn": "from_mirrors", "label": "Oni Sanctum", "requires_seals": 4}],
    "checkpoint": [2, 17], "seal": True,
    "enemies": [e("shadowkhan", 14, 17), e("shadowkhan_elite", 18, 11), e("shadowkhan", 26, 13),
                e("shadowkhan_elite", 34, 11), e("shadowkhan", 40, 13)],
    "waves": [{"when_alive": 1, "at": 40,
               "enemies": [e("shadowkhan", 5, 17), e("shadowkhan", 10, 13), e("shadowkhan", 30, 17),
                           e("shadowkhan", 36, 17)]}],
    "props": [{"type": "talisman_seal", "pos": [41, 13], "stone": "snake"}],
}
# R5 ONI SANCTUM - the duel. Flat floor, two perches, nowhere dark enough to hide for long.
r = Room(40, 16)
r.door_gap(-1)
r.plat(6, 10, 10)
r.plat(29, 33, 10)
r.write('zd1_r5_sanctum.txt', 'Oni Sanctum', (3, 13))
ROOMS['zd1_r5_sanctum'] = {
    "index": 5, "name": "Oni Sanctum", "grid_size": [40, 16], "boss": True,
    "boss_title": "RAIRAKKU, THE CRIMSON ONI", "boss_id": "rairakku",
    "intro": "ONI SANCTUM - only the real Rairakku's eyes catch the light.",
    "spawns": {"default": [3, 13], "from_mirrors": [3, 13]},
    "doors": [],
    "checkpoint": [3, 13], "seal": False,
    "enemies": [e("boss_rairakku", 26, 13)],
    "props": [],
}

for rid, info in ROOMS.items():
    info["txt_file"] = "res://levels/zodiac/ch01/%s.txt" % rid
    info["scene_file"] = ROOM_SCENE

# Open the right wall of R4 at the altar door (rows 10-12).
p = os.path.join(LEVELS, 'zd1_r4_mirrors.txt')
with open(p) as f:
    lines = f.read().split('\n')
hdr = 3
for y in range(10, 13):
    row = list(lines[hdr + y])
    row[45] = '.'
    lines[hdr + y] = ''.join(row)
with open(p, 'w', newline='\n') as f:
    f.write('\n'.join(lines))

chapter = {
    "name": "Chapter I: The Crimson Oni",
    "chapter": 1,
    "zodiac": True,
    "start_room": "zd1_r1_torii",
    "room_count": 5,
    "seals_required": 4,
    "boss_name": "RAIRAKKU",
    "intro": "THE CRIMSON ONI - Rairakku's shadows guard the first mask.",
    "rooms": ROOMS,
}
with open(OUT_JSON, 'w', encoding='utf8', newline='\n') as f:
    json.dump(chapter, f, indent=1, ensure_ascii=False)
    f.write('\n')
for rid in ROOMS:
    print(rid)
    with open(os.path.join(LEVELS, rid + '.txt')) as f:
        print(f.read())
