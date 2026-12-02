"""Generate the villain roster: data/enemies/<kind>.json + scenes/enemies/<kind>.tscn.

Every villain = enemy_base.tscn + ManifestVisual (data/manifests/<unit>.json art)
+ Fighter locomotion + StVillainAttack driven by the "attacks" list below.
Chapter II roster = VILLAINS; v3 applies the global difficulty pass + chains on
top of it (docs/v3/V3_ENEMIES_AI.md section 3). Chapter III "Choir" = CHOIR, built
from the passed Chapter II specs with their own art unit ("manifest" override),
HP / poise from the spec table and a red halo.
Re-run after tuning:  python tools/gen_villains.py
"""
import copy
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

LOCO_LIGHT = {"run_speed": 150.0, "sneak_speed": 60.0, "ground_accel": 1400.0, "ground_friction": 1800.0,
              "air_accel": 900.0, "gravity": 1800.0, "fall_gravity_mult": 1.35, "jump_cut_mult": 0.45,
              "max_fall_speed": 900.0, "coyote_time": 0.10, "jump_buffer": 0.10, "drop_through_time": 0.20}


def loco(**over):
    d = dict(LOCO_LIGHT)
    d.update(over)
    return d


VILLAINS = {
    "phantom": {
        "_doc": "Crimson duelist. Quick slash at close range, telegraphed dash-slash from mid range.",
        "class": "Phantom", "profile": "enemy_kenshi", "radius": 8, "height": 26,
        "weight_class": "light", "health": 3, "poise": 35, "bar_y": -40,
        "locomotion": loco(run_speed=165.0),
        "jump": {"can_jump": True, "jump_height": 84.0, "cooldown": 0.35, "max_gap": 96.0},
        "dash": {"speed": 420.0, "time": 0.22, "cooldown": 1.2, "telegraph": 0.0},
        "nav": {"stuck_time": 1.5, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["slash", "double_slash"], "telegraph": ["ready"]},
        "attacks": [
            {"name": "slash", "type": "lunge", "range": 40, "reach": 38, "telegraph": 0.40, "active": 0.12,
             "recovery": 0.40, "cooldown": 0.6, "weight": 3, "damage": 1, "poise": 20, "knockback": 160,
             "lunge_speed": 150, "anim_telegraph": "ready", "anim_strike": "slash"},
            {"name": "double_slash", "type": "spin", "range": 44, "reach": 42, "telegraph": 0.50, "active": 0.24,
             "recovery": 0.45, "cooldown": 2.0, "weight": 1, "hits": 2, "damage": 1, "poise": 15, "knockback": 120,
             "anim_telegraph": "ready", "anim_strike": "double_slash"},
            {"name": "dash_slash", "type": "dash", "range": 170, "min_range": 70, "telegraph": 0.45, "active": 0.22,
             "recovery": 0.55, "cooldown": 2.8, "weight": 2, "damage": 1, "poise": 25, "knockback": 220,
             "contact": 26, "anim_telegraph": "ready", "anim_strike": "dash"},
        ],
    },
    "warden": {
        "_doc": "Shield + spear jailer. Shield blocks frontal light hits (heavy / >=50 poise breaks through; strike from behind).",
        "class": "Warden", "profile": "enemy_kenshi", "radius": 10, "height": 32,
        "weight_class": "medium", "health": 5, "poise": 70, "bar_y": -48, "frontal_guard": True,
        "locomotion": loco(run_speed=110.0, sneak_speed=50.0),
        "jump": {"can_jump": True, "jump_height": 72.0, "cooldown": 0.5, "max_gap": 72.0},
        "dash": {"speed": 300.0, "time": 0.18, "cooldown": 2.0, "telegraph": 0.45},
        "nav": {"stuck_time": 1.8, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["thrust"], "telegraph": ["spear_ready"]},
        "attacks": [
            {"name": "thrust", "type": "lunge", "range": 60, "reach": 58, "telegraph": 0.50, "active": 0.14,
             "recovery": 0.45, "cooldown": 0.9, "weight": 3, "damage": 1, "poise": 25, "knockback": 200,
             "lunge_speed": 180, "anim_telegraph": "spear_ready", "anim_strike": "thrust"},
            {"name": "skewer", "type": "lunge", "range": 64, "reach": 60, "telegraph": 0.70, "active": 0.16,
             "recovery": 0.55, "cooldown": 3.0, "weight": 1, "damage": 2, "poise": 40, "knockback": 260,
             "lunge_speed": 260, "anim_telegraph": "spear_raise", "anim_strike": "thrust", "tell": "!"},
            {"name": "shield_bash", "type": "melee", "range": 30, "reach": 32, "telegraph": 0.35, "active": 0.12,
             "recovery": 0.40, "cooldown": 2.2, "weight": 2, "damage": 1, "poise": 45, "knockback": 340,
             "anim_telegraph": "idle", "anim_strike": "shield_bash"},
        ],
    },
    "executioner": {
        "_doc": "Hulking cleaver. Hyper-armored while attacking; slam shockwave also crushes nearby allies.",
        "class": "Executioner", "profile": "enemy_kenshi", "radius": 12, "height": 40,
        "weight_class": "heavy", "health": 8, "poise": 140, "bar_y": -60,
        "hyper_armor_states": ["Attack"],
        "locomotion": loco(run_speed=85.0, sneak_speed=40.0, ground_accel=900.0),
        "jump": {"can_jump": True, "jump_height": 60.0, "cooldown": 0.8, "max_gap": 64.0},
        "dash": {"speed": 260.0, "time": 0.2, "cooldown": 2.5, "telegraph": 0.5},
        "nav": {"stuck_time": 2.0, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["slam"], "telegraph": ["windup"], "evade": ["drag"]},
        "attacks": [
            {"name": "cleaver_slam", "type": "shockwave", "range": 62, "reach": 60, "telegraph": 0.75,
             "active": 0.18, "recovery": 0.75, "cooldown": 1.4, "weight": 3, "damage": 2, "poise": 55,
             "knockback": 300, "radius": 92, "shake": 0.45, "fx": "shockwave", "fx_y": 20,
             "anim_telegraph": "windup", "anim_strike": "slam"},
            {"name": "sweep", "type": "melee", "range": 76, "reach": 74, "telegraph": 0.60, "active": 0.16,
             "recovery": 0.60, "cooldown": 2.4, "weight": 2, "damage": 2, "poise": 45, "knockback": 320,
             "anim_telegraph": "windup", "anim_strike": "sweep"},
        ],
    },
    "iron_monk": {
        "_doc": "Flail monk. Spins the flail to hit both sides up close; lobs the flail ball at range.",
        "class": "IronMonk", "profile": "enemy_kenshi", "radius": 10, "height": 34,
        "weight_class": "medium", "health": 6, "poise": 90, "bar_y": -52,
        "locomotion": loco(run_speed=100.0, sneak_speed=45.0),
        "jump": {"can_jump": True, "jump_height": 70.0, "cooldown": 0.6, "max_gap": 72.0},
        "dash": {"speed": 280.0, "time": 0.2, "cooldown": 2.0, "telegraph": 0.45},
        "nav": {"stuck_time": 1.8, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["spin"], "telegraph": ["walk"]},
        "attacks": [
            {"name": "flail_spin", "type": "spin", "range": 58, "reach": 60, "telegraph": 0.55, "active": 0.80,
             "recovery": 0.50, "cooldown": 2.0, "weight": 3, "hits": 3, "damage": 1, "poise": 20, "knockback": 220,
             "anim_telegraph": "idle", "anim_strike": "spin", "tell": "!"},
            {"name": "chain_throw", "type": "projectile", "range": 260, "min_range": 70, "max_dy": 120,
             "telegraph": 0.60, "active": 0.20, "recovery": 0.60, "cooldown": 2.6, "weight": 2, "damage": 1,
             "poise": 35, "speed": 300, "gravity": 700, "projectile_anim": "flail_ball", "projectile_spin": 12.0,
             "anim_telegraph": "idle", "anim_strike": "chain_throw"},
        ],
    },
    "blood_archer": {
        "_doc": "Crimson bowman. Holds ~170 px, draws and looses arrows; hops away if crowded.",
        "class": "BloodArcher", "profile": "enemy_yumi", "radius": 8, "height": 28,
        "weight_class": "light", "health": 2, "poise": 30, "bar_y": -44, "keep_distance": 170,
        "locomotion": loco(run_speed=120.0),
        "jump": {"can_jump": True, "jump_height": 80.0, "cooldown": 0.4, "max_gap": 96.0},
        "dash": {"speed": 340.0, "time": 0.18, "cooldown": 1.6, "telegraph": 0.0},
        "nav": {"stuck_time": 1.5, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["release"], "telegraph": ["draw"]},
        "attacks": [
            {"name": "loose", "type": "projectile", "range": 360, "min_range": 60, "max_dy": 160,
             "telegraph": 0.65, "active": 0.15, "recovery": 0.45, "cooldown": 1.4, "weight": 3, "damage": 1,
             "poise": 20, "speed": 480, "projectile_anim": "arrow", "anim_telegraph": "draw", "anim_strike": "release"},
            {"name": "backstep", "type": "reposition", "range": 64, "telegraph": 0.15, "active": 0.3,
             "recovery": 0.2, "cooldown": 2.5, "weight": 4, "distance": 120, "tint": False,
             "anim_telegraph": "idle", "anim_strike": "walk"},
        ],
    },
    "archer": {
        "_doc": "Concealed sniper. Waits crouched, rolls away when rushed, mixes quick shots with a charged unblockable arrow.",
        "class": "Archer", "profile": "enemy_yumi", "radius": 8, "height": 26,
        "weight_class": "light", "health": 3, "poise": 35, "bar_y": -42, "keep_distance": 200,
        "locomotion": loco(run_speed=135.0),
        "jump": {"can_jump": True, "jump_height": 84.0, "cooldown": 0.35, "max_gap": 96.0},
        "dash": {"speed": 360.0, "time": 0.2, "cooldown": 1.4, "telegraph": 0.0},
        "nav": {"stuck_time": 1.5, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"idle": ["idle_concealed"], "attack": ["release"], "telegraph": ["draw"], "evade": ["roll"],
                     "hurt": ["hit_flash", "hit"], "stun": ["knockdown"]},
        "attacks": [
            {"name": "quick_shot", "type": "projectile", "range": 400, "min_range": 60, "max_dy": 180,
             "telegraph": 0.55, "active": 0.15, "recovery": 0.40, "cooldown": 1.2, "weight": 3, "damage": 1,
             "poise": 20, "speed": 520, "projectile_anim": "arrow", "anim_telegraph": "draw", "anim_strike": "release"},
            {"name": "charged_shot", "type": "projectile", "range": 420, "min_range": 120, "max_dy": 180,
             "telegraph": 1.00, "active": 0.15, "recovery": 0.60, "cooldown": 4.0, "weight": 1, "damage": 2,
             "poise": 50, "speed": 700, "projectile_anim": "arrow_charged", "anim_telegraph": "aim",
             "anim_strike": "release", "tell": "!"},
            {"name": "roll_away", "type": "reposition", "range": 70, "telegraph": 0.10, "active": 0.3,
             "recovery": 0.2, "cooldown": 2.2, "weight": 4, "distance": 128, "tint": False,
             "anim_telegraph": "alert", "anim_strike": "roll"},
        ],
    },
    "acoustic_hunter": {
        "_doc": "Blind tracker with acute hearing. Crawls toward sounds, answers with an arrow volley.",
        "class": "AcousticHunter", "profile": "enemy_hunter", "radius": 8, "height": 28,
        "weight_class": "medium", "health": 4, "poise": 50, "bar_y": -42, "keep_distance": 150,
        "locomotion": loco(run_speed=140.0, sneak_speed=70.0),
        "jump": {"can_jump": True, "jump_height": 84.0, "cooldown": 0.4, "max_gap": 96.0},
        "dash": {"speed": 360.0, "time": 0.2, "cooldown": 1.6, "telegraph": 0.4},
        "nav": {"stuck_time": 1.5, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"idle": ["crouch_idle"], "walk": ["crawl"], "attack": ["release"], "telegraph": ["aim"]},
        "attacks": [
            {"name": "volley", "type": "projectile", "range": 340, "min_range": 50, "max_dy": 160,
             "telegraph": 0.70, "active": 0.15, "recovery": 0.70, "cooldown": 2.2, "weight": 2, "count": 3,
             "spread": 22, "damage": 1, "poise": 20, "speed": 440, "projectile_anim": "arrow",
             "anim_telegraph": "aim", "anim_strike": "release", "tell": "!"},
            {"name": "snap_shot", "type": "projectile", "range": 300, "min_range": 50, "max_dy": 160,
             "telegraph": 0.45, "active": 0.15, "recovery": 0.40, "cooldown": 1.1, "weight": 3, "damage": 1,
             "poise": 20, "speed": 500, "projectile_anim": "arrow", "anim_telegraph": "aim", "anim_strike": "release"},
            {"name": "pounce", "type": "dash", "range": 56, "telegraph": 0.40, "active": 0.2, "recovery": 0.5,
             "cooldown": 2.0, "weight": 2, "damage": 1, "poise": 25, "knockback": 200, "contact": 24,
             "anim_telegraph": "alert", "anim_strike": "run"},
        ],
    },
}

