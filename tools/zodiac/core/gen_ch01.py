"""Zodiac Shadows Chapter I "The Crimson Oni" (vertical slice): ASCII rooms in
levels/zodiac/ch01/ and data/zodiac/chapters/ch01.json (schema: docs/CONTRACTS.md §4).
Platforms climb in 2-tile steps (the hero rises <= 2 tiles per jump); every room is
checked for reachability before anything is written.
    python tools/zodiac/core/gen_ch01.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 1
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17  # stand row of a 20-high room

# R1 TORII GATE - first contact: a pack of three, then three more. Teaches stones + Full Flash.
r = Room(44)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 30, 12)
r.plat(32, 37, 14)
r.plat(36, 41, 16)
GRIDS['zd1_r1_torii'] = r
ROOMS['zd1_r1_torii'] = {
    "index": 1, "name": "Torii Gate", "grid_size": [44, 20],
    "intro": "TORII GATE - the shadows move in packs. [1] OX makes your stars pierce. Hold Pulse PAST full charge for a FULL FLASH.",
    "spawns": {"default": [3, S], "from_hall": [41, S]},
    "doors": [door("to_hall", 42, S, "zd1_r2_lanterns", "from_torii", "Lantern Hall")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("shadowkhan", 20, S), e("shadowkhan", 26, 11), e("shadowkhan", 33, S)],
    "waves": [wave([e("shadowkhan", 40, S), e("shadowkhan", 34, 13), e("shadowkhan", 12, 13)], when_alive=1, at=30)],
    "props": [],
}

# R2 LANTERN HALL - ROOSTER sealed on the high shelf. Elite leads the pack.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 16, 14)
r.plat(15, 21, 12)
r.plat(20, 38, 10)                      # the high shelf (one-way), stand row 9
r.plat(41, 45, 16)
GRIDS['zd1_r2_lanterns'] = r
ROOMS['zd1_r2_lanterns'] = {
    "index": 2, "name": "Lantern Hall", "grid_size": [48, 20],
    "intro": "LANTERN HALL - something glimmers on the high shelf. Only a Full Flash can break a talisman's seal.",
    "spawns": {"default": [2, S], "from_torii": [2, S], "from_court": [45, S]},
    "doors": [door("to_torii", 0, S, "zd1_r1_torii", "from_hall", "Torii Gate"),
              door("to_court", 46, S, "zd1_r3_court", "from_hall", "Bell Courtyard")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("shadowkhan", 18, S), e("shadowkhan", 13, 13), e("shadowkhan_elite", 33, 9),
                e("shadowkhan", 43, 15)],
    "waves": [wave([e("shadowkhan", 44, S), e("shadowkhan", 18, 11), e("shadowkhan", 8, 15)], when_alive=1, at=35)],
    "props": [{"type": "talisman_seal", "pos": [36, 9], "stone": "rooster"}],
}

# R3 BELL COURTYARD - reinforcements on a timer: keep moving.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.fill(17, 17, 21, 17)                  # bell dais (1 tile), stand row 16
r.plat(5, 10, 16)
r.plat(9, 14, 14)
r.plat(22, 27, 16)
r.plat(25, 30, 14)
r.plat(29, 35, 12)
r.plat(38, 43, 14)
r.plat(41, 45, 16)
GRIDS['zd1_r3_court'] = r
ROOMS['zd1_r3_court'] = {
    "index": 3, "name": "Bell Courtyard", "grid_size": [48, 20],
    "intro": "BELL COURTYARD - more keep coming. Do not stand in your own light.",
    "spawns": {"default": [2, S], "from_hall": [2, S], "from_mirrors": [45, S]},
    "doors": [door("to_hall", 0, S, "zd1_r2_lanterns", "from_court", "Lantern Hall"),
              door("to_mirrors", 46, S, "zd1_r4_mirrors", "from_court", "Shrine of Mirrors")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("shadowkhan", 12, 13), e("shadowkhan", 19, 16), e("shadowkhan", 27, 13),
                e("shadowkhan_elite", 32, 11), e("shadowkhan", 41, S)],
    "waves": [wave([e("shadowkhan", 44, S), e("shadowkhan", 40, 13), e("shadowkhan", 4, S)], when_alive=2, at=22),
              wave([e("shadowkhan_elite", 23, S), e("shadowkhan", 27, 13), e("shadowkhan", 8, 15)], when_alive=1, at=50)],
    "props": [],
}

# R4 SHRINE OF MIRRORS - SNAKE sealed on the altar; two elites guard it. The way on is above the altar.
r = Room(46)
r.door_gap(-1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 26, 12)
r.plat(28, 33, 14)
r.fill(35, 17, 37, 17)                  # altar step (1 tile), stand row 16
r.fill(38, 16, 44, 17)                  # altar, stand row 15
r.door_gap(1, rows=3, top=13)           # opening above the altar (rows 13-15)
GRIDS['zd1_r4_mirrors'] = r
ROOMS['zd1_r4_mirrors'] = {
    "index": 4, "name": "Shrine of Mirrors", "grid_size": [46, 20],
    "intro": "SHRINE OF MIRRORS - a second stone sleeps on the altar. Flash with the room clear, or flash and fight.",
    "spawns": {"default": [2, S], "from_court": [2, S], "from_sanctum": [42, 15]},
    "doors": [door("to_court", 0, S, "zd1_r3_court", "from_mirrors", "Bell Courtyard"),
              door("to_sanctum", 44, 15, "zd1_r5_sanctum", "from_mirrors", "Oni Sanctum", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("shadowkhan", 14, S), e("shadowkhan_elite", 12, 13), e("shadowkhan", 22, 11),
                e("shadowkhan_elite", 30, 13), e("shadowkhan", 40, 15)],
    "waves": [wave([e("shadowkhan", 5, S), e("shadowkhan", 8, 15), e("shadowkhan", 30, S),
                    e("shadowkhan", 36, 16)], when_alive=1, at=40)],
    "props": [{"type": "talisman_seal", "pos": [41, 15], "stone": "snake"}],
}

# R5 ONI SANCTUM - the duel. Flat floor, two low perches.
r = Room(40, 16)
r.door_gap(-1)
r.plat(6, 10, 12)
r.plat(29, 33, 12)
GRIDS['zd1_r5_sanctum'] = r
ROOMS['zd1_r5_sanctum'] = {
    "index": 5, "name": "Oni Sanctum", "grid_size": [40, 16], "boss": True,
    "boss_title": "RAIRAKKU, THE CRIMSON ONI", "boss_id": "rairakku",
    "intro": "ONI SANCTUM - only the real Rairakku's eyes catch the light.",
    "spawns": {"default": [3, 13], "from_mirrors": [3, 13]},
    "doors": [], "checkpoint": [3, 13], "seal": False,
    "enemies": [e("boss_rairakku", 26, 13)],
    "props": [],
}

SPAWN_P = {'zd1_r1_torii': (3, S), 'zd1_r2_lanterns': (2, S), 'zd1_r3_court': (2, S),
           'zd1_r4_mirrors': (2, S), 'zd1_r5_sanctum': (3, 13)}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(ROOMS, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'temple')
print(write_chapter(N, {
    "name": "Chapter I: The Crimson Oni",
    "start_room": "zd1_r1_torii", "seals_required": 4, "boss_name": "RAIRAKKU",
    "intro": "THE CRIMSON ONI - Rairakku's shadows guard the first mask.",
}, ROOMS))
