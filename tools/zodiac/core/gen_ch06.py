"""Zodiac Shadows Chapter VI "The Orange Mask" (Orenji / Squidkhan, stone: Monkey).
Writes levels/zodiac/ch06/*.txt and data/zodiac/chapters/ch06.json. Squidkhan lurk and
grab from the dark; light makes them let go - so every grab is a choice: pulse and be
seen, or stay held. Comfortable climbing only.
    python tools/zodiac/core/gen_ch06.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 6
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17

r = Room(46)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 24, 12)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd6_r1_cove'] = r
ROOMS['zd6_r1_cove'] = {
    "index": 1, "name": "Ink Cove", "grid_size": [46, 20],
    "intro": "INK COVE - Squidkhan grab from the dark. If one holds you, light makes it let go.",
    "spawns": {"default": [3, S], "from_grotto": [43, S]},
    "doors": [door("to_grotto", 44, S, "zd6_r2_grotto", "from_cove", "Drowned Grotto")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("squidkhan", 22, S), e("shadowkhan", 18, 11), e("shadowkhan", 33, 13), e("razorkhan", 40, S)],
    "waves": [wave([e("squidkhan", 42, S), e("shadowkhan", 12, 13), e("batkhan", 30, 6)], when_alive=1, at=28)],
    "props": [],
}

r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(5, 10, 16)
r.plat(9, 15, 14)
r.plat(14, 20, 12)
r.plat(27, 33, 12)
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd6_r2_grotto'] = r
ROOMS['zd6_r2_grotto'] = {
    "index": 2, "name": "Drowned Grotto", "grid_size": [48, 20],
    "intro": "DROWNED GROTTO - arms in every shadow. Keep your battery for the grabs.",
    "spawns": {"default": [2, S], "from_cove": [2, S], "from_shrine": [45, S]},
    "doors": [door("to_cove", 0, S, "zd6_r1_cove", "from_grotto", "Ink Cove"),
              door("to_shrine", 46, S, "zd6_r3_shrine", "from_grotto", "Monkey Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("squidkhan", 20, S), e("squidkhan", 26, S), e("razorkhan", 17, 11), e("shadowkhan", 30, 11),
                e("sumokhan", 38, S)],
    "waves": [wave([e("squidkhan", 44, S), e("shadowkhan", 7, 15), e("batkhan", 24, 6)], when_alive=2, at=26),
              wave([e("squidkhan", 32, S), e("razorkhan_elite", 12, 13), e("shadowkhan", 39, 15)], when_alive=1, at=55)],
    "props": [],
}

r = Room(46)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 19, 12)
r.plat(18, 30, 10)
r.plat(33, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd6_r3_shrine'] = r
ROOMS['zd6_r3_shrine'] = {
    "index": 3, "name": "Monkey Shrine", "grid_size": [46, 20],
    "intro": "MONKEY SHRINE - the MONKEY stone sleeps above the water. A Full Flash wakes it, and every arm in the shrine.",
    "spawns": {"default": [2, S], "from_grotto": [2, S], "from_tide": [43, S]},
    "doors": [door("to_grotto", 0, S, "zd6_r2_grotto", "from_shrine", "Drowned Grotto"),
              door("to_tide", 44, S, "zd6_r4_tide", "from_shrine", "Tide Halls")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("squidkhan", 22, S), e("squidkhan", 26, 9), e("shadowkhan", 13, 13), e("razorkhan", 35, 13),
                e("batkhan", 34, 6)],
    "waves": [wave([e("squidkhan", 40, S), e("shadowkhan", 8, 15), e("batkhan", 10, 6)], when_alive=1, at=32)],
    "props": [{"type": "talisman_seal", "pos": [22, 9], "stone": "monkey"}],
}

r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 16, 14)
r.plat(15, 33, 12)
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd6_r4_tide'] = r
ROOMS['zd6_r4_tide'] = {
    "index": 4, "name": "Tide Halls", "grid_size": [48, 20],
    "intro": "TIDE HALLS - the Elder's brood. Do not let two of them hold you at once.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_abyss": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd6_r3_shrine", "from_tide", "Monkey Shrine"),
              door("to_abyss", 46, S, "zd6_r5_abyss", "from_tide", "The Abyss", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("squidkhan", 20, S), e("squidkhan", 36, S), e("squidkhan", 24, 11), e("razorkhan_elite", 30, 11),
                e("batkhan", 14, 6), e("shadowkhan", 40, 15)],
    "waves": [wave([e("shadowkhan", 44, S), e("batkhan", 8, 6), e("razorkhan", 18, 11)], when_alive=2, at=26),
              wave([e("squidkhan", 28, S), e("sumokhan", 40, S), e("batkhan", 22, 5)], when_alive=1, at=55)],
    "props": [],
}

r = Room(46)
r.door_gap(-1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(31, 36, 14)
r.plat(35, 40, 16)
GRIDS['zd6_r5_abyss'] = r
ROOMS['zd6_r5_abyss'] = {
    "index": 5, "name": "The Abyss", "grid_size": [46, 20], "boss": True,
    "boss_title": "ORENJI, THE SQUIDKHAN ELDER", "boss_id": "orenji",
    "intro": "THE ABYSS - it reaches across the whole hall. Light is the only thing it lets go for.",
    "spawns": {"default": [3, S], "from_tide": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_orenji", 28, S)],
    "props": [],
}

SPAWN_P = {'zd6_r1_cove': (3, S), 'zd6_r2_grotto': (2, S), 'zd6_r3_shrine': (2, S),
           'zd6_r4_tide': (2, S), 'zd6_r5_abyss': (3, S)}
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'sea_shrine')
print(write_chapter(N, {
    "name": "Chapter VI: The Orange Mask",
    "start_room": "zd6_r1_cove", "seals_required": 4, "boss_name": "ORENJI",
    "intro": "THE ORANGE MASK - Squidkhan haunt Orenji's drowned shrine.",
}, ROOMS))
