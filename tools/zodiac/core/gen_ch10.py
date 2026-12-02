"""Zodiac Shadows Chapter X "The Masked King" (Torudo, the finale, stone: Tiger).
Writes levels/zodiac/ch10/*.txt and data/zodiac/chapters/ch10.json. Every kind of
Shadowkhan the nine generals commanded, elites first, in mixed waves. The TIGER stone
waits in room 4: its balance is the only thing that breaks Torudo's Shield of Nine.
    python tools/zodiac/core/gen_ch10.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 10
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17

# R1 GATE OF NINE MASKS - two stairs and a wide floor; blades, armour and pincers.
r = Room(46)
r.door_gap(1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(13, 18, 12)
r.plat(28, 33, 12)
r.plat(32, 37, 14)
r.plat(36, 41, 16)
GRIDS['zd10_r1_gate'] = r
ROOMS['zd10_r1_gate'] = {
    "index": 1, "name": "Gate of Nine Masks", "grid_size": [46, 20],
    "intro": "GATE OF NINE MASKS - every shadow the generals ever led stands between you and the King.",
    "spawns": {"default": [3, S], "from_bridge": [43, S]},
    "doors": [door("to_bridge", 44, S, "zd10_r2_bridge", "from_gate", "Bridge of Echoes")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("shadowkhan_elite", 20, S), e("samuraikhan", 30, S), e("razorkhan_elite", 15, 11),
                e("mantiskhan", 30, 11), e("mantiskhan", 38, S), e("batkhan", 24, 6)],
    "waves": [wave([e("crabkhan", 40, S), e("minikhan", 10, S), e("minikhan", 12, S), e("batkhan", 8, 6)],
                   when_alive=2, at=28),
              wave([e("squidkhan", 26, S), e("shadowkhan_elite", 34, 13), e("mantiskhan_spitter", 16, 11)],
                   when_alive=1, at=55)],
    "props": [{"type": "fish_lure", "pos": [6, 17]}],
}

# R2 BRIDGE OF ECHOES - a sunken floor under a long one-way bridge.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.pit(19, 28)
r.plat(4, 9, 16)
r.plat(8, 13, 14)
r.plat(17, 30, 16)                      # the bridge (one-way), stand row 15
r.plat(21, 26, 14)
r.plat(34, 39, 14)
r.plat(38, 43, 16)
GRIDS['zd10_r2_bridge'] = r
ROOMS['zd10_r2_bridge'] = {
    "index": 2, "name": "Bridge of Echoes", "grid_size": [48, 20],
    "intro": "BRIDGE OF ECHOES - the brutes hold the bridge, the wings hold the sky.",
    "spawns": {"default": [2, S], "from_gate": [2, S], "from_hall": [45, S]},
    "doors": [door("to_gate", 0, S, "zd10_r1_gate", "from_bridge", "Gate of Nine Masks"),
              door("to_hall", 46, S, "zd10_r3_hall", "from_bridge", "Hall of Generals")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("sumokhan", 24, 15), e("samuraikhan", 36, S), e("mantiskhan_spitter", 11, 13),
                e("razorkhan_elite", 36, 13), e("batkhan", 18, 6), e("batkhan", 32, 5)],
    "waves": [wave([e("crabkhan", 42, S), e("mantiskhan", 15, S), e("mantiskhan", 31, S)], when_alive=2, at=26),
              wave([e("squidkhan", 40, S), e("shadowkhan_elite", 23, 13), e("batkhan", 10, 6)],
                   when_alive=1, at=55)],
    "props": [],
}

# R3 HALL OF GENERALS - a high gallery joined to both stairs; the swarm below.
r = Room(46)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 19, 12)
r.plat(18, 27, 10)                      # gallery (one-way), stand row 9
r.plat(26, 31, 12)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd10_r3_hall'] = r
ROOMS['zd10_r3_hall'] = {
    "index": 3, "name": "Hall of Generals", "grid_size": [46, 20],
    "intro": "HALL OF GENERALS - the light-eaters swarm the floor. Keep the fish for when they latch.",
    "spawns": {"default": [2, S], "from_bridge": [2, S], "from_stair": [43, S]},
    "doors": [door("to_bridge", 0, S, "zd10_r2_bridge", "from_hall", "Bridge of Echoes"),
              door("to_stair", 44, S, "zd10_r4_stair", "from_hall", "Tiger's Stair")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("minikhan", 18, S), e("minikhan", 21, S), e("minikhan", 24, S), e("crabkhan", 30, S),
                e("mantiskhan_spitter", 22, 9), e("samuraikhan", 13, 13), e("batkhan", 34, 6)],
    "waves": [wave([e("squidkhan", 40, S), e("mantiskhan", 33, 13), e("mantiskhan", 8, 15)], when_alive=2, at=28),
              wave([e("sumokhan", 26, S), e("razorkhan_elite", 16, 11), e("shadowkhan_elite", 37, 15),
                    e("batkhan", 12, 5)], when_alive=1, at=55)],
    "props": [{"type": "fish_lure", "pos": [4, 17]}],
}

# R4 TIGER'S STAIR - the TIGER stone on the high terrace; the King's guard below.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(13, 18, 12)
r.plat(17, 31, 10)                      # terrace (one-way), stand row 9
r.plat(30, 35, 12)
r.plat(34, 39, 14)
r.plat(38, 43, 16)
GRIDS['zd10_r4_stair'] = r
ROOMS['zd10_r4_stair'] = {
    "index": 4, "name": "Tiger's Stair", "grid_size": [48, 20],
    "intro": "TIGER'S STAIR - the TIGER stone sleeps above. Balance is the only thing the King fears.",
    "spawns": {"default": [2, S], "from_hall": [2, S], "from_throne": [45, S]},
    "doors": [door("to_hall", 0, S, "zd10_r3_hall", "from_stair", "Hall of Generals"),
              door("to_throne", 46, S, "zd10_r5_throne", "from_stair", "Throne of Masks", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("shadowkhan_elite", 26, 9), e("samuraikhan", 22, S), e("crabkhan", 34, S),
                e("mantiskhan", 12, 13), e("mantiskhan", 36, 13), e("batkhan", 24, 5)],
    "waves": [wave([e("sumokhan", 40, S), e("razorkhan_elite", 16, 11), e("batkhan", 8, 6)], when_alive=2, at=26),
              wave([e("squidkhan", 28, S), e("mantiskhan_spitter", 32, 11), e("shadowkhan_elite", 10, 15),
                    e("batkhan", 38, 6)], when_alive=1, at=55)],
    "props": [{"type": "talisman_seal", "pos": [24, 9], "stone": "tiger"}],
}

# R5 THRONE OF MASKS - a wide hall with a perch at each end to dodge the quake.
r = Room(48)
r.door_gap(-1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(34, 39, 14)
r.plat(38, 43, 16)
GRIDS['zd10_r5_throne'] = r
ROOMS['zd10_r5_throne'] = {
    "index": 5, "name": "Throne of Masks", "grid_size": [48, 20], "boss": True,
    "boss_title": "TORUDO, THE MASKED KING", "boss_id": "torudo",
    "intro": "THRONE OF MASKS - his shield turns every blow. Wake the Tiger, then strike.",
    "spawns": {"default": [3, S], "from_stair": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_torudo", 30, S)],
    "props": [],
}

SPAWN_P = {'zd10_r1_gate': (3, S), 'zd10_r2_bridge': (2, S), 'zd10_r3_hall': (2, S),
           'zd10_r4_stair': (2, S), 'zd10_r5_throne': (3, S)}
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'throne_of_masks')
print(write_chapter(N, {
    "name": "Chapter X: The Masked King",
    "start_room": "zd10_r1_gate", "seals_required": 4, "boss_name": "TORUDO",
    "intro": "THE MASKED KING - the nine masks bow to Torudo. End it.",
}, ROOMS))
