"""Zodiac Shadows Chapter VII "The Black Mask" (Kuro / Crabkhan, stone: Rat).
Writes levels/zodiac/ch07/*.txt and data/zodiac/chapters/ch07.json. Crabkhan shells turn
every frontal blow and their tears pool on the floor: get behind them, mind the puddles.
Comfortable climbing only (roomkit.can_move), checked before writing.
    python tools/zodiac/core/gen_ch07.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 7
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17

# R1 MOONLIT CLIFFS - first Batkhan: they screech, then dive. Light stuns them.
r = Room(46)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd7_r1_shore'] = r
ROOMS['zd7_r1_shore'] = {
    "index": 1, "name": "Black Shore", "grid_size": [46, 20],
    "intro": "BLACK SHORE - Crabkhan turn every blow from the front. Get behind the shell - you can dash right through them.",
    "spawns": {"default": [3, S], "from_caves": [43, S]},
    "doors": [door("to_caves", 44, S, "zd7_r2_caves", "from_shore", "Weeping Caves")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("crabkhan", 22, S), e("crabkhan", 34, 13), e("shadowkhan", 13, 13), e("shadowkhan", 38, S)],
    "waves": [wave([e("batkhan", 40, 7), e("shadowkhan", 13, 13), e("shadowkhan", 42, S)], when_alive=1, at=28)],
    "props": [{"type": "tear_puddle", "pos": [28, 17], "width": 3}],
}

# R2 BELL TOWER - a tall shaft; flyers above, a pack below.
r = Room(44)
r.door_gap(-1)
r.door_gap(1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(13, 18, 12)
r.plat(26, 31, 12)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd7_r2_caves'] = r
ROOMS['zd7_r2_caves'] = {
    "index": 2, "name": "Weeping Caves", "grid_size": [44, 20],
    "intro": "WEEPING CAVES - black tears pool on the floor and slow you. Fight from the ledges.",
    "spawns": {"default": [2, S], "from_shore": [2, S], "from_shrine": [41, S]},
    "doors": [door("to_shore", 0, S, "zd7_r1_shore", "from_caves", "Black Shore"),
              door("to_shrine", 42, S, "zd7_r3_shrine", "from_caves", "Rat Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("crabkhan", 20, S), e("crabkhan", 32, 13), e("batkhan", 22, 8), e("shadowkhan", 16, 11),
                e("razorkhan", 36, 15)],
    "waves": [wave([e("batkhan", 38, 6), e("batkhan", 6, 7), e("shadowkhan", 30, S)], when_alive=2, at=25),
              wave([e("shadowkhan_elite", 22, S), e("batkhan", 22, 5), e("razorkhan", 8, 15)], when_alive=1, at=52)],
    "props": [{"type": "tear_puddle", "pos": [12, 17], "width": 3}, {"type": "tear_puddle", "pos": [26, 17], "width": 4}],
}

# R3 PIG SHRINE - the PIG stone sealed on the high altar ledge.
r = Room(46)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 19, 12)
r.plat(18, 30, 10)                      # altar ledge (one-way), stand row 9
r.plat(33, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd7_r3_shrine'] = r
ROOMS['zd7_r3_shrine'] = {
    "index": 3, "name": "Rat Shrine", "grid_size": [46, 20],
    "intro": "RAT SHRINE - the RAT stone sleeps on the altar ledge. Wake it with light, and every shell turns.",
    "spawns": {"default": [2, S], "from_caves": [2, S], "from_tidepool": [43, S]},
    "doors": [door("to_caves", 0, S, "zd7_r2_caves", "from_shrine", "Weeping Caves"),
              door("to_tidepool", 44, S, "zd7_r4_tidepool", "from_shrine", "Tide Pools")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("crabkhan", 24, S), e("crabkhan", 26, 9), e("samuraikhan", 12, S), e("shadowkhan", 13, 13),
                e("batkhan", 36, 7)],
    "waves": [wave([e("batkhan", 8, 6), e("batkhan", 40, 6), e("shadowkhan", 30, S)], when_alive=1, at=32)],
    "props": [{"type": "talisman_seal", "pos": [22, 9], "stone": "rat"}],
}

# R4 RAFTERS - long hall under the roof beams, swarms overhead, two waves.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 16, 14)
r.plat(15, 33, 12)                      # the long rafter
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd7_r4_tidepool'] = r
ROOMS['zd7_r4_tidepool'] = {
    "index": 4, "name": "Tide Pools", "grid_size": [48, 20],
    "intro": "TIDE POOLS - the Colossus is near. With the Ox, a heavy blow cracks a shell.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_lair": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd7_r3_shrine", "from_tidepool", "Rat Shrine"),
              door("to_lair", 46, S, "zd7_r5_lair", "from_tidepool", "Colossus Lair", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("crabkhan", 20, S), e("crabkhan", 36, S), e("squidkhan", 28, 11), e("razorkhan", 13, 13),
                e("batkhan", 30, 6), e("shadowkhan", 40, 15)],
    "waves": [wave([e("batkhan", 6, 6), e("batkhan", 42, 6), e("shadowkhan", 30, S)], when_alive=2, at=26),
              wave([e("razorkhan_elite", 28, S), e("batkhan", 20, 5), e("batkhan", 36, 5)], when_alive=1, at=55)],
    "props": [{"type": "tear_puddle", "pos": [22, 17], "width": 4}, {"type": "tear_puddle", "pos": [34, 17], "width": 3}],
}

# R5 THE ROOST - a tall open arena: the Alpha needs room to dive.
r = Room(44)
r.door_gap(-1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd7_r5_lair'] = r
ROOMS['zd7_r5_lair'] = {
    "index": 5, "name": "Colossus Lair", "grid_size": [44, 20], "boss": True,
    "boss_title": "KURO, THE CRABKHAN COLOSSUS", "boss_id": "kuro",
    "intro": "COLOSSUS LAIR - its shell turns everything from the front. Behind it lies the only way.",
    "spawns": {"default": [3, S], "from_tidepool": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_kuro", 28, S)],
    "props": [],
}

SPAWN_P = {'zd7_r1_shore': (3, S), 'zd7_r2_caves': (2, S), 'zd7_r3_shrine': (2, S),
           'zd7_r4_tidepool': (2, S), 'zd7_r5_lair': (3, S)}
# Flyers spawn in the air: reachability only checks the ground villains.
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'tide_caves')
print(write_chapter(N, {
    "name": "Chapter VII: The Black Mask",
    "start_room": "zd7_r1_shore", "seals_required": 4, "boss_name": "KURO",
    "intro": "THE BLACK MASK - Crabkhan guard Kuro's weeping caves.",
}, ROOMS))
