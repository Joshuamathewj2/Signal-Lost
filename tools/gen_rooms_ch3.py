"""Generator for Chapter III "Cathedral of Silence": ASCII rooms (existing legend),
data/chapter3.json (doors, spawns, villains, gimmick props) and rooms/Ch3_*.tscn.
Hero limits used: rise <= 2 tiles per jump, gap <= 3 tiles.
Gimmicks (bells, ghost / resonant platforms, lung vents, dead zones, shrines,
caches) are props in the JSON, not ASCII glyphs, so the legend stays untouched.
Re-run after edits:  python tools/gen_rooms_ch3.py"""
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, 'levels', 'rooms')
os.makedirs(OUT, exist_ok=True)


class Room:
    def __init__(self, w, h):
        self.w, self.h = w, h
        self.g = [['.'] * w for _ in range(h)]
        for x in range(w):
            self.g[0][x] = '#'
            self.g[h - 1][x] = '#'
        for y in range(h):
            self.g[y][0] = '#'
            self.g[y][w - 1] = '#'

    def fill(self, x0, y0, x1, y1, ch='#'):
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                self.g[y][x] = ch

    def plat(self, x0, x1, y):  # one-way platform row y (stand row y-1)
        self.fill(x0, y, x1, y, '=')

    def put(self, x, y, ch):
        self.g[y][x] = ch

    def write(self, name, headers):
        lines = [';%s=%s' % (k, v) for k, v in headers] + [''.join(r) for r in self.g]
        with open(os.path.join(OUT, name), 'w', newline='\n') as f:
            f.write('\n'.join(lines) + '\n')
        print(name)
        print('\n'.join(lines[len(headers):]))
        print()


def door(name, rect, room, spawn, label, seals=0):
    d = {"name": name, "trigger_rect": rect, "target_room": room, "target_spawn": spawn, "label": label}
    if seals:
        d["requires_seals"] = seals
    return d


ROOMS = {}

# R1 THE NAVE 48x20 - Dead Frequency: the middle of the nave jams Normal/Scream pulses.
r = Room(48, 20)
r.fill(1, 18, 46, 18)                      # nave floor, stand 17
r.fill(15, 18, 17, 18, '.')                # collapsed floor (1 deep onto the bedrock)
r.fill(30, 18, 32, 18, '.')
r.plat(20, 24, 16)                         # stand 15
r.plat(26, 30, 14)                         # stand 13
r.plat(32, 36, 12)                         # stand 11
r.fill(38, 10, 46, 11)                     # east gallery, stand 9
r.fill(47, 16, 47, 17, '.')                # east lower door -> Foundry
r.fill(47, 8, 47, 9, '.')                  # east upper door -> False Corridor
r.put(3, 17, 'P')
r.write('ch3_room_01_nave.txt', [('name', 'C3 Nave'), ('room', 'C3R1'), ('seed', '3101'), ('theme', 'cathedral')])
ROOMS['ch3_room_01_nave'] = {
    "name": "Nave of the Dead Frequency", "file": "ch3_room_01_nave", "scene": "Ch3_Room_01_Nave",
    "grid_size": [48, 20],
    "spawns": {"default": [3, 17], "from_foundry": [45, 17], "from_corridor": [44, 9]},
    "doors": [door("to_foundry", [46, 15, 2, 3], "ch3_room_02_foundry", "from_nave", "Bell Foundry"),
              door("to_corridor", [46, 7, 2, 3], "ch3_room_03_corridor", "from_nave", "False Corridor")],
    "checkpoint": [3, 17], "seal": True,
    "intro": "THE NAVE - the dead frequency jams loud pulses. Whisper, and listen.",
    "enemies": [{"type": "echo_phantom", "position": [26, 17]}, {"type": "cantor", "position": [34, 11]},
                {"type": "speedster", "position": [42, 9]}],
    "props": [
        {"type": "dead_zone", "rect": [12, 3, 24, 15], "max_tier": 0},
        {"type": "shrine", "pos": [6, 17]},
        {"type": "echo_cache", "pos": [31, 18], "id": "c1"},
        {"type": "power_cache", "pos": [16, 18], "power": "shield"},   # v4: in the collapsed floor
    ],
}