# --- v3 difficulty pass (Chapter II + III) -------------------------------------

DIFFICULTY = {"health_add": 1, "poise_mult": 1.2, "cooldown_mult": 0.85}

# attack -> follow-up chained right after its active frames (telegraph x0.6, >= 0.3 s)
CHAINS = {
    "phantom": {"slash": "dash_slash"},
    "warden": {"shield_bash": "skewer"},
    "executioner": {"sweep": "cleaver_slam"},
    "iron_monk": {"flail_spin": "chain_throw"},  # the spec's "flail lob"
}

# NoiseType ids villains hear (PULSE 0, LAND 2, IMPACT 3, DECOY 7). The shared
# kenshi / yumi profiles hear nothing, so AcousticMemory needs these.
HEARS_CH2 = [0, 7]
HEARS_CHOIR = [0, 2, 3, 7]


def _attack(spec, name):
    for a in spec["attacks"]:
        if a["name"] == name:
            return a
    raise KeyError(name)


def difficulty_pass(kind, spec):
    out = copy.deepcopy(spec)
    out["health"] = spec["health"] + DIFFICULTY["health_add"]
    out["poise"] = round(spec["poise"] * DIFFICULTY["poise_mult"])
    for a in out["attacks"]:
        a["cooldown"] = round(a["cooldown"] * DIFFICULTY["cooldown_mult"], 3)
    for src, dst in CHAINS.get(kind, {}).items():
        _attack(out, dst)  # must exist
        _attack(out, src)["chain"] = dst
    out.setdefault("hears", list(HEARS_CH2))
    return out


