"""Zodiac Shadows Chapter IV "The Green Mask" (Midori / Sumokhan, stone: Dog).
Writes levels/zodiac/ch04/*.txt and data/zodiac/chapters/ch04.json. Sumokhan are slow
walls of muscle whose stomps send waves along the floor: rooms have long floors (the
waves' road) and raised one-way platforms (the escape). Comfortable climbing only.
    python tools/zodiac/core/gen_ch04.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 4
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17

# R1 MOUNTAIN GATE - one Sumokhan, a Shadowkhan escort. Learn to leave the floor.
r = Room(46)
r.door_gap(1)
r.plat(8, 13, 16)
r.plat(12, 17, 14)
r.plat(28, 33, 14)
r.plat(32, 37, 16)
GRIDS['zd4_r1_gate'] = r
ROOMS['zd4_r1_gate'] = {
    "index": 1, "name": "Mountain Gate", "grid_size": [46, 20],
    "intro": "MOUNTAIN GATE - Sumokhan stomps run along the floor. Jump them, or stay up high.",
    "spawns": {"default": [3, S], "from_quarry": [43, S]},
    "doors": [door("to_quarry", 44, S, "zd4_r2_quarry", "from_gate", "Stone Quarry")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("sumokhan", 24, S), e("shadowkhan", 15, 13), e("shadowkhan", 36, 15), e("shadowkhan", 40, S)],
    "waves": [wave([e("shadowkhan", 42, S), e("shadowkhan", 30, 13), e("razorkhan", 10, S)], when_alive=1, at=28)],
    "props": [],
}

# R2 STONE QUARRY - two brutes on the long floor, Batkhan above.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(5, 10, 16)
r.plat(9, 15, 14)
r.plat(14, 20, 12)
r.plat(27, 33, 12)
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd4_r2_quarry'] = r
ROOMS['zd4_r2_quarry'] = {
    "index": 2, "name": "Stone Quarry", "grid_size": [48, 20],
    "intro": "STONE QUARRY - two mountains walk the floor. The ledges are yours.",
    "spawns": {"default": [2, S], "from_gate": [2, S], "from_shrine": [45, S]},
    "doors": [door("to_gate", 0, S, "zd4_r1_gate", "from_quarry", "Mountain Gate"),
              door("to_shrine", 46, S, "zd4_r3_shrine", "from_quarry", "Dog Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("sumokhan", 18, S), e("sumokhan", 34, S), e("shadowkhan", 17, 11), e("razorkhan", 30, 11),
                e("batkhan", 24, 6)],
    "waves": [wave([e("shadowkhan", 44, S), e("shadowkhan", 7, 15), e("batkhan", 40, 6)], when_alive=2, at=26),
              wave([e("sumokhan", 26, S), e("razorkhan", 12, 13), e("shadowkhan", 39, 15)], when_alive=1, at=55)],
    "props": [],
}

# R3 DOG SHRINE - the DOG stone on the high terrace; a Sumokhan guards the stairs.
r = Room(46)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 19, 12)
r.plat(18, 30, 10)                      # terrace (one-way), stand row 9
r.plat(33, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd4_r3_shrine'] = r
ROOMS['zd4_r3_shrine'] = {
    "index": 3, "name": "Dog Shrine", "grid_size": [46, 20],
    "intro": "DOG SHRINE - a stone sleeps on the terrace. Wake it with light; the mountain below will feel it.",
    "spawns": {"default": [2, S], "from_quarry": [2, S], "from_steps": [43, S]},
    "doors": [door("to_quarry", 0, S, "zd4_r2_quarry", "from_shrine", "Stone Quarry"),
              door("to_steps", 44, S, "zd4_r4_steps", "from_shrine", "Thousand Steps")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("sumokhan", 22, S), e("shadowkhan_elite", 26, 9), e("shadowkhan", 13, 13), e("razorkhan", 35, 13),
                e("batkhan", 34, 6)],
    "waves": [wave([e("sumokhan", 40, S), e("shadowkhan", 8, 15), e("batkhan", 10, 6)], when_alive=1, at=32)],
    "props": [{"type": "talisman_seal", "pos": [24, 9], "stone": "dog"}],
}

# R4 THOUSAND STEPS - the long climb to the Titan; brutes, blades and wings.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 16, 14)
r.plat(15, 33, 12)
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd4_r4_steps'] = r
ROOMS['zd4_r4_steps'] = {
    "index": 4, "name": "Thousand Steps", "grid_size": [48, 20],
    "intro": "THOUSAND STEPS - the Titan's roar shakes the stairs. Keep moving.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_arena": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd4_r3_shrine", "from_steps", "Dog Shrine"),
              door("to_arena", 46, S, "zd4_r5_arena", "from_steps", "Titan's Ring", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("sumokhan", 20, S), e("sumokhan", 38, S), e("razorkhan_elite", 24, 11), e("shadowkhan", 13, 13),
                e("batkhan", 30, 6), e("shadowkhan", 35, 13)],
    "waves": [wave([e("shadowkhan", 44, S), e("batkhan", 8, 6), e("razorkhan", 18, 11)], when_alive=2, at=26),
              wave([e("sumokhan", 28, S), e("shadowkhan_elite", 40, 15), e("batkhan", 22, 5)], when_alive=1, at=55)],
    "props": [],
}

# R5 TITAN'S RING - a wide sumo ring with two perches to dodge the quake.
r = Room(46)
r.door_gap(-1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(31, 36, 14)
r.plat(35, 40, 16)
GRIDS['zd4_r5_arena'] = r
ROOMS['zd4_r5_arena'] = {
    "index": 5, "name": "Titan's Ring", "grid_size": [46, 20], "boss": True,
    "boss_title": "MIDORI, THE SUMOKHAN TITAN", "boss_id": "midori",
    "intro": "TITAN'S RING - when the mountain stamps, leave the ground. When it gasps, strike.",
    "spawns": {"default": [3, S], "from_steps": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_midori", 28, S)],
    "props": [],
}

SPAWN_P = {'zd4_r1_gate': (3, S), 'zd4_r2_quarry': (2, S), 'zd4_r3_shrine': (2, S),
           'zd4_r4_steps': (2, S), 'zd4_r5_arena': (3, S)}
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'monastery')
print(write_chapter(N, {
    "name": "Chapter IV: The Green Mask",
    "start_room": "zd4_r1_gate", "seals_required": 4, "boss_name": "MIDORI",
    "intro": "THE GREEN MASK - Sumokhan hold Midori's mountain.",
}, ROOMS))
