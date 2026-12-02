"""Zodiac Shadows Chapter III "The Yellow Mask" (Kiiro / Batkhan, stone: Pig).
Writes levels/zodiac/ch03/*.txt and data/zodiac/chapters/ch03.json. Batkhan fly over open
shafts while Shadowkhan / Razorkhan hold the floor: the threat comes from above and below.
Comfortable climbing only (roomkit.can_move), checked before writing.
    python tools/zodiac/core/gen_ch03.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 3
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
GRIDS['zd3_r1_cliffs'] = r
ROOMS['zd3_r1_cliffs'] = {
    "index": 1, "name": "Moonlit Cliffs", "grid_size": [46, 20],
    "intro": "MOONLIT CLIFFS - Batkhan hunt from above. Their screech finds you without light; a Scream knocks them out of the sky.",
    "spawns": {"default": [3, S], "from_tower": [43, S]},
    "doors": [door("to_tower", 44, S, "zd3_r2_tower", "from_cliffs", "Bell Tower")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("batkhan", 20, 9), e("batkhan", 30, 8), e("shadowkhan", 24, S), e("shadowkhan", 38, S)],
    "waves": [wave([e("batkhan", 40, 7), e("shadowkhan", 13, 13), e("shadowkhan", 42, S)], when_alive=1, at=28)],
    "props": [],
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
GRIDS['zd3_r2_tower'] = r
ROOMS['zd3_r2_tower'] = {
    "index": 2, "name": "Bell Tower", "grid_size": [44, 20],
    "intro": "BELL TOWER - the shaft is theirs. Fight on the floor, or climb and meet them.",
    "spawns": {"default": [2, S], "from_cliffs": [2, S], "from_shrine": [41, S]},
    "doors": [door("to_cliffs", 0, S, "zd3_r1_cliffs", "from_tower", "Moonlit Cliffs"),
              door("to_shrine", 42, S, "zd3_r3_shrine", "from_tower", "Pig Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("batkhan", 16, 7), e("batkhan", 28, 6), e("batkhan", 22, 10), e("shadowkhan", 20, S),
                e("razorkhan", 33, 13)],
    "waves": [wave([e("batkhan", 38, 6), e("batkhan", 6, 7), e("shadowkhan", 30, S)], when_alive=2, at=25),
              wave([e("shadowkhan_elite", 22, S), e("batkhan", 22, 5), e("razorkhan", 8, 15)], when_alive=1, at=52)],
    "props": [],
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
GRIDS['zd3_r3_shrine'] = r
ROOMS['zd3_r3_shrine'] = {
    "index": 3, "name": "Pig Shrine", "grid_size": [46, 20],
    "intro": "PIG SHRINE - a stone sleeps on the altar ledge. Full Flash it awake - and every wing in the shrine turns.",
    "spawns": {"default": [2, S], "from_tower": [2, S], "from_rafters": [43, S]},
    "doors": [door("to_tower", 0, S, "zd3_r2_tower", "from_shrine", "Bell Tower"),
              door("to_rafters", 44, S, "zd3_r4_rafters", "from_shrine", "Rafters")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("batkhan", 24, 5), e("batkhan", 36, 8), e("shadowkhan_elite", 27, 9), e("shadowkhan", 12, S),
                e("razorkhan", 35, 13)],
    "waves": [wave([e("batkhan", 8, 6), e("batkhan", 40, 6), e("shadowkhan", 30, S)], when_alive=1, at=32)],
    "props": [{"type": "talisman_seal", "pos": [22, 9], "stone": "pig"}],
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
GRIDS['zd3_r4_rafters'] = r
ROOMS['zd3_r4_rafters'] = {
    "index": 4, "name": "Rafters", "grid_size": [48, 20],
    "intro": "RAFTERS - the roost is close. Stay out of the open, and keep a Scream ready.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_roost": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd3_r3_shrine", "from_rafters", "Pig Shrine"),
              door("to_roost", 46, S, "zd3_r5_roost", "from_rafters", "The Roost", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("batkhan", 14, 7), e("batkhan", 24, 6), e("batkhan", 34, 7), e("razorkhan", 24, 11),
                e("shadowkhan", 20, S), e("shadowkhan", 40, S)],
    "waves": [wave([e("batkhan", 6, 6), e("batkhan", 42, 6), e("shadowkhan", 30, S)], when_alive=2, at=26),
              wave([e("razorkhan_elite", 28, S), e("batkhan", 20, 5), e("batkhan", 36, 5)], when_alive=1, at=55)],
    "props": [],
}

# R5 THE ROOST - a tall open arena: the Alpha needs room to dive.
r = Room(44)
r.door_gap(-1)
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(30, 35, 14)
r.plat(34, 39, 16)
GRIDS['zd3_r5_roost'] = r
ROOMS['zd3_r5_roost'] = {
    "index": 5, "name": "The Roost", "grid_size": [44, 20], "boss": True,
    "boss_title": "KIIRO, THE BATKHAN ALPHA", "boss_id": "kiiro",
    "intro": "THE ROOST - it sees in the dark. Make it see your light instead.",
    "spawns": {"default": [3, S], "from_rafters": [3, S]},
    "doors": [], "checkpoint": [3, S], "seal": False,
    "enemies": [e("boss_kiiro", 28, 9)],
    "props": [],
}

SPAWN_P = {'zd3_r1_cliffs': (3, S), 'zd3_r2_tower': (2, S), 'zd3_r3_shrine': (2, S),
           'zd3_r4_rafters': (2, S), 'zd3_r5_roost': (3, S)}
# Flyers spawn in the air: reachability only checks the ground villains.
FLYERS = ('batkhan', 'boss_kiiro')
check_rooms = {rid: dict(info, enemies=[x for x in info["enemies"] if x["type"] not in FLYERS],
                         waves=[dict(w, enemies=[x for x in w["enemies"] if x["type"] not in FLYERS]) for w in info.get("waves", [])])
               for rid, info in ROOMS.items()}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(check_rooms, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'belfry')
print(write_chapter(N, {
    "name": "Chapter III: The Yellow Mask",
    "start_room": "zd3_r1_cliffs", "seals_required": 4, "boss_name": "KIIRO",
    "intro": "THE YELLOW MASK - Batkhan hunt the belfry of Kiiro.",
}, ROOMS))