PASSED = {kind: difficulty_pass(kind, spec) for kind, spec in VILLAINS.items()}


def choir(base, art, cls, doc, health, poise, attacks, **extra):
    """A Choir villain: a passed Chapter II spec, new numbers, new behaviour, red halo."""
    spec = copy.deepcopy(PASSED[base])
    spec.update({"_doc": doc, "class": cls, "manifest": art, "health": health, "poise": poise,
                 "halo": True, "hears": list(HEARS_CHOIR), "attacks": attacks})
    spec.update(extra)
    return spec


def _a(base, attack_name, **over):
    a = copy.deepcopy(_attack(PASSED[base], attack_name))
    a.pop("chain", None)
    a.update(over)
    return a


CHOIR = {
    "echo_phantom": choir(
        "phantom", "phantom", "EchoPhantom",
        "Choir duelist. Reads your dash: predicts the exit and dashes there (! 0.35 s). Slash chains into a dash.",
        5, 45, [
            _a("phantom", "slash", chain="dash_slash"),
            _a("phantom", "double_slash"),
            _a("phantom", "dash_slash"),
        ], counter_dash=True, weight_class="light"),
    "bell_warden": choir(
        "warden", "warden", "BellWarden",
        "Choir jailer. Frontal guard; a blocked blow rings the shield (reveals it, r 160). Bash chains into the skewer.",
        7, 95, [
            _a("warden", "thrust"),
            _a("warden", "skewer", tell="!"),
            _a("warden", "shield_bash", chain="skewer"),
        ], frontal_guard=True, shield_ring=True, weight_class="medium"),
    "cantor": choir(
        "archer", "archer", "Cantor",
        "Choir bowman. Arrows ricochet off walls once (white flash). 3-arrow chord volley, rolls away when rushed.",
        3, 35, [
            _a("archer", "quick_shot", name="snap_shot", ricochet=1),
            {"name": "chord_volley", "type": "projectile", "range": 400, "min_range": 70, "max_dy": 180,
             "telegraph": 0.80, "active": 0.15, "recovery": 0.60, "cooldown": round(3.0 * 0.85, 3), "weight": 2,
             "count": 3, "spread": 18, "damage": 1, "poise": 20, "speed": 480, "ricochet": 1,
             "projectile_anim": "arrow", "anim_telegraph": "aim", "anim_strike": "release", "tell": "!"},
            _a("archer", "roll_away"),
        ], weight_class="light"),
    "seismic_monk": choir(
        "iron_monk", "iron_monk", "SeismicMonk",
        "Choir flail monk. Feels land / dash / heavy / fault-line through the floor (same height, <= 420 px, through walls). Spin chains into the lob; ground pound shockwave.",
        7, 110, [
            _a("iron_monk", "flail_spin", chain="flail_lob"),
            _a("iron_monk", "chain_throw", name="flail_lob"),
            {"name": "ground_pound", "type": "shockwave", "range": 52, "reach": 48, "telegraph": 0.70,
             "active": 0.18, "recovery": 0.70, "cooldown": round(3.2 * 0.85, 3), "weight": 2, "damage": 2,
             "poise": 50, "knockback": 280, "radius": 104, "shake": 0.4, "fx": "crescent", "fx_y": 16,
             "anim_telegraph": "idle", "anim_strike": "chain_throw", "tell": "!"},
        ], seismic=True, weight_class="medium"),
    "silent_executioner": choir(
        "executioner", "executioner", "SilentExecutioner",
        "Choir headsman. Seismic, hyper-armoured; the cleaver slam makes no wind-up sound (visual tell only). Sweep chains into the slam.",
        10, 170, [
            _a("executioner", "cleaver_slam", silent=True),
            _a("executioner", "sweep", chain="cleaver_slam"),
        ], seismic=True, hyper_armor=True, weight_class="heavy"),
}

