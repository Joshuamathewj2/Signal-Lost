"""Zodiac Shadows Chapter V "The Blue Mask" (Ikazuki / Samuraikhan, stone: Horse).
Writes levels/zodiac/ch05/*.txt and data/zodiac/chapters/ch05.json. Samuraikhan guard
from the front and crack under light: every room asks you to pulse at the right moment
(and pay for it in exposure). Comfortable climbing only.
    python tools/zodiac/core/gen_ch05.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 5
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
GRIDS['zd5_r1_moat'] = r
ROOMS['zd5_r1_moat'] = {
    "index": 1, "name": "Storm Moat", "grid_size": [46, 20],
    "intro": "STORM MOAT - Samuraikhan turn blades from the front. Light cracks their armour: then strike.",
    "spawns": {"default": [3, S], "from_gate": [43, S]},
    "doors": [door("to_gate", 44, S, "zd5_r2_gate", "from_moat", "Iron Gate")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("samuraikhan", 22, S), e("shadowkhan", 18, 11), e("shadowkhan", 33, 13), e("razorkhan", 40, S)],
    "waves": [wave([e("samuraikhan", 42, S), e("shadowkhan", 12, 13), e("batkhan", 30, 6)], when_alive=1, at=28)],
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
GRIDS['zd5_r2_gate'] = r
ROOMS['zd5_r2_gate'] = {
    "index": 2, "name": "Iron Gate", "grid_size": [48, 20],
    "intro": "IRON GATE - a shield wall. One Scream breaks a line of them; it also tells the whole gate where you are.",
    "spawns": {"default": [2, S], "from_moat": [2, S], "from_armoury": [45, S]},
    "doors": [door("to_moat", 0, S, "zd5_r1_moat", "from_gate", "Storm Moat"),
              door("to_armoury", 46, S, "zd5_r3_armoury", "from_gate", "Armoury")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("samuraikhan", 20, S), e("samuraikhan", 26, S), e("razorkhan", 17, 11), e("shadowkhan", 30, 11),
                e("sumokhan", 38, S)],
    "waves": [wave([e("samuraikhan", 44, S), e("shadowkhan", 7, 15), e("batkhan", 24, 6)], when_alive=2, at=26),
              wave([e("samuraikhan", 32, S), e("razorkhan_elite", 12, 13), e("shadowkhan", 39, 15)], when_alive=1, at=55)],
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
GRIDS['zd5_r3_armoury'] = r
ROOMS['zd5_r3_armoury'] = {
    "index": 3, "name": "Armoury", "grid_size": [46, 20],
    "intro": "ARMOURY - the HORSE stone sleeps on the weapon rack. A Full Flash wakes it, and every suit of armour.",
    "spawns": {"default": [2, S], "from_gate": [2, S], "from_bridge": [43, S]},
    "doors": [door("to_gate", 0, S, "zd5_r2_gate", "from_armoury", "Iron Gate"),
              door("to_bridge", 44, S, "zd5_r4_bridge", "from_armoury", "Thunder Bridge")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("samuraikhan", 22, S), e("samuraikhan", 26, 9), e("shadowkhan", 13, 13), e("razorkhan", 35, 13),
                e("batkhan", 34, 6)],
    "waves": [wave([e("samuraikhan", 40, S), e("shadowkhan", 8, 15), e("batkhan", 10, 6)], when_alive=1, at=32)],
    "props": [{"type": "talisman_seal", "pos": [22, 9], "stone": "horse"}],
}

r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 16, 14)
r.plat(15, 33, 12)
r.plat(32, 38, 14)
r.plat(37, 42, 16)
GRIDS['zd5_r4_bridge'] = r
ROOMS['zd5_r4_bridge'] = {
    "index": 4, "name": "Thunder Bridge", "grid_size": [48, 20],
    "intro": "THUNDER BRIDGE - the Shogun's honour guard. Crack them, cut them, keep moving.",
    "spawns": {"default": [2, S], "from_armoury": [2, S], "from_hall": [45, S]},
    "doors": [door("to_armoury", 0, S, "zd5_r3_armoury", "from_bridge", "Armoury"),
              door("to_hall", 46, S, "zd5_r5_hall", "from_bridge", "Shogun's Hall", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("samuraikhan", 20, S), e("samuraikhan", 36, S), e("samuraikhan", 24, 11), e("razorkhan_elite", 30, 11),
                e("batkhan", 14, 6), e("shadowkhan", 40, 15)],
    "waves": [wave([e("shadowkhan", 44, S), e("batkhan", 8, 6), e("razorkhan", 18, 11)], when_alive=2, at=26),
              wave([e("samuraikhan", 28, S), e("sumokhan", 40, S), e("batkhan", 22, 5)], when_alive=1, at=55)],
    "props": [],
}

r = Room(46)
r.door_gap(-1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(31, 36, 14)
r.plat(35, 40, 16)
GRIDS['zd5_r5_hall'] = r
ROOMS['zd5_r5_hall'] = {
    "index": 5, "name": "Shogun's Hall", "grid_size": [46, 20], "boss": True,
    "boss_title": "IKAZUKI, THE SAMURAIKHAN SHOGUN", "boss_id": "ikazuki",
    "intro": "SHOGUN'S HALL - his armour drinks your blows. Light shatters it.",
    "spawns": {"default": [3, S], "from_bridge": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_ikazuki", 28, S)],
    "props": [],
}

SPAWN_P = {'zd5_r1_moat': (3, S), 'zd5_r2_gate': (2, S), 'zd5_r3_armoury': (2, S),
           'zd5_r4_bridge': (2, S), 'zd5_r5_hall': (3, S)}
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'castle')
print(write_chapter(N, {
    "name": "Chapter V: The Blue Mask",
    "start_room": "zd5_r1_moat", "seals_required": 4, "boss_name": "IKAZUKI",
    "intro": "THE BLUE MASK - Samuraikhan hold Ikazuki's storm castle.",
}, ROOMS))