# R2 BELL FOUNDRY 44x22 - ring all three bells inside 6 s to open the alcove gate.
r = Room(44, 22)
r.fill(1, 20, 42, 20)                      # foundry floor, stand 19
r.plat(6, 10, 18)                          # stand 17
r.plat(12, 16, 16)                         # stand 15
r.plat(18, 22, 14)                         # stand 13
r.plat(24, 28, 12)                         # stand 11
r.plat(30, 34, 10)                         # stand 9
r.fill(36, 8, 42, 9)                       # east ledge, stand 7
r.fill(36, 10, 36, 16)                     # alcove wall (the gate prop closes rows 17-19)
r.fill(0, 18, 0, 19, '.')                  # west door -> Nave
r.fill(43, 6, 43, 7, '.')                  # east upper door -> Lung
r.put(4, 19, 'P')
r.write('ch3_room_02_foundry.txt', [('name', 'C3 Bell Foundry'), ('room', 'C3R2'), ('seed', '3202'), ('theme', 'cathedral')])
ROOMS['ch3_room_02_foundry'] = {
    "name": "The Bell Foundry", "file": "ch3_room_02_foundry", "scene": "Ch3_Room_02_Foundry",
    "grid_size": [44, 22],
    "spawns": {"default": [3, 19], "from_nave": [2, 19], "from_lung": [41, 7]},
    "doors": [door("to_nave", [0, 17, 2, 3], "ch3_room_01_nave", "from_foundry", "Nave"),
              door("to_lung", [42, 5, 2, 3], "ch3_room_04_lung", "from_foundry", "The Lung")],
    "checkpoint": [3, 19], "seal": True,
    "intro": "THE BELL FOUNDRY - strike the bells or sing to them. Three in one breath open the gate.",
    "enemies": [{"type": "seismic_monk", "position": [14, 19]}, {"type": "bell_warden", "position": [26, 19]},
                {"type": "cantor", "position": [32, 9]}, {"type": "sumo", "position": [20, 19]}],
    "props": [
        {"type": "bell", "pos": [8, 14], "group": "foundry"},
        {"type": "bell", "pos": [20, 10], "group": "foundry"},
        {"type": "bell", "pos": [32, 6], "group": "foundry"},
        {"type": "bell_gate", "rect": [36, 17, 1, 3], "group": "foundry", "bells": 3, "window": 6.0},
        {"type": "weapon_cache", "pos": [40, 19], "weapon": "kusarigama"},
        {"type": "echo_cache", "pos": [41, 7], "id": "c2"},
        {"type": "power_cache", "pos": [37, 7], "power": "armour"},     # v4: above the bell gate
    ],
}

# R3 FALSE CORRIDOR 26x30 - ghost platforms echo a straight climb that is not there.
r = Room(26, 30)
r.fill(1, 28, 24, 28)                      # floor, stand 27
left = True
for y in range(26, 7, -2):                 # real zig-zag: L26 R24 ... L10 R8
    if left:
        r.plat(3, 11, y)
    else:
        r.plat(13, 19, y)
    left = not left
r.fill(21, 6, 24, 6)                       # exit ledge, stand 5 (from R8: gap 1, rise 2)
r.fill(0, 26, 0, 27, '.')                  # west door -> Nave
r.fill(25, 4, 25, 5, '.')                  # east top door -> Bridge
r.put(4, 27, 'P')
r.write('ch3_room_03_corridor.txt', [('name', 'C3 False Corridor'), ('room', 'C3R3'), ('seed', '3303'), ('theme', 'cathedral')])
ROOMS['ch3_room_03_corridor'] = {
    "name": "The False Corridor", "file": "ch3_room_03_corridor", "scene": "Ch3_Room_03_Corridor",
    "grid_size": [26, 30],
    "spawns": {"default": [3, 27], "from_nave": [2, 27], "from_bridge": [22, 5]},
    "doors": [door("to_nave", [0, 25, 2, 3], "ch3_room_01_nave", "from_corridor", "Nave"),
              door("to_bridge", [24, 3, 2, 3], "ch3_room_05_bridge", "from_corridor", "Resonance Bridge")],
    "checkpoint": [3, 27], "seal": True,
    "intro": "THE FALSE CORRIDOR - some ledges are only echoes. Pulse twice, from two places.",
    "enemies": [{"type": "echo_phantom", "position": [14, 27]}, {"type": "cantor", "position": [16, 15]},
                {"type": "cantor", "position": [6, 9]}, {"type": "blade", "position": [7, 21]}],
    "props": [
        {"type": "ghost_platform", "from": [21, 22], "len": 4},
        {"type": "ghost_platform", "from": [21, 18], "len": 4},
        {"type": "ghost_platform", "from": [21, 14], "len": 4},
        {"type": "ghost_platform", "from": [21, 10], "len": 4},
        {"type": "ghost_platform", "from": [3, 6], "len": 9},
        {"type": "ghost_platform", "from": [8, 16], "len": 4},
        {"type": "echo_cache", "pos": [3, 9], "id": "c3"},
    ],
}