# --- v4 "Overdrive": the Great Listening's enforcers (Chapter III) ---------------
# Google Flow art (tools/gen_v4_atlas.py). Each one answers sound differently;
# docs/v4/V4_OVERDRIVE.md section 3. Numbers are above the Choir: Chapter III
# must out-press Chapter II.

OVERDRIVE = {
    "sumo": {
        "_doc": "Iron Mountain. Seismic + hyper-armoured. Stomp, a ground wave that runs along the floor (jump it), "
                "belly charge, slap chained into a body slam.",
        "class": "Sumo", "profile": "enemy_kenshi", "radius": 15, "height": 48,
        "weight_class": "heavy", "health": 12, "poise": 210, "bar_y": -82,
        "hyper_armor": True, "seismic": True, "halo": True, "hears": list(HEARS_CHOIR),
        "locomotion": loco(run_speed=82.0, sneak_speed=40.0, ground_accel=800.0),
        "jump": {"can_jump": True, "jump_height": 56.0, "cooldown": 0.9, "max_gap": 64.0},
        "dash": {"speed": 430.0, "time": 0.42, "cooldown": 2.6, "telegraph": 0.0},
        "nav": {"stuck_time": 2.0, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["stomp"], "telegraph": ["windup"], "hurt": ["hit"], "evade": ["charge"]},
        "attacks": [
            {"name": "stomp", "type": "shockwave", "range": 70, "reach": 62, "telegraph": 0.80, "active": 0.20,
             "recovery": 0.80, "cooldown": 2.0, "weight": 3, "damage": 2, "poise": 60, "knockback": 340,
             "radius": 112, "shake": 0.55, "fx": "shockwave", "fx_y": 22,
             "anim_telegraph": "stomp_raise", "anim_strike": "stomp"},
            {"name": "ground_wave", "type": "ground_wave", "range": 340, "min_range": 70, "max_dy": 40,
             "telegraph": 0.90, "active": 0.20, "recovery": 0.90, "cooldown": 3.2, "weight": 3, "damage": 2,
             "poise": 50, "knockback": 300, "wave_speed": 300, "wave_range": 460, "shake": 0.4,
             "anim_telegraph": "stomp_raise", "anim_strike": "stomp", "tell": "≋"},
            {"name": "belly_charge", "type": "dash", "range": 280, "min_range": 80, "max_dy": 40,
             "telegraph": 0.75, "active": 0.42, "recovery": 0.90, "cooldown": 3.0, "weight": 2, "damage": 2,
             "poise": 65, "knockback": 400, "contact": 30, "anim_telegraph": "windup", "anim_strike": "charge",
             "tell": "!"},
            {"name": "slap", "type": "lunge", "range": 58, "reach": 56, "telegraph": 0.50, "active": 0.14,
             "recovery": 0.50, "cooldown": 1.3, "weight": 2, "damage": 1, "poise": 35, "knockback": 260,
             "lunge_speed": 140, "anim_telegraph": "windup", "anim_strike": "slap", "chain": "body_slam"},
            {"name": "body_slam", "type": "shockwave", "range": 60, "reach": 56, "telegraph": 0.60, "active": 0.20,
             "recovery": 0.90, "cooldown": 3.0, "weight": 1, "damage": 2, "poise": 60, "knockback": 320,
             "radius": 86, "shake": 0.45, "fx": "dust", "fx_y": 10,
             "anim_telegraph": "grab", "anim_strike": "body_slam"},
        ],
    },
    "blade": {
        "_doc": "Twin Fang. Knife on each hand. Rhythm parry: a blow struck on the same beat as the last one is "
                "turned aside (⟂) and answered with the X-cut. Vary the timing, strike from behind or go heavy.",
        "class": "Blade", "profile": "enemy_kenshi", "radius": 8, "height": 26,
        "weight_class": "light", "health": 6, "poise": 55, "bar_y": -46,
        "rhythm_parry": True, "halo": True, "hears": list(HEARS_CHOIR),
        "locomotion": loco(run_speed=178.0),
        "jump": {"can_jump": True, "jump_height": 92.0, "cooldown": 0.3, "max_gap": 112.0},
        "dash": {"speed": 460.0, "time": 0.2, "cooldown": 1.0, "telegraph": 0.0},
        "nav": {"stuck_time": 1.4, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["l_slash"], "telegraph": ["ready"], "hurt": ["hit"], "stun": ["hit"],
                     "evade": ["roll"], "block": ["parry"]},
        "attacks": [
            {"name": "l_slash", "type": "lunge", "range": 42, "reach": 40, "telegraph": 0.36, "active": 0.12,
             "recovery": 0.30, "cooldown": 0.5, "weight": 3, "damage": 1, "poise": 18, "knockback": 150,
             "lunge_speed": 170, "anim_telegraph": "ready", "anim_strike": "l_slash", "chain": "r_slash"},
            {"name": "r_slash", "type": "lunge", "range": 42, "reach": 40, "telegraph": 0.34, "active": 0.12,
             "recovery": 0.36, "cooldown": 0.9, "weight": 1, "damage": 1, "poise": 18, "knockback": 170,
             "lunge_speed": 170, "anim_telegraph": "ready", "anim_strike": "r_slash"},
            {"name": "whirlwind", "type": "spin", "range": 46, "reach": 46, "telegraph": 0.50, "active": 0.50,
             "recovery": 0.45, "cooldown": 2.4, "weight": 2, "hits": 3, "damage": 1, "poise": 15,
             "knockback": 140, "anim_telegraph": "ready", "anim_strike": "spin", "tell": "!"},
            {"name": "x_cut", "type": "melee", "range": 46, "reach": 46, "telegraph": 0.40, "active": 0.14,
             "recovery": 0.50, "cooldown": 2.0, "weight": 1, "damage": 2, "poise": 45, "knockback": 260,
             "anim_telegraph": "parry", "anim_strike": "x_cut", "fx": "x_slash"},
            {"name": "knife_throw", "type": "projectile", "range": 300, "min_range": 90, "max_dy": 140,
             "telegraph": 0.45, "active": 0.15, "recovery": 0.40, "cooldown": 2.2, "weight": 2, "count": 2,
             "spread": 10, "damage": 1, "poise": 15, "speed": 520, "projectile_anim": "x_slash",
             "projectile_scale": 0.035, "projectile_spin": 14.0, "anim_telegraph": "ready", "anim_strike": "throw"},
        ],
    },
    "speedster": {
        "_doc": "Red Streak. Echo sprint: blurs to the loudest hero sound within 460 px (» + 3 red footfalls), "
                "counter-dashes your dash exit. Fast flurries; low HP. Stand still and it loses you.",
        "class": "Speedster", "profile": "enemy_kenshi", "radius": 8, "height": 26,
        "weight_class": "light", "health": 5, "poise": 40, "bar_y": -44,
        "echo_sprint": True, "counter_dash": True, "halo": True, "hears": list(HEARS_CHOIR),
        "locomotion": loco(run_speed=255.0, ground_accel=2200.0, ground_friction=2400.0),
        "jump": {"can_jump": True, "jump_height": 96.0, "cooldown": 0.25, "max_gap": 128.0},
        "dash": {"speed": 640.0, "time": 0.28, "cooldown": 0.9, "telegraph": 0.0},
        "nav": {"stuck_time": 1.2, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["knee"], "telegraph": ["ready"], "hurt": ["hit"], "evade": ["slide"]},
        "attacks": [
            {"name": "knee", "type": "lunge", "range": 40, "reach": 38, "telegraph": 0.32, "active": 0.12,
             "recovery": 0.32, "cooldown": 0.6, "weight": 3, "damage": 1, "poise": 20, "knockback": 180,
             "lunge_speed": 220, "anim_telegraph": "ready", "anim_strike": "knee"},
            {"name": "flurry", "type": "spin", "range": 38, "reach": 38, "telegraph": 0.40, "active": 0.48,
             "recovery": 0.40, "cooldown": 2.0, "weight": 2, "hits": 4, "damage": 1, "poise": 10,
             "knockback": 90, "anim_telegraph": "ready", "anim_strike": "flurry", "tell": "!"},
            {"name": "blur_dash", "type": "dash", "range": 320, "min_range": 70, "max_dy": 40,
             "telegraph": 0.40, "active": 0.28, "recovery": 0.45, "cooldown": 1.8, "weight": 3, "damage": 1,
             "poise": 25, "knockback": 220, "contact": 24, "fx": "burst", "fx_y": -12,
             "anim_telegraph": "ready", "anim_strike": "dash", "tell": "»", "chain": "spin_kick"},
            {"name": "spin_kick", "type": "melee", "range": 44, "reach": 44, "telegraph": 0.40, "active": 0.14,
             "recovery": 0.50, "cooldown": 2.2, "weight": 1, "damage": 1, "poise": 35, "knockback": 300,
             "anim_telegraph": "ready", "anim_strike": "spin_kick"},
        ],
    },
    "electro": {
        "_doc": "Storm Priest. Conductive: a hero pulse within 300 px charges it (ϟ) and its next attack is the "
                "overcharged discharge. Ball lightning at range, lightning pillars under the hero, staff slam.",
        "class": "Electro", "profile": "enemy_kenshi", "radius": 10, "height": 32,
        "weight_class": "medium", "health": 8, "poise": 90, "bar_y": -56, "keep_distance": 150,
        "conductive": True, "halo": True, "hears": list(HEARS_CHOIR),
        "locomotion": loco(run_speed=105.0, sneak_speed=50.0),
        "jump": {"can_jump": True, "jump_height": 72.0, "cooldown": 0.5, "max_gap": 80.0},
        "dash": {"speed": 340.0, "time": 0.2, "cooldown": 1.8, "telegraph": 0.4},
        "nav": {"stuck_time": 1.8, "launch_distance": 40.0, "home_teleport": True},
        "anim_map": {"attack": ["blast"], "telegraph": ["charge"], "hurt": ["hit"], "evade": ["teleport"],
                     "jump": ["hover"], "fall": ["hover"]},
        "attacks": [
            {"name": "ball_lightning", "type": "projectile", "range": 380, "min_range": 60, "max_dy": 180,
             "telegraph": 0.60, "active": 0.15, "recovery": 0.50, "cooldown": 1.6, "weight": 3, "damage": 1,
             "poise": 25, "speed": 330, "projectile_anim": "orb", "projectile_scale": 0.05,
             "anim_telegraph": "charge", "anim_strike": "blast"},
            {"name": "storm_pillars", "type": "pillars", "range": 420, "min_range": 40, "max_dy": 200,
             "telegraph": 0.70, "active": 0.30, "recovery": 0.70, "cooldown": 3.6, "weight": 2, "damage": 1,
             "count": 3, "spacing": 48, "delay": 0.85, "pillar_anim": "pillar",
             "anim_telegraph": "charge", "anim_strike": "chain", "tell": "ϟ"},
            {"name": "staff_slam", "type": "shockwave", "range": 52, "reach": 50, "telegraph": 0.55,
             "active": 0.18, "recovery": 0.60, "cooldown": 2.0, "weight": 2, "damage": 1, "poise": 40,
             "knockback": 260, "radius": 80, "shake": 0.3, "fx": "pillar", "fx_y": 14,
             "anim_telegraph": "charge", "anim_strike": "slam"},
            {"name": "discharge", "type": "shockwave", "range": 120, "reach": 60, "telegraph": 0.75,
             "active": 0.25, "recovery": 0.90, "cooldown": 6.0, "weight": 0, "damage": 2, "poise": 55,
             "knockback": 340, "radius": 130, "shake": 0.5, "fx": "orb", "fx_y": -16,
             "anim_telegraph": "charge", "anim_strike": "discharge", "tell": "ϟ"},
        ],
    },
}

