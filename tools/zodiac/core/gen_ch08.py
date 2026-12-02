"""Zodiac Shadows Chapter VIII "The Hundred Legs" (Mosugurin / Minikhan, stone: Sheep).
Writes levels/zodiac/ch08/*.txt and data/zodiac/chapters/ch08.json. Minikhan swarm, latch
on and eat the hero's light; every gauntlet room keeps a fish lure - their one weakness. Comfortable climbing only.
    python tools/zodiac/core/gen_ch08.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 8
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
GRIDS['zd8_r1_marsh'] = r
ROOMS['zd8_r1_marsh'] = {
    "index": 1, "name": "Lantern Marsh", "grid_size": [46, 20],
    "intro": "LANTERN MARSH - Minikhan eat light: if they latch on, your battery drains. A fish lure pulls them all away.",
    "spawns": {"default": [3, S], "from_lanterns": [43, S]},
    "doors": [door("to_lanterns", 44, S, "zd8_r2_lanterns", "from_marsh", "Drowned Lanterns")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("minikhan", 20, S), e("minikhan", 23, S), e("minikhan", 26, S), e("shadowkhan", 15, 13), e("minikhan", 36, 15), e("shadowkhan", 40, S)],
    "waves": [wave([e("shadowkhan", 42, S), e("shadowkhan", 30, 13), e("razorkhan", 10, S)], when_alive=1, at=28)],
    "props": [{"type": "fish_lure", "pos": [6, 17]}],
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
GRIDS['zd8_r2_lanterns'] = r
ROOMS['zd8_r2_lanterns'] = {
    "index": 2, "name": "Drowned Lanterns", "grid_size": [48, 20],
    "intro": "DROWNED LANTERNS - swarms in the reeds. Strike them off one by one, or use the fish.",
    "spawns": {"default": [2, S], "from_marsh": [2, S], "from_shrine": [45, S]},
    "doors": [door("to_marsh", 0, S, "zd8_r1_marsh", "from_lanterns", "Lantern Marsh"),
              door("to_shrine", 46, S, "zd8_r3_shrine", "from_lanterns", "Sheep Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("minikhan", 16, S), e("minikhan", 19, S), e("minikhan", 32, S), e("minikhan", 35, S), e("shadowkhan", 17, 11),
                e("razorkhan", 30, 11), e("batkhan", 24, 6)],
    "waves": [wave([e("shadowkhan", 44, S), e("shadowkhan", 7, 15), e("batkhan", 40, 6)], when_alive=2, at=26),
              wave([e("minikhan", 24, S), e("minikhan", 28, S), e("razorkhan", 12, 13), e("shadowkhan", 39, 15)], when_alive=1, at=55)],
    "props": [{"type": "fish_lure", "pos": [24, 17]}],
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
GRIDS['zd8_r3_shrine'] = r
ROOMS['zd8_r3_shrine'] = {
    "index": 3, "name": "Sheep Shrine", "grid_size": [46, 20],
    "intro": "SHEEP SHRINE - the SHEEP stone sleeps on the terrace. A Full Flash wakes it - and every hungry mouth.",
    "spawns": {"default": [2, S], "from_lanterns": [2, S], "from_nest": [43, S]},
    "doors": [door("to_lanterns", 0, S, "zd8_r2_lanterns", "from_shrine", "Drowned Lanterns"),
              door("to_nest", 44, S, "zd8_r4_nest", "from_shrine", "The Nest")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("minikhan", 20, S), e("minikhan", 24, S), e("minikhan", 28, S), e("shadowkhan_elite", 26, 9), e("shadowkhan", 13, 13),
                e("razorkhan", 35, 13), e("batkhan", 34, 6)],
    "waves": [wave([e("minikhan", 40, S), e("minikhan", 42, S), e("shadowkhan", 8, 15), e("batkhan", 10, 6)], when_alive=1, at=32)],
    "props": [{"type": "fish_lure", "pos": [4, 17]}, {"type": "talisman_seal", "pos": [24, 9], "stone": "sheep"}],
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
GRIDS['zd8_r4_nest'] = r
ROOMS['zd8_r4_nest'] = {
    "index": 4, "name": "The Nest", "grid_size": [48, 20],
    "intro": "THE NEST - the brood is thickest here. Keep your light for the stone.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_pit": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd8_r3_shrine", "from_nest", "Sheep Shrine"),
              door("to_pit", 46, S, "zd8_r5_pit", "from_nest", "Hundred-Legs Pit", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("minikhan", 18, S), e("minikhan", 21, S), e("minikhan", 36, S), e("minikhan", 39, S), e("razorkhan_elite", 24, 11),
                e("squidkhan", 13, 13), e("batkhan", 30, 6), e("crabkhan", 35, 13)],
    "waves": [wave([e("shadowkhan", 44, S), e("batkhan", 8, 6), e("razorkhan", 18, 11)], when_alive=2, at=26),
              wave([e("minikhan", 26, S), e("minikhan", 30, S), e("shadowkhan_elite", 40, 15), e("batkhan", 22, 5)], when_alive=1, at=55)],
    "props": [{"type": "fish_lure", "pos": [26, 17]}],
}

# R5 TITAN'S RING - a wide sumo ring with two perches to dodge the quake.
r = Room(46)
r.door_gap(-1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(31, 36, 14)
r.plat(35, 40, 16)
GRIDS['zd8_r5_pit'] = r
ROOMS['zd8_r5_pit'] = {
    "index": 5, "name": "Hundred-Legs Pit", "grid_size": [46, 20], "boss": True,
    "boss_title": "MOSUGURIN, THE HUNDRED-LEGS", "boss_id": "mosugurin",
    "intro": "HUNDRED-LEGS PIT - it breeds without end and eats your light. It cannot resist a fish.",
    "spawns": {"default": [3, S], "from_nest": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_mosugurin", 28, S)],
    "props": [{"type": "fish_lure", "pos": [6, 17]}],
}

SPAWN_P = {'zd8_r1_marsh': (3, S), 'zd8_r2_lanterns': (2, S), 'zd8_r3_shrine': (2, S),
           'zd8_r4_nest': (2, S), 'zd8_r5_pit': (3, S)}
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'swamp_temple')
print(write_chapter(N, {
    "name": "Chapter VIII: The Hundred Legs",
    "start_room": "zd8_r1_marsh", "seals_required": 4, "boss_name": "MOSUGURIN",
    "intro": "THE HUNDRED LEGS - Minikhan swarm Mosugurin's swamp temple.",
}, ROOMS))