# R4 THE LUNG 48x20 - two vents breathe across the floor lane: inhale hushes, exhale blasts.
r = Room(48, 20)
r.fill(1, 18, 46, 18)                      # floor, stand 17
r.fill(1, 8, 6, 9)                         # west gallery, stand 7 (from the Foundry)
r.plat(8, 11, 16)                          # ladder: stand 15
r.plat(3, 6, 14)                           # stand 13
r.plat(8, 11, 12)                          # stand 11
r.plat(8, 11, 10)                          # stand 9 -> gallery stand 7
r.plat(20, 24, 13)                         # shelter above the lane, stand 12
r.plat(36, 40, 13)                         # shelter, stand 12
r.fill(0, 6, 0, 7, '.')                    # west upper door -> Foundry
r.fill(47, 16, 47, 17, '.')                # east lower door -> Bridge
r.put(3, 7, 'P')
r.write('ch3_room_04_lung.txt', [('name', 'C3 The Lung'), ('room', 'C3R4'), ('seed', '3404'), ('theme', 'cathedral')])
ROOMS['ch3_room_04_lung'] = {
    "name": "The Lung", "file": "ch3_room_04_lung", "scene": "Ch3_Room_04_Lung",
    "grid_size": [48, 20],
    "spawns": {"default": [3, 7], "from_foundry": [2, 7], "from_bridge": [45, 17]},
    "doors": [door("to_foundry", [0, 5, 2, 3], "ch3_room_02_foundry", "from_lung", "Bell Foundry"),
              door("to_bridge", [46, 15, 2, 3], "ch3_room_05_bridge", "from_lung", "Resonance Bridge")],
    "checkpoint": [3, 7], "seal": True,
    "intro": "THE LUNG - move while it inhales (silence). Climb when it exhales.",
    "enemies": [{"type": "silent_executioner", "position": [28, 17]}, {"type": "acoustic_hunter", "position": [41, 17]},
                {"type": "echo_phantom", "position": [16, 17]}, {"type": "electro", "position": [33, 17]}],
    "props": [
        {"type": "lung_vent", "pos": [13, 17], "dir": 1, "length": 15, "period": 6.0, "offset": 0.0},
        {"type": "lung_vent", "pos": [45, 17], "dir": -1, "length": 12, "period": 6.0, "offset": 3.0},
        {"type": "weapon_cache", "pos": [38, 12], "weapon": "war_fan"},
        {"type": "echo_cache", "pos": [22, 12], "id": "c4"},
        {"type": "power_cache", "pos": [4, 13], "power": "colossus"},   # v4: off the west ladder
    ],
}

# R5 RESONANCE BRIDGE 48x22 - the bridge only exists while it rings.
r = Room(48, 22)
r.fill(1, 14, 12, 20)                      # west bank, stand 13
r.fill(36, 14, 46, 20)                     # east bank, stand 13
for y in (19, 17, 15):                     # chasm ladders (chasm floor = bedrock, stand 20)
    r.plat(13, 15, y)
    r.plat(33, 35, y)