ROSTER = dict(PASSED)
ROSTER.update(CHOIR)
ROSTER.update(OVERDRIVE)

SCENE_TEMPLATE = """[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/enemies/enemy_base.tscn" id="1_eb"]
[ext_resource type="Resource" path="res://resources/enemies/{profile}.tres" id="2_prof"]
[ext_resource type="Script" path="res://scenes/enemies/visuals/manifest_visual.gd" id="3_mv"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_patrol.gd" id="4_pat"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_investigate.gd" id="5_inv"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_search.gd" id="6_src"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_chase.gd" id="7_chs"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_villain_attack.gd" id="8_atk"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_return.gd" id="9_ret"]
[ext_resource type="Script" path="res://scenes/enemies/states/st_stunned.gd" id="10_stn"]
[ext_resource type="Script" path="res://scripts/fighter/fighter.gd" id="11_ftr"]
[ext_resource type="Script" path="res://scenes/enemies/villain_hitbox.gd" id="12_vhb"]

[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_body"]
radius = {radius}.0
height = {height}.0

[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_hurt"]
radius = {hurt_radius}.0
height = {hurt_height}.0

[node name="{cls}" instance=ExtResource("1_eb")]
profile = ExtResource("2_prof")
kind = &"{kind}"

[node name="CollisionShape2D" parent="." index="0"]
shape = SubResource("CapsuleShape2D_body")

[node name="Visual" type="Node2D" parent="." index="2"]
script = ExtResource("3_mv")

[node name="Hitbox" parent="." index="6"]
script = ExtResource("12_vhb")

[node name="StateMachine" parent="." index="7" node_paths=PackedStringArray("initial")]
initial = NodePath("Patrol")

[node name="Patrol" type="Node" parent="StateMachine" index="0"]
script = ExtResource("4_pat")

[node name="Investigate" type="Node" parent="StateMachine" index="1"]
script = ExtResource("5_inv")

[node name="Search" type="Node" parent="StateMachine" index="2"]
script = ExtResource("6_src")

[node name="Chase" type="Node" parent="StateMachine" index="3"]
script = ExtResource("7_chs")

[node name="Attack" type="Node" parent="StateMachine" index="4"]
script = ExtResource("8_atk")

[node name="Return" type="Node" parent="StateMachine" index="5"]
script = ExtResource("9_ret")

[node name="Stagger" type="Node" parent="StateMachine" index="6"]
script = ExtResource("10_stn")

[node name="CollisionShape2D" parent="HurtboxComponent" index="0"]
shape = SubResource("CapsuleShape2D_hurt")

[node name="Fighter" type="Node" parent="."]
script = ExtResource("11_ftr")
"""

SCENE_KEYS = ("class", "profile", "radius", "height")


def main() -> None:
    for kind, spec in ROSTER.items():
        data = {"manifest": kind}
        data.update({k: v for k, v in spec.items() if k not in SCENE_KEYS})
        with open(os.path.join(ROOT, "data", "enemies", kind + ".json"), "w", encoding="utf-8") as f:
            json.dump(data, f, indent=1, ensure_ascii=False)
            f.write("\n")
        scene = SCENE_TEMPLATE.format(
            profile=spec["profile"], cls=spec["class"], kind=kind,
            radius=spec["radius"], height=spec["height"],
            hurt_radius=spec["radius"] + 1, hurt_height=spec["height"] + 2)
        with open(os.path.join(ROOT, "scenes", "enemies", kind + ".tscn"), "w", encoding="utf-8", newline="\n") as f:
            f.write(scene)
        print("wrote", kind)


if __name__ == "__main__":
    main()
