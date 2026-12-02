"""Zodiac Shadows Chapter IX "The Mantis Tribe" (Aka / Mantiskhan, stone: Dragon).
Writes levels/zodiac/ch09/*.txt and data/zodiac/chapters/ch09.json. Mantiskhan hunt in
pairs - one in front, one behind - and snap a pincer when you stand between them. Checked for
reachability (rise <= 2 tiles, gap <= 3) before writing.
    python tools/zodiac/core/gen_ch09.py"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from roomkit import Room, door, e, wave, write_chapter, level_dir, check_chapter  # noqa: E402

N = 9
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
GRIDS['zd9_r1_forest'] = r
ROOMS['zd9_r1_forest'] = {
    "index": 1, "name": "Crimson Forest", "grid_size": [46, 20],
    "intro": "CRIMSON FOREST - Mantiskhan hunt in pairs. When one shows itself, the other is behind you.",
    "spawns": {"default": [3, S], "from_torii": [43, S]},
    "doors": [door("to_torii", 44, S, "zd9_r2_torii", "from_forest", "Thousand Torii")],
    "checkpoint": [3, S], "seal": True,
    "enemies": [e("mantiskhan", 18, S), e("mantiskhan", 23, 11), e("mantiskhan", 30, 13), e("shadowkhan", 40, S)],
    "waves": [wave([e("mantiskhan", 42, S), e("shadowkhan", 13, 13), e("mantiskhan", 27, S)], when_alive=1, at=28)],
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
GRIDS['zd9_r2_torii'] = r
ROOMS['zd9_r2_torii'] = {
    "index": 2, "name": "Thousand Torii", "grid_size": [48, 20],
    "intro": "THOUSAND TORII - never stand between two of them. Take one down before they close.",
    "spawns": {"default": [2, S], "from_forest": [2, S], "from_shrine": [45, S]},
    "doors": [door("to_forest", 0, S, "zd9_r1_forest", "from_torii", "Crimson Forest"),
              door("to_shrine", 46, S, "zd9_r3_shrine", "from_torii", "Dragon Shrine")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("mantiskhan", 13, S), e("mantiskhan_spitter", 24, 16), e("mantiskhan", 34, 13), e("shadowkhan", 39, 11),
                e("shadowkhan", 44, S)],
    "waves": [wave([e("mantiskhan", 45, S), e("mantiskhan", 16, 13), e("shadowkhan", 8, 15)], when_alive=2, at=24),
              wave([e("mantiskhan_spitter", 30, S), e("mantiskhan", 38, 11), e("shadowkhan", 5, S)], when_alive=1, at=55)],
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
GRIDS['zd9_r3_shrine'] = r
ROOMS['zd9_r3_shrine'] = {
    "index": 3, "name": "Dragon Shrine", "grid_size": [44, 20],
    "intro": "DRAGON SHRINE - the DRAGON stone sleeps on the bridge. Fire is light: so is waking it.",
    "spawns": {"default": [2, S], "from_torii": [2, S], "from_hive": [41, S]},
    "doors": [door("to_torii", 0, S, "zd9_r2_torii", "from_shrine", "Thousand Torii"),
              door("to_hive", 42, S, "zd9_r4_hive", "from_shrine", "The Hive")],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("mantiskhan", 10, 15), e("mantiskhan", 20, 11), e("mantiskhan_spitter", 32, 15), e("shadowkhan", 38, S)],
    "waves": [wave([e("mantiskhan", 40, S), e("mantiskhan", 6, S), e("shadowkhan", 24, 11)], when_alive=1, at=30)],
    "props": [{"type": "talisman_seal", "pos": [22, 11], "stone": "dragon"}],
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
GRIDS['zd9_r4_hive'] = r
ROOMS['zd9_r4_hive'] = {
    "index": 4, "name": "The Hive", "grid_size": [48, 20],
    "intro": "THE HIVE - spitters on the galleries, blades below. The Queen is near.",
    "spawns": {"default": [2, S], "from_shrine": [2, S], "from_court": [45, S]},
    "doors": [door("to_shrine", 0, S, "zd9_r3_shrine", "from_hive", "Dragon Shrine"),
              door("to_court", 46, S, "zd9_r5_court", "from_hive", "Queen's Court", seals=4)],
    "checkpoint": [2, S], "seal": True,
    "enemies": [e("mantiskhan", 5, 9), e("mantiskhan", 42, 9), e("mantiskhan_spitter", 22, 13), e("mantiskhan", 15, S),
                e("shadowkhan", 34, 13)],
    "waves": [wave([e("mantiskhan", 44, S), e("mantiskhan", 4, S), e("shadowkhan", 20, S)], when_alive=2, at=26),
              wave([e("mantiskhan_spitter", 41, 9), e("mantiskhan", 6, 9), e("mantiskhan", 30, S)], when_alive=1, at=55)],
    "props": [],
}

# R5 VIOLET THRONE - the duel: long flat floor for the storms, two low perches.
r = Room(44, 16)
r.door_gap(-1)
r.plat(7, 11, 12)
r.plat(32, 36, 12)
GRIDS['zd9_r5_court'] = r
ROOMS['zd9_r5_court'] = {
    "index": 5, "name": "Queen's Court", "grid_size": [44, 16], "boss": True,
    "boss_title": "AKA, THE MANTISKHAN QUEEN", "boss_id": "aka",
    "intro": "QUEEN'S COURT - she never fights alone. Kill her blade and she calls another.",
    "spawns": {"default": [3, 13], "from_hive": [3, 13]},
    "doors": [], "checkpoint": [3, 13], "seal": False,
    "enemies": [e("boss_aka", 30, 13)],
    "props": [],
}

SPAWN_P = {'zd9_r1_forest': (3, S), 'zd9_r2_torii': (2, S), 'zd9_r3_shrine': (2, S),
           'zd9_r4_hive': (2, S), 'zd9_r5_court': (3, 13)}
for rid, room in GRIDS.items():
    room.g[SPAWN_P[rid][1]][SPAWN_P[rid][0]] = 'P'
check_chapter(ROOMS, GRIDS)
for rid, room in GRIDS.items():
    room.write(OUT, rid, ROOMS[rid]["name"], SPAWN_P[rid], 'crimson_forest')
print(write_chapter(N, {
    "name": "Chapter IX: The Mantis Tribe",
    "start_room": "zd9_r1_forest", "seals_required": 4, "boss_name": "AKA",
    "intro": "THE MANTIS TRIBE - Mantiskhan pairs stalk Aka's crimson forest.",
}, ROOMS))