r.fill(1, 4, 6, 4)                         # north-west ledge (from the False Corridor), stand 3
r.plat(8, 11, 6)                           # stand 5
r.plat(2, 5, 8)                            # stand 7
r.plat(8, 11, 10)                          # stand 9
r.plat(2, 5, 12)                           # stand 11 -> bank stand 13
r.fill(0, 2, 0, 3, '.')                    # west top door -> False Corridor
r.fill(0, 12, 0, 13, '.')                  # west door -> Lung
r.fill(47, 12, 47, 13, '.')                # east door -> Sanctum (5 seals)
r.put(4, 13, 'P')
r.write('ch3_room_05_bridge.txt', [('name', 'C3 Resonance Bridge'), ('room', 'C3R5'), ('seed', '3505'), ('theme', 'cathedral')])
ROOMS['ch3_room_05_bridge'] = {
    "name": "The Resonance Bridge", "file": "ch3_room_05_bridge", "scene": "Ch3_Room_05_Bridge",
    "grid_size": [48, 22],
    "spawns": {"default": [4, 13], "from_lung": [2, 13], "from_corridor": [3, 3], "from_sanctum": [44, 13]},
    "doors": [door("to_corridor", [0, 1, 2, 3], "ch3_room_03_corridor", "from_bridge", "False Corridor"),
              door("to_lung", [0, 11, 2, 3], "ch3_room_04_lung", "from_bridge", "The Lung"),
              door("to_sanctum", [46, 11, 2, 3], "ch3_room_06_sanctum", "from_bridge", "Sanctum (5 seals)", 5)],
    "checkpoint": [4, 13], "seal": True,
    "intro": "THE RESONANCE BRIDGE - pulse to make it sing. It holds while it rings.",
    "enemies": [{"type": "bell_warden", "position": [40, 13]}, {"type": "cantor", "position": [45, 13]},
                {"type": "echo_phantom", "position": [24, 20]}, {"type": "sumo", "position": [38, 13]},
                {"type": "blade", "position": [44, 13]}],
    "props": [
        {"type": "resonant_platform", "from": [15, 14], "len": 4},
        {"type": "resonant_platform", "from": [21, 14], "len": 4},
        {"type": "resonant_platform", "from": [27, 14], "len": 4},
        {"type": "resonant_platform", "from": [33, 14], "len": 3},
        {"type": "shrine", "pos": [8, 13]},
        {"type": "weapon_cache", "pos": [42, 13], "weapon": "odachi"},
        {"type": "echo_cache", "pos": [18, 20], "id": "c5"},
        {"type": "power_cache", "pos": [30, 20], "power": "blaster"},   # v4: bottom of the chasm
    ],
}

# R6 ANECHOIC SANCTUM 48x22 - v4: the Last Listener (the Curator was only its keeper).
r = Room(48, 22)
r.fill(1, 20, 46, 20)                      # sanctum floor, stand 19
r.plat(8, 17, 18)                          # stand 17
r.plat(30, 39, 18)                         # stand 17
r.plat(20, 27, 16)                         # stand 15
r.fill(0, 18, 0, 19, '.')                  # west door -> Bridge
r.put(4, 19, 'P')
r.write('ch3_room_06_sanctum.txt', [('name', 'C3 Anechoic Sanctum'), ('room', 'C3R6'), ('seed', '3606'), ('theme', 'cathedral')])
ROOMS['ch3_room_06_sanctum'] = {
    "name": "The Anechoic Sanctum", "file": "ch3_room_06_sanctum", "scene": "Ch3_Room_06_Sanctum",
    "grid_size": [48, 22],
    "spawns": {"default": [4, 19], "from_bridge": [3, 19]},
    "doors": [door("to_bridge", [0, 17, 2, 3], "ch3_room_05_bridge", "from_sanctum", "Resonance Bridge")],
    "checkpoint": [4, 19], "seal": False, "boss": True, "boss_title": "THE LAST LISTENER",
    "intro": "THE ANECHOIC SANCTUM - something here has been listening all along",
    "enemies": [{"type": "boss_listener", "position": [34, 19]}],
    "props": [],
}

SCENE = """[gd_scene load_steps=3 format=3]

[ext_resource type="PackedScene" path="res://scenes/level/level_root.tscn" id="1_lr"]
[ext_resource type="Script" path="res://scripts/level/playground_room.gd" id="2_pr"]

[node name="{node}" instance=ExtResource("1_lr")]
script = ExtResource("2_pr")
level_path = "res://levels/rooms/{file}.txt"
room_id = "{rid}"
level_json_path = "res://data/chapter3.json"
"""

chapter = {"name": "Chapter III: Cathedral of Silence", "chapter": 3, "start_room": "ch3_room_01_nave",
           "seals_required": 5, "boss_name": "THE LAST LISTENER",
           "intro": "CHAPTER III - CATHEDRAL OF SILENCE\nBreak the five seals. Four reliquaries hide the old powers.\n"
                    "Something in the Sanctum is listening.",
           "rooms": {}}
for rid, info in ROOMS.items():
    info = dict(info)
    info["txt_file"] = "res://levels/rooms/%s.txt" % info.pop("file")
    scene = info.pop("scene")
    info["scene_file"] = "res://rooms/%s.tscn" % scene
    chapter["rooms"][rid] = info
    with open(os.path.join(ROOT, 'rooms', scene + '.tscn'), 'w', newline='\n') as f:
        f.write(SCENE.format(node=scene, file=info["txt_file"].split('/')[-1][:-4], rid=rid))

with open(os.path.join(ROOT, 'data', 'chapter3.json'), 'w', newline='\n') as f:
    json.dump(chapter, f, indent=1)
    f.write('\n')
print('wrote data/chapter3.json and rooms/Ch3_*.tscn')
