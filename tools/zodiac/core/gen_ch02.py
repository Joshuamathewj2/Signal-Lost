"""Zodiac Shadows Chapter II "The Violet Mask" (Murasaki / Razorkhan, stone: Rabbit).
Writes levels/zodiac/ch02/*.txt and data/zodiac/chapters/ch02.json. Harder than Chapter I:
more Razorkhan per room, two waves in the middle rooms, a wider duel. Checked for
reachability (rise <= 2 tiles, gap <= 3) before writing.
    python tools/zodiac/core/gen_ch02.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 2
OUT = level_dir(N)
ROOMS, GRIDS = {}, {}
S = 17

# R1 BAMBOO GATE - first Razorkhan: learn the dash, then the recovery window.
r = Room(46)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 15, 14)
r.plat(14, 26, 12)
r.plat(28, 33, 14)
r.plat(32, 37, 16)
GRIDS['zd2_r1_bamboo'] = r
ROOMS['zd2_r1_bamboo'] = {
    "index": 1, "name": "Bamboo Gate", "grid_size": [46, 20],
    "intro": "BAMBOO GATE - Razorkhan cut in straight lines. Step aside, then strike while they recover.",
    "spawns": {"default": [3, S], "from_dojo": [43, S]},
    "doors": [door("to_dojo", 44, S, "zd2_r2_dojo", "from_bamboo", "Violet Dojo")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("razorkhan", 18, S), e("razorkhan", 23, 11), e("razorkhan", 30, 13), e("shadowkhan", 40, S)],
    "waves": [wave([e("razorkhan", 42, S), e("shadowkhan", 13, 13), e("razorkhan", 27, S)], when_alive=1, at=28)],
    "props": [],
}

# R2 VIOLET DOJO - an elite leads; two waves.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(6, 11, 16)
r.plat(10, 17, 14)
r.fill(23, 17, 26, 17)                  # sparring dais (1 tile), stand row 16
r.plat(28, 33, 16)
r.plat(31, 37, 14)
r.plat(35, 41, 12)
r.plat(43, 45, 16)
GRIDS['zd2_r2_dojo'] = r
ROOMS['zd2_r2_dojo'] = {
    "index": 2, "name": "Violet Dojo", "grid_size": [48, 20],
    "intro": "VIOLET DOJO - the elite turns aside blows struck on the same beat. Vary your rhythm.",
    "spawns": {"default": [2, S], "from_bamboo": [2, S], "from_garden": [45, S]},
    "doors": [door("to_bamboo", 0, S, "zd2_r1_bamboo", "from_dojo", "Bamboo Gate"),
              door("to_garden", 46, S, "zd2_r3_garden", "from_dojo", "Rabbit Garden")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("razorkhan", 13, S), e("razorkhan_elite", 24, 16), e("razorkhan", 34, 13), e("shadowkhan", 39, 11),
                e("shadowkhan", 44, S)],
    "waves": [wave([e("razorkhan", 45, S), e("razorkhan", 16, 13), e("shadowkhan", 8, 15)], when_alive=2, at=24),
              wave([e("razorkhan_elite", 30, S), e("razorkhan", 38, 11), e("shadowkhan", 5, S)], when_alive=1, at=55)],
    "props": [],
}

# R3 RABBIT GARDEN - the RABBIT stone sealed on the moon bridge, over two koi pools.
r = Room(44)
r.door_gap(-1)
r.door_gap(1)
r.pit(14, 16)
r.pit(27, 29)
r.plat(8, 13, 16)
r.plat(12, 17, 14)
r.plat(16, 27, 12)                      # moon bridge (one-way), stand row 11
r.plat(30, 35, 16)
GRIDS['zd2_r3_garden'] = r
ROOMS['zd2_r3_garden'] = {
    "index": 3, "name": "Rabbit Garden", "grid_size": [44, 20],
    "intro": "RABBIT GARDEN - a stone sleeps on the moon bridge. Full Flash to wake it - every Razorkhan will see you.",
    "spawns": {"default": [2, S], "from_dojo": [2, S], "from_hall": [41, S]},
    "doors": [door("to_dojo", 0, S, "zd2_r2_dojo", "from_garden", "Violet Dojo"),
              door("to_hall", 42, S, "zd2_r4_hall", "from_garden", "Hall of Fins")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("razorkhan", 10, 15), e("razorkhan", 20, 11), e("razorkhan_elite", 32, 15), e("shadowkhan", 38, S)],
    "waves": [wave([e("razorkhan", 40, S), e("razorkhan", 6, S), e("shadowkhan", 24, 11)], when_alive=1, at=30)],
    "props": [{"type": "talisman_seal", "pos": [22, 11], "stone": "rabbit"}],
}

# R4 HALL OF FINS - long hall, galleries on both sides reached by stepped ledges.
r = Room(48)
r.door_gap(-1)
r.door_gap(1)
r.plat(1, 8, 10)                        # left gallery (one-way), stand row 9
r.plat(6, 11, 12)
r.plat(10, 15, 14)
r.plat(14, 19, 16)
r.plat(18, 25, 14)
r.plat(28, 33, 16)
r.plat(32, 37, 14)
r.plat(36, 41, 12)
r.plat(39, 46, 10)                      # right gallery
GRIDS['zd2_r4_hall'] = r
ROOMS['zd2_r4_hall'] = {
    "index": 4, "name": "Hall of Fins", "grid_size": [48, 20],
    "intro": "HALL OF FINS - blades fly from the galleries. Keep moving; the violet mask waits beyond.",
    "spawns": {"default": [2, S], "from_garden": [2, S], "from_throne": [45, S]},
    "doors": [door("to_garden", 0, S, "zd2_r3_garden", "from_hall", "Rabbit Garden"),
              door("to_throne", 46, S, "zd2_r5_throne", "from_hall", "Violet Throne", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("razorkhan", 5, 9), e("razorkhan", 42, 9), e("razorkhan_elite", 22, 13), e("razorkhan", 15, S),
                e("shadowkhan", 34, 13)],
    "waves": [wave([e("razorkhan", 44, S), e("razorkhan", 4, S), e("shadowkhan", 20, S)], when_alive=2, at=26),
              wave([e("razorkhan_elite", 41, 9), e("razorkhan", 6, 9), e("razorkhan", 30, S)], when_alive=1, at=55)],
    "props": [],
}

# R5 VIOLET THRONE - the duel: long flat floor for the storms, two low perches.
r = Room(44, 16)
r.door_gap(-1)
r.plat(7, 11, 12)
r.plat(32, 36, 12)
GRIDS['zd2_r5_throne'] = r
ROOMS['zd2_r5_throne'] = {
    "index": 5, "name": "Violet Throne", "grid_size": [44, 16], "boss": True,
    "boss_title": "MURASAKI, RAZORKHAN PRIME", "boss_id": "murasaki",
    "intro": "VIOLET THRONE - his storms end in a stumble. And light blinds him.",
    "spawns": {"default": [3, 13], "from_hall": [3, 13]},
    "doors": [], "checkpoint": [3, 13], "seal": False,
    "enemies": [e("boss_murasaki", 30, 13)],
    "props": [],
}

SPAWN_P = {'zd2_r1_bamboo': (3, S), 'zd2_r2_dojo': (2, S), 'zd2_r3_garden': (2, S),
           'zd2_r4_hall': (2, S), 'zd2_r5_throne': (3, 13)}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(ROOMS, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'dojo')
print(write_chapter(N, {
    "name": "Chapter II: The Violet Mask",
    "start_room": "zd2_r1_bamboo", "seals_required": 4, "boss_name": "MURASAKI",
    "intro": "THE VIOLET MASK - Razorkhan guard Murasaki's dojo.",
}, ROOMS))
