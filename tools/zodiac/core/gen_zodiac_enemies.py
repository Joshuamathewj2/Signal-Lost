"""Zodiac Shadows villains: data/enemies/<kind>.json derived from existing archetypes
(reskin + retune, no duplicated behaviour code) and their 60-line scenes in
scenes/zodiac/enemies/. Re-run after editing the tables below:
    python tools/zodiac/core/gen_zodiac_enemies.py
Mapping (docs/zodiac/ZODIAC_DESIGN.md §4): Shadowkhan <- speedster, elite <- blade,
Rairakku + clones <- boss_listener art on the EnemyBase brain."""
import copy
import json
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
ENEMIES = os.path.join(ROOT, 'data', 'enemies')
ZODIAC_DATA = os.path.join(ROOT, 'data', 'zodiac', 'enemies')
os.makedirs(ZODIAC_DATA, exist_ok=True)
SCENES = os.path.join(ROOT, 'scenes', 'zodiac', 'enemies')
os.makedirs(SCENES, exist_ok=True)


def load(kind):
    with open(os.path.join(ENEMIES, kind + '.json'), encoding='utf8') as f:
        return json.load(f)


def pick(attacks, names, **over):
    out = []
    for a in attacks:
        if a['name'] in names:
            a = copy.deepcopy(a)
            a.update(over.get(a['name'], {}))
            out.append(a)
    return out


speed = load('speedster')
blade = load('blade')
sumo = load('sumo')

VILLAINS = {}

# Plain Shadowkhan: fast, fragile, always in numbers. No echo-sprint or counter-dash:
# Chapter I teaches stones and the Full Flash, the crowd is the threat.
sk = copy.deepcopy(speed)
sk.update({
    '_doc': 'SHADOWKHAN (Zodiac Ch I). Rairakku\'s shadow clones: speedster brain, 3 HP, no echo-sprint. Dangerous in packs.',
    'health': 3, 'poise': 30, 'halo': False, 'echo_sprint': False, 'counter_dash': False,
    'close_sense': 64.0,
    'manifest': 'zk_shadowkhan',  # Google Flow sheet (tools/zodiac/art/units.json)
})
sk['anim_map'] = {'attack': ['knee'], 'telegraph': ['ready'], 'hurt': ['hit'], 'stun': ['stagger'],
                  'evade': ['slide'], 'dash': ['dash'], 'die': ['defeat']}
sk['attacks'] = pick(speed['attacks'], ['knee', 'flurry'],
                     knee={'cooldown': 1.4}, flurry={'cooldown': 2.6, 'telegraph': 0.45})
VILLAINS['shadowkhan'] = (sk, 'speedster')

# Shadowkhan blade-master: the pack leader. Blade brain, red halo (worth more echoes).
el = copy.deepcopy(blade)
el.update({
    '_doc': 'SHADOWKHAN ELITE (Zodiac Ch I). Blade brain, 5 HP. Leads the packs; parries.',
    'health': 5, 'halo': True, 'skin_tint': '#6c4c86',
})
el['attacks'] = pick(blade['attacks'], ['l_slash', 'r_slash', 'x_cut', 'knife_throw'])
VILLAINS['shadowkhan_elite'] = (el, 'blade')

# Rairakku: the crimson Oni, on the EnemyBase brain with the Last Listener's art
# tinted crimson-violet until the Flow sheet exists. boss_rairakku.gd adds phases,
# clones and the eye-glint tell.
LISTENER_ANIMS = {
    'idle': ['idle'], 'walk': ['walk'], 'run': ['run', 'walk'], 'attack': ['slam'],
    'telegraph': ['windup'], 'hurt': ['hit'], 'stun': ['stagger'], 'die': ['defeat'],
    'evade': ['dash'], 'dash': ['dash'],
}
loco = copy.deepcopy(sumo['locomotion'])
loco.update({'run_speed': 128.0, 'sneak_speed': 60.0, 'ground_accel': 1100.0})
boss = {
    'manifest': 'zb_rairakku',  # Google Flow sheet (tools/zodiac/art/units.json)
    '_doc': 'RAIRAKKU (Zodiac Ch I boss). EnemyBase brain + boss_rairakku.gd (phases, shadow clones, eye glint). Echo-sprints to loud pulses: careless light is punished.',
    'weight_class': 'heavy', 'health': 30, 'poise': 180, 'bar_y': -175, 'sense_y': -178, 'hyper_armor': False,
    'echo_sprint': True, 'halo': False, 'close_sense': 90.0,
    'hears': [0, 2, 3, 7], 'locomotion': loco,
    'jump': {'can_jump': True, 'jump_height': 80.0, 'cooldown': 0.8, 'max_gap': 96.0},
    'dash': {'speed': 620.0, 'time': 0.32, 'cooldown': 1.6, 'telegraph': 0.0},
    'nav': {'stuck_time': 1.6, 'launch_distance': 40.0, 'home_teleport': True},
    'anim_map': LISTENER_ANIMS,
    'attacks': [
        {'name': 'claw_slam', 'type': 'shockwave', 'range': 70, 'reach': 66, 'telegraph': 0.6, 'active': 0.2,
         'recovery': 0.7, 'cooldown': 1.8, 'weight': 3, 'damage': 1, 'poise': 50, 'knockback': 320, 'radius': 96,
         'shake': 0.45, 'fx': 'dust', 'fx_y': 12, 'anim_telegraph': 'windup', 'anim_strike': 'slam'},
        {'name': 'rake', 'type': 'lunge', 'range': 64, 'reach': 62, 'telegraph': 0.45, 'active': 0.14,
         'recovery': 0.45, 'cooldown': 1.1, 'weight': 3, 'damage': 1, 'poise': 30, 'knockback': 220,
         'lunge_speed': 220, 'anim_telegraph': 'windup', 'anim_strike': 'sweep', 'chain': 'claw_slam'},
        {'name': 'shadow_rush', 'type': 'dash', 'range': 300, 'min_range': 90, 'max_dy': 48, 'telegraph': 0.6,
         'active': 0.34, 'recovery': 0.7, 'cooldown': 3.0, 'weight': 2, 'damage': 2, 'poise': 55,
         'knockback': 380, 'contact': 34, 'anim_telegraph': 'windup', 'anim_strike': 'dash', 'tell': '!'},
        # Forced-only (weight 0): EnemyBase's echo_sprint fires "blur_dash" at a loud pulse.
        {'name': 'blur_dash', 'type': 'dash', 'range': 460, 'min_range': 0, 'max_dy': 64, 'telegraph': 0.3,
         'active': 0.3, 'recovery': 0.6, 'cooldown': 2.4, 'weight': 0, 'damage': 1, 'poise': 40,
         'knockback': 300, 'contact': 30, 'anim_telegraph': 'windup', 'anim_strike': 'dash', 'tell': '»'},
        {'name': 'shadow_wave', 'type': 'ground_wave', 'range': 380, 'min_range': 100, 'max_dy': 40,
         'telegraph': 0.8, 'active': 0.2, 'recovery': 0.8, 'cooldown': 3.6, 'weight': 2, 'damage': 1,
         'poise': 40, 'knockback': 280, 'wave_speed': 320, 'wave_range': 520, 'shake': 0.35,
         'anim_telegraph': 'windup', 'anim_strike': 'stomp', 'tell': '≋'},
    ],
}
VILLAINS['boss_rairakku'] = (boss, None)

clone = copy.deepcopy(boss)
clone.update({
    '_doc': 'RAIRAKKU SHADOW CLONE. Same look, 2 HP, no echo-sprint. Its eyes never catch the light.',
    'health': 2, 'poise': 30, 'echo_sprint': False, 'bar_y': -175, 'sense_y': -178,
})
clone['attacks'] = [a for a in copy.deepcopy(boss['attacks']) if a['name'] in ('claw_slam', 'rake')]  # no blur_dash
for a in clone['attacks']:
    a.pop('chain', None)
    a['cooldown'] = a['cooldown'] + 0.8
VILLAINS['rairakku_clone'] = (clone, None)

# ---------------- Chapter II: Murasaki's Razorkhan ----------------
phantom = load('phantom')

# Razorkhan: blade-dashers. Every razor dash ends in a long recovery: that is the window.
rz = copy.deepcopy(blade)
rz.update({
    '_doc': 'RAZORKHAN (Zodiac Ch II). Blade brain, razor shoulder-fins. Flanking razor dashes, each followed by a long recovery: dodge, then punish.',
    'health': 4, 'poise': 45, 'halo': False, 'rhythm_parry': False, 'close_sense': 70.0,
    'manifest': 'zk_razorkhan',  # Google Flow sheet
})
rz['dash'] = {'speed': 560.0, 'time': 0.26, 'cooldown': 0.8, 'telegraph': 0.0}
rz['attacks'] = pick(blade['attacks'], ['l_slash', 'r_slash', 'knife_throw'],
                     knife_throw={'cooldown': 3.0, 'projectile_anim': 'fin', 'projectile_scale': 0.12}) + [
    {'name': 'razor_dash', 'type': 'dash', 'range': 260, 'min_range': 60, 'max_dy': 40, 'telegraph': 0.45,
     'active': 0.26, 'recovery': 0.85, 'cooldown': 1.8, 'weight': 3, 'damage': 1, 'poise': 30,
     'knockback': 260, 'contact': 26, 'anim_telegraph': 'ready', 'anim_strike': 'lunge', 'tell': '!'},
]
VILLAINS['razorkhan'] = (rz, 'blade')

rze = copy.deepcopy(rz)
rze.update({
    '_doc': 'RAZORKHAN ELITE (Zodiac Ch II). Keeps the Blade rhythm parry: vary your timing.',
    'health': 6, 'poise': 60, 'halo': True, 'rhythm_parry': True, 'skin_scale': 1.15,
})
rze['attacks'] = rz['attacks'] + pick(blade['attacks'], ['whirlwind', 'x_cut'])
VILLAINS['razorkhan_elite'] = (rze, 'blade')

# Murasaki, "Razorkhan Prime": the violet bearer on the Phantom's sword-dash art, scaled up.
# boss_murasaki.gd adds the BLADE STORM (a forced chain of 3 dashes), phase summons and the
# light-stun weakness. Storm dashes are weight 0 (forced only).
mur_loco = copy.deepcopy(speed['locomotion'])
mur_loco.update({'run_speed': 150.0})


def storm(n, nxt):
    a = {'name': n, 'type': 'dash', 'range': 520, 'min_range': 0, 'max_dy': 64, 'telegraph': 0.35,
         'active': 0.24, 'recovery': 0.15 if nxt else 1.4, 'cooldown': 6.0, 'weight': 0, 'damage': 1,
         'poise': 35, 'knockback': 280, 'contact': 30, 'anim_telegraph': 'ready',
         'anim_strike': 'dash_streak', 'tell': '!'}
    if nxt:
        a['chain'] = nxt
    return a


mur = {
    'manifest': 'zb_murasaki',  # Google Flow sheet
    '_doc': 'MURASAKI, RAZORKHAN PRIME (Zodiac Ch II boss). Blade storms (three chained dashes), then winded. A Scream or Full Flash within 320 px blinds him (stagger). Phase III calls Razorkhan.',
    'weight_class': 'heavy', 'health': 34, 'poise': 200, 'bar_y': -160, 'sense_y': -165, 'hyper_armor': False,
    'halo': False, 'close_sense': 90.0, 'hears': [0, 2, 3, 7],
    'locomotion': mur_loco,
    'jump': {'can_jump': True, 'jump_height': 90.0, 'cooldown': 0.5, 'max_gap': 112.0},
    'dash': {'speed': 620.0, 'time': 0.26, 'cooldown': 1.0, 'telegraph': 0.0},
    'nav': {'stuck_time': 1.4, 'launch_distance': 40.0, 'home_teleport': True},
    'anim_map': {'attack': ['slash', 'double_slash'], 'telegraph': ['ready'], 'hurt': ['hit'], 'stun': ['stagger'],
                 'die': ['defeat'], 'evade': ['dash'], 'dash': ['dash_streak', 'dash']},
    'attacks': [
        {'name': 'cut', 'type': 'lunge', 'range': 52, 'reach': 50, 'telegraph': 0.38, 'active': 0.12,
         'recovery': 0.35, 'cooldown': 0.7, 'weight': 3, 'damage': 1, 'poise': 25, 'knockback': 180,
         'lunge_speed': 180, 'anim_telegraph': 'ready', 'anim_strike': 'slash', 'chain': 'cross_cut'},
        {'name': 'cross_cut', 'type': 'spin', 'range': 56, 'reach': 54, 'telegraph': 0.3, 'active': 0.26,
         'recovery': 0.5, 'cooldown': 1.6, 'weight': 1, 'hits': 2, 'damage': 1, 'poise': 20,
         'knockback': 160, 'anim_telegraph': 'ready', 'anim_strike': 'double_slash'},
        {'name': 'razor_dash', 'type': 'dash', 'range': 300, 'min_range': 80, 'max_dy': 48, 'telegraph': 0.5,
         'active': 0.26, 'recovery': 0.8, 'cooldown': 2.2, 'weight': 2, 'damage': 2, 'poise': 40,
         'knockback': 300, 'contact': 30, 'anim_telegraph': 'ready', 'anim_strike': 'dash_streak', 'tell': '!'},
        {'name': 'fin_volley', 'type': 'projectile', 'range': 360, 'min_range': 110, 'max_dy': 140,
         'telegraph': 0.5, 'active': 0.15, 'recovery': 0.5, 'cooldown': 3.0, 'weight': 2, 'count': 3,
         'spread': 14, 'damage': 1, 'poise': 15, 'speed': 480, 'projectile_anim': 'blade',
         'projectile_scale': 0.05, 'projectile_spin': 16.0, 'anim_telegraph': 'ready', 'anim_strike': 'slash'},
        storm('storm_1', 'storm_2'), storm('storm_2', 'storm_3'), storm('storm_3', None),
        {'name': 'blur_dash', 'type': 'dash', 'range': 460, 'min_range': 0, 'max_dy': 64, 'telegraph': 0.3,
         'active': 0.3, 'recovery': 0.6, 'cooldown': 2.4, 'weight': 0, 'damage': 1, 'poise': 40,
         'knockback': 300, 'contact': 30, 'anim_telegraph': 'ready', 'anim_strike': 'dash_streak', 'tell': '»'},
    ],
}
VILLAINS['boss_murasaki'] = (mur, None)

# ---------------- Chapter III: Kiiro's Batkhan ----------------
# Flyers: EnemyBase senses/health + batkhan.gd flight (ground Fighter switched off).
bk = copy.deepcopy(speed)
bk.update({
    '_doc': 'BATKHAN (Zodiac Ch III). Flies (scenes/zodiac/enemies/batkhan.gd): hovers, screeches to light you up and call the pack, dives. A Scream / Full Flash close by stuns it.',
    'manifest': 'zk_batkhan', 'health': 3, 'poise': 30, 'halo': False, 'echo_sprint': False,
    'counter_dash': False, 'close_sense': 70.0, 'bar_y': -40, 'sense_y': -44,
    'jump': {'can_jump': False, 'jump_height': 0.0, 'cooldown': 9.0, 'max_gap': 0.0},
    'anim_map': {'idle': ['hover'], 'walk': ['glide'], 'run': ['glide'], 'hurt': ['hit'], 'stun': ['stagger'],
                 'die': ['defeat'], 'attack': ['claw'], 'telegraph': ['screech']},
    'flight': {'roost_lift': 40.0, 'patrol_range': 70.0, 'patrol_speed': 70.0, 'hunt_speed': 140.0,
               'hover_above': 110.0, 'dive_range': 260.0, 'dive_telegraph': 0.45, 'dive_speed': 430.0,
               'dive_cooldown': 2.6, 'contact': 30.0, 'damage': 1, 'screech_every': 7.0, 'stun_time': 1.6},
})
bk['attacks'] = []
VILLAINS['batkhan'] = (bk, 'speedster')

kiiro = copy.deepcopy(bk)
kiiro.update({
    '_doc': 'KIIRO, THE BATKHAN ALPHA (Zodiac Ch III boss). boss_kiiro.gd on the Batkhan flight: faster dives, screech storms, summons Batkhan at 66 / 33 %. Light stuns it longer: Full Flash it out of the sky.',
    'manifest': 'zb_kiiro', 'health': 32, 'poise': 180,  # Google Flow sheet
    'bar_y': -96, 'sense_y': -100, 'close_sense': 100.0,
    'flight': {'roost_lift': 70.0, 'patrol_range': 160.0, 'patrol_speed': 110.0, 'hunt_speed': 190.0,
               'hover_above': 140.0, 'dive_range': 360.0, 'dive_telegraph': 0.5, 'dive_speed': 560.0,
               'dive_cooldown': 1.6, 'contact': 46.0, 'damage': 2, 'screech_every': 5.0, 'stun_time': 2.6},
})
VILLAINS['boss_kiiro'] = (kiiro, None)

# ---------------- Chapter IV: Midori's Sumokhan ----------------
smk = copy.deepcopy(sumo)
smk.update({
    '_doc': 'SUMOKHAN (Zodiac Ch IV). Sumo brain: seismic sensing, hyper-armour, stomp + floor wave (jump it), belly charge, slap into body slam. Slow, huge, loud.',
    'manifest': 'zk_sumokhan', 'health': 9, 'poise': 190, 'halo': False, 'bar_y': -74, 'sense_y': -78,
})
smk['attacks'] = pick(sumo['attacks'], ['stomp', 'ground_wave', 'belly_charge', 'slap', 'body_slam'],
                      ground_wave={'cooldown': 4.0}, belly_charge={'cooldown': 3.6})
VILLAINS['sumokhan'] = (smk, 'sumo')

mid = copy.deepcopy(smk)
mid.update({
    '_doc': 'MIDORI, THE SUMOKHAN TITAN (Zodiac Ch IV boss). boss_midori.gd: the MOUNTAIN QUAKE (arena-wide shockwave, jump or hover over it) leaves him winded; phases call Sumokhan.',
    'manifest': 'zb_midori', 'health': 40, 'poise': 300, 'hyper_armor': False, 'halo': False,
    'bar_y': -150, 'sense_y': -154, 'close_sense': 110.0,
})
mid['attacks'] = copy.deepcopy(smk['attacks']) + [
    {'name': 'quake', 'type': 'shockwave', 'range': 900, 'reach': 900, 'telegraph': 0.9, 'active': 0.3,
     'recovery': 0.6, 'cooldown': 9.0, 'weight': 0, 'damage': 2, 'poise': 70, 'knockback': 420,
     'radius': 420, 'shake': 0.9, 'fx': 'shockwave', 'fx_y': 22, 'anim_telegraph': 'stomp_raise',
     'anim_strike': 'stomp', 'tell': '≋'},
]
for a in mid['attacks']:
    if a['name'] in ('stomp', 'body_slam'):
        a['radius'] = int(a.get('radius', 100) * 1.5)
        a['damage'] = a.get('damage', 1) + 1
VILLAINS['boss_midori'] = (mid, None)

# ---------------- Chapter V: Ikazuki's Samuraikhan ----------------
warden = load('warden')
sam = copy.deepcopy(warden)
sam.update({
    '_doc': 'SAMURAIKHAN (Zodiac Ch V). Warden brain (frontal shield guard) in lacquered armour: samuraikhan.gd lets light crack it (Scream <= 260 px, Normal <= 170 px): stagger + no guard for 3 s.',
    'manifest': 'zk_samuraikhan', 'health': 7, 'poise': 100, 'halo': False, 'bar_y': -52, 'sense_y': -56,
    'frontal_guard': True, 'close_sense': 70.0,
    'anim_map': {'idle': ['idle'], 'walk': ['walk'], 'run': ['walk'], 'attack': ['thrust'], 'telegraph': ['ready'],
                 'hurt': ['hit'], 'stun': ['stagger'], 'die': ['defeat'], 'block': ['block']},
    'attacks': [
        {'name': 'thrust', 'type': 'lunge', 'range': 54, 'reach': 52, 'telegraph': 0.45, 'active': 0.14,
         'recovery': 0.45, 'cooldown': 1.3, 'weight': 3, 'damage': 1, 'poise': 25, 'knockback': 200,
         'lunge_speed': 160, 'anim_telegraph': 'ready', 'anim_strike': 'thrust'},
        {'name': 'overhead_cut', 'type': 'melee', 'range': 50, 'reach': 50, 'telegraph': 0.55, 'active': 0.16,
         'recovery': 0.55, 'cooldown': 2.2, 'weight': 2, 'damage': 2, 'poise': 45, 'knockback': 260,
         'anim_telegraph': 'ready', 'anim_strike': 'cut', 'tell': '!'},
        {'name': 'skewer', 'type': 'lunge', 'range': 110, 'min_range': 50, 'reach': 56, 'telegraph': 0.6,
         'active': 0.2, 'recovery': 0.7, 'cooldown': 3.0, 'weight': 1, 'damage': 2, 'poise': 40,
         'knockback': 300, 'lunge_speed': 300, 'anim_telegraph': 'ready', 'anim_strike': 'skewer'},
        {'name': 'shield_bash', 'type': 'melee', 'range': 40, 'reach': 40, 'telegraph': 0.35, 'active': 0.12,
         'recovery': 0.4, 'cooldown': 2.5, 'weight': 2, 'damage': 1, 'poise': 40, 'knockback': 320,
         'anim_telegraph': 'block', 'anim_strike': 'shield_bash'},
    ],
})
VILLAINS['samuraikhan'] = (sam, 'warden')

ika = copy.deepcopy(sam)
ika.update({
    '_doc': 'IKAZUKI, THE SAMURAIKHAN SHOGUN (Zodiac Ch V boss). boss_ikazuki.gd: half damage while armoured; light shatters the armour for 4 s; iaido dash-cuts; phases call Samuraikhan.',
    'manifest': 'zb_ikazuki', 'health': 38, 'poise': 240, 'weight_class': 'heavy', 'bar_y': -140, 'sense_y': -144,
    'close_sense': 100.0,
    'dash': {'speed': 700.0, 'time': 0.24, 'cooldown': 1.0, 'telegraph': 0.0},
})
ika['attacks'] = copy.deepcopy(sam['attacks']) + [
    {'name': 'iaido', 'type': 'dash', 'range': 520, 'min_range': 0, 'max_dy': 60, 'telegraph': 0.55,
     'active': 0.24, 'recovery': 0.9, 'cooldown': 5.0, 'weight': 0, 'damage': 2, 'poise': 60, 'knockback': 340,
     'contact': 34, 'anim_telegraph': 'ready', 'anim_strike': 'iaido', 'tell': '!'},
    {'name': 'storm_sweep', 'type': 'spin', 'range': 70, 'reach': 70, 'telegraph': 0.5, 'active': 0.4,
     'recovery': 0.6, 'cooldown': 3.0, 'weight': 2, 'hits': 2, 'damage': 1, 'poise': 35, 'knockback': 220,
     'anim_telegraph': 'ready', 'anim_strike': 'sweep'},
]
VILLAINS['boss_ikazuki'] = (ika, None)

# ---------------- Chapter VI: Orenji's Squidkhan ----------------
monk = load('iron_monk')
sq = copy.deepcopy(monk)
sq.update({
    '_doc': 'SQUIDKHAN (Zodiac Ch VI). Iron Monk brain (tentacle spin, thrown lash) + squidkhan.gd GRAB: holds and squeezes the hero; light (any pulse close enough) makes it recoil and let go.',
    'manifest': 'zk_squidkhan', 'health': 6, 'poise': 100, 'halo': False, 'bar_y': -50, 'sense_y': -54,
    'close_sense': 80.0,
    'anim_map': {'idle': ['idle'], 'walk': ['walk'], 'run': ['walk'], 'attack': ['lash'], 'telegraph': ['coil'],
                 'hurt': ['hit'], 'stun': ['stun'], 'die': ['defeat']},
    'grab': {'range': 110.0, 'cooldown': 5.0, 'reach_time': 0.5, 'hold_time': 1.6, 'tick': 0.7, 'damage': 1},
    'attacks': [
        {'name': 'lash', 'type': 'lunge', 'range': 74, 'reach': 72, 'telegraph': 0.45, 'active': 0.16,
         'recovery': 0.5, 'cooldown': 1.5, 'weight': 3, 'damage': 1, 'poise': 25, 'knockback': 220,
         'lunge_speed': 120, 'anim_telegraph': 'coil', 'anim_strike': 'lash'},
        {'name': 'tentacle_slam', 'type': 'shockwave', 'range': 64, 'reach': 60, 'telegraph': 0.6, 'active': 0.2,
         'recovery': 0.6, 'cooldown': 2.6, 'weight': 2, 'damage': 2, 'poise': 45, 'knockback': 280,
         'radius': 90, 'shake': 0.3, 'fx': 'dust', 'fx_y': 10, 'anim_telegraph': 'coil', 'anim_strike': 'slam'},
        {'name': 'tentacle_spin', 'type': 'spin', 'range': 62, 'reach': 64, 'telegraph': 0.55, 'active': 0.7,
         'recovery': 0.5, 'cooldown': 2.4, 'weight': 2, 'hits': 3, 'damage': 1, 'poise': 20, 'knockback': 220,
         'anim_telegraph': 'coil', 'anim_strike': 'spin', 'tell': '!'},
    ],
})
VILLAINS['squidkhan'] = (sq, 'iron_monk')

ore = copy.deepcopy(sq)
ore.update({
    '_doc': 'ORENJI, THE SQUIDKHAN ELDER (Zodiac Ch VI boss). boss_orenji.gd: long-reach grabs that squeeze hard; light breaks them. Phases call Squidkhan.',
    'manifest': 'zb_orenji', 'health': 36, 'poise': 220, 'weight_class': 'heavy', 'bar_y': -140, 'sense_y': -144,
    'close_sense': 110.0,
    'grab': {'range': 170.0, 'cooldown': 3.6, 'reach_time': 0.55, 'hold_time': 2.0, 'tick': 0.55, 'damage': 1},
})
for a in ore['attacks']:
    a['range'] = int(a['range'] * 1.5)
    a['reach'] = int(a.get('reach', 60) * 1.5)
VILLAINS['boss_orenji'] = (ore, None)

# ---------------- Chapter VII: Kuro's Crabkhan ----------------
crab = copy.deepcopy(warden)
crab.update({
    '_doc': 'CRABKHAN (Zodiac Ch VII). crabkhan.gd: a shell that turns EVERY frontal blow (an Ox-heavy blow cracks it). Weeps tear puddles that slow the hero. Get behind it.',
    'manifest': 'zk_crabkhan', 'health': 8, 'poise': 140, 'halo': False, 'weight_class': 'heavy',
    'bar_y': -50, 'sense_y': -54, 'frontal_guard': False, 'close_sense': 70.0, 'tear_every': 7.0, 'tear_life': 9.0,
    'anim_map': {'idle': ['idle'], 'walk': ['scuttle'], 'run': ['scuttle'], 'attack': ['pinch'], 'telegraph': ['ready'],
                 'hurt': ['hit'], 'stun': ['stun'], 'die': ['defeat'], 'block': ['guard']},
    'attacks': [
        {'name': 'pinch', 'type': 'lunge', 'range': 52, 'reach': 50, 'telegraph': 0.45, 'active': 0.14,
         'recovery': 0.5, 'cooldown': 1.4, 'weight': 3, 'damage': 1, 'poise': 30, 'knockback': 220,
         'lunge_speed': 120, 'anim_telegraph': 'ready', 'anim_strike': 'pinch'},
        {'name': 'claw_smash', 'type': 'shockwave', 'range': 60, 'reach': 56, 'telegraph': 0.65, 'active': 0.2,
         'recovery': 0.7, 'cooldown': 2.8, 'weight': 2, 'damage': 2, 'poise': 50, 'knockback': 300,
         'radius': 96, 'shake': 0.35, 'fx': 'dust', 'fx_y': 10, 'anim_telegraph': 'ready', 'anim_strike': 'smash'},
        {'name': 'claw_sweep', 'type': 'melee', 'range': 56, 'reach': 56, 'telegraph': 0.5, 'active': 0.16,
         'recovery': 0.55, 'cooldown': 2.2, 'weight': 2, 'damage': 1, 'poise': 35, 'knockback': 260,
         'anim_telegraph': 'ready', 'anim_strike': 'sweep'},
        {'name': 'shell_charge', 'type': 'dash', 'range': 240, 'min_range': 80, 'max_dy': 40, 'telegraph': 0.7,
         'active': 0.34, 'recovery': 0.9, 'cooldown': 3.6, 'weight': 1, 'damage': 2, 'poise': 55,
         'knockback': 340, 'contact': 28, 'anim_telegraph': 'guard', 'anim_strike': 'charge', 'tell': '!'},
    ],
})
crab['dash'] = {'speed': 380.0, 'time': 0.34, 'cooldown': 2.4, 'telegraph': 0.0}
VILLAINS['crabkhan'] = (crab, 'warden')

kuro = copy.deepcopy(crab)
kuro.update({
    '_doc': 'KURO, THE CRABKHAN COLOSSUS (Zodiac Ch VII boss). boss_kuro.gd: the shell turns every frontal blow; tear rain floods the floor with slowing puddles; phases call Crabkhan.',
    'manifest': 'zb_kuro', 'health': 40, 'poise': 260, 'bar_y': -140, 'sense_y': -144, 'close_sense': 100.0,
    'tear_every': 99.0,
})
for a in kuro['attacks']:
    a['range'] = int(a['range'] * 1.6)
    a['reach'] = int(a.get('reach', 50) * 1.6)
    if 'radius' in a:
        a['radius'] = int(a['radius'] * 1.6)
VILLAINS['boss_kuro'] = (kuro, None)

# ---------------- Chapter VIII: Mosugurin's Minikhan ----------------
mk = copy.deepcopy(speed)
mk.update({
    '_doc': 'MINIKHAN (Zodiac Ch VIII). Tiny light-eaters (minikhan.gd): latch onto the hero and drain the pulse battery; one blow knocks them off. A fish lure pulls them all away.',
    'manifest': 'zk_minikhan', 'health': 1, 'poise': 10, 'halo': False, 'echo_sprint': False, 'counter_dash': False,
    'weight_class': 'light', 'bar_y': -24, 'sense_y': -28, 'close_sense': 60.0,
    'anim_map': {'idle': ['idle'], 'walk': ['run'], 'run': ['run'], 'attack': ['scratch'], 'telegraph': ['ready'],
                 'hurt': ['hit'], 'stun': ['dazed'], 'die': ['defeat'], 'evade': ['pounce']},
    'attacks': [
        {'name': 'scratch', 'type': 'lunge', 'range': 30, 'reach': 28, 'telegraph': 0.3, 'active': 0.1,
         'recovery': 0.3, 'cooldown': 1.0, 'weight': 3, 'damage': 1, 'poise': 8, 'knockback': 80,
         'lunge_speed': 120, 'anim_telegraph': 'ready', 'anim_strike': 'scratch'},
        {'name': 'pounce', 'type': 'dash', 'range': 140, 'min_range': 40, 'max_dy': 40, 'telegraph': 0.35,
         'active': 0.24, 'recovery': 0.4, 'cooldown': 2.0, 'weight': 2, 'damage': 1, 'poise': 10,
         'knockback': 100, 'contact': 20, 'anim_telegraph': 'ready', 'anim_strike': 'pounce'},
    ],
})
mk['locomotion'] = copy.deepcopy(speed['locomotion'])
mk['locomotion']['run_speed'] = 150.0
mk['dash'] = {'speed': 420.0, 'time': 0.24, 'cooldown': 1.6, 'telegraph': 0.0}
VILLAINS['minikhan'] = (mk, 'speedster')

mos = copy.deepcopy(monk)
mos.update({
    '_doc': 'MOSUGURIN, THE HUNDRED-LEGS (Zodiac Ch VIII boss). boss_mosugurin.gd: breeds Minikhan, drains light in an aura; a fish lure makes it stop and eat (stagger).',
    'manifest': 'zb_mosugurin', 'health': 36, 'poise': 220, 'weight_class': 'heavy', 'halo': False,
    'bar_y': -130, 'sense_y': -134, 'close_sense': 110.0,
    'anim_map': {'idle': ['idle'], 'walk': ['walk'], 'run': ['walk'], 'attack': ['lash'], 'telegraph': ['ready'],
                 'hurt': ['hit'], 'stun': ['eat'], 'die': ['defeat']},
    'attacks': [
        {'name': 'leg_lash', 'type': 'lunge', 'range': 80, 'reach': 78, 'telegraph': 0.5, 'active': 0.16,
         'recovery': 0.5, 'cooldown': 1.4, 'weight': 3, 'damage': 1, 'poise': 30, 'knockback': 240,
         'lunge_speed': 140, 'anim_telegraph': 'ready', 'anim_strike': 'lash'},
        {'name': 'hundred_legs', 'type': 'spin', 'range': 84, 'reach': 86, 'telegraph': 0.6, 'active': 0.8,
         'recovery': 0.6, 'cooldown': 3.0, 'weight': 2, 'hits': 4, 'damage': 1, 'poise': 20, 'knockback': 220,
         'anim_telegraph': 'ready', 'anim_strike': 'spin', 'tell': '!'},
        {'name': 'gulp', 'type': 'shockwave', 'range': 90, 'reach': 80, 'telegraph': 0.7, 'active': 0.2,
         'recovery': 0.8, 'cooldown': 4.0, 'weight': 1, 'damage': 2, 'poise': 50, 'knockback': 300,
         'radius': 110, 'shake': 0.4, 'fx': 'dust', 'fx_y': 10, 'anim_telegraph': 'ready', 'anim_strike': 'gulp'},
    ],
})
VILLAINS['boss_mosugurin'] = (mos, None)

# ---------------- Chapter IX: Aka's Mantiskhan ----------------
mt = copy.deepcopy(blade)
mt.update({
    '_doc': 'MANTISKHAN (Zodiac Ch IX). mantiskhan.gd: hunts in pairs - one in front, the flanker circles behind; when the hero stands between them both snap a PINCER at once.',
    'manifest': 'zk_mantiskhan', 'health': 5, 'poise': 55, 'halo': False, 'rhythm_parry': False,
    'bar_y': -52, 'sense_y': -56, 'close_sense': 80.0,
    'anim_map': {'idle': ['idle'], 'walk': ['walk'], 'run': ['walk'], 'attack': ['slash'], 'telegraph': ['ready'],
                 'hurt': ['hit'], 'stun': ['stun'], 'die': ['defeat'], 'evade': ['leap']},
    'attacks': [
        {'name': 'slash', 'type': 'lunge', 'range': 54, 'reach': 52, 'telegraph': 0.4, 'active': 0.12,
         'recovery': 0.4, 'cooldown': 1.2, 'weight': 3, 'damage': 1, 'poise': 22, 'knockback': 180,
         'lunge_speed': 160, 'anim_telegraph': 'ready', 'anim_strike': 'slash'},
        {'name': 'stab', 'type': 'lunge', 'range': 120, 'min_range': 50, 'reach': 60, 'telegraph': 0.5,
         'active': 0.16, 'recovery': 0.6, 'cooldown': 2.4, 'weight': 2, 'damage': 2, 'poise': 35,
         'knockback': 260, 'lunge_speed': 320, 'anim_telegraph': 'ready', 'anim_strike': 'stab'},
        {'name': 'whirl', 'type': 'spin', 'range': 56, 'reach': 58, 'telegraph': 0.5, 'active': 0.5,
         'recovery': 0.5, 'cooldown': 2.8, 'weight': 1, 'hits': 2, 'damage': 1, 'poise': 18, 'knockback': 160,
         'anim_telegraph': 'ready', 'anim_strike': 'whirl'},
        {'name': 'pincer', 'type': 'melee', 'range': 120, 'reach': 70, 'telegraph': 0.5, 'active': 0.16,
         'recovery': 0.7, 'cooldown': 4.0, 'weight': 0, 'damage': 2, 'poise': 50, 'knockback': 200,
         'anim_telegraph': 'ready', 'anim_strike': 'pincer', 'tell': '><'},
    ],
})
VILLAINS['mantiskhan'] = (mt, 'blade')

spit = copy.deepcopy(mt)
spit.update({
    '_doc': 'MANTISKHAN SPITTER (Zodiac Ch IX): the ranged variant - keeps its distance and spits acid; still pairs and pincers.',
    'health': 4,
})
spit['attacks'] = [a for a in copy.deepcopy(mt['attacks']) if a['name'] in ('slash', 'pincer')] + [
    {'name': 'acid_spit', 'type': 'projectile', 'range': 340, 'min_range': 90, 'max_dy': 140, 'telegraph': 0.5,
     'active': 0.15, 'recovery': 0.5, 'cooldown': 1.8, 'weight': 3, 'damage': 1, 'poise': 15, 'speed': 360,
     'gravity': 400, 'projectile_anim': 'acid', 'projectile_scale': 0.12, 'anim_telegraph': 'ready',
     'anim_strike': 'spit'},
]
VILLAINS['mantiskhan_spitter'] = (spit, 'blade')

aka = copy.deepcopy(mt)
aka.update({
    '_doc': 'AKA, THE MANTISKHAN QUEEN (Zodiac Ch IX boss). boss_aka.gd: always hunts with a flanking escort (pincers), re-summons it, a whole pair joins at 50 %.',
    'manifest': 'zb_aka', 'health': 40, 'poise': 240, 'weight_class': 'heavy', 'bar_y': -140, 'sense_y': -144,
    'close_sense': 110.0,
})
for a in aka['attacks']:
    a['range'] = int(a['range'] * 1.5)
    a['reach'] = int(a.get('reach', 50) * 1.5)
    a['damage'] = a.get('damage', 1) + (1 if a['name'] in ('pincer', 'stab') else 0)
aka['attacks'].append({'name': 'flame_dash', 'type': 'dash', 'range': 420, 'min_range': 100, 'max_dy': 60,
                       'telegraph': 0.55, 'active': 0.3, 'recovery': 0.8, 'cooldown': 4.0, 'weight': 2, 'damage': 2,
                       'poise': 50, 'knockback': 320, 'contact': 32, 'anim_telegraph': 'ready',
                       'anim_strike': 'dash', 'tell': '!'})
aka['dash'] = {'speed': 600.0, 'time': 0.3, 'cooldown': 1.6, 'telegraph': 0.0}
VILLAINS['boss_aka'] = (aka, None)

# ---------------- Chapter X: Torudo ----------------
tor = copy.deepcopy(sumo)
tor.update({
    '_doc': 'TORUDO, THE MASKED KING (Zodiac Ch X finale). boss_torudo.gd: the Shield of Nine (a third of every blow; the Tiger talisman shatters it) and the nine generals\' powers in a cycle.',
    'manifest': 'zb_torudo', 'health': 70, 'poise': 400, 'weight_class': 'heavy', 'hyper_armor': False, 'halo': False,
    'seismic': True, 'bar_y': -170, 'sense_y': -174, 'close_sense': 130.0,
    'anim_map': {'idle': ['idle'], 'walk': ['walk'], 'run': ['walk'], 'attack': ['swipe'], 'telegraph': ['summon'],
                 'hurt': ['hit'], 'stun': ['crack'], 'die': ['defeat']},
    'attacks': [
        {'name': 'claw_swipe', 'type': 'lunge', 'range': 90, 'reach': 88, 'telegraph': 0.5, 'active': 0.16,
         'recovery': 0.5, 'cooldown': 1.4, 'weight': 3, 'damage': 2, 'poise': 40, 'knockback': 300,
         'lunge_speed': 160, 'anim_telegraph': 'summon', 'anim_strike': 'swipe'},
        {'name': 'king_smash', 'type': 'shockwave', 'range': 100, 'reach': 96, 'telegraph': 0.7, 'active': 0.2,
         'recovery': 0.7, 'cooldown': 2.8, 'weight': 2, 'damage': 2, 'poise': 60, 'knockback': 360,
         'radius': 150, 'shake': 0.6, 'fx': 'dust', 'fx_y': 14, 'anim_telegraph': 'summon', 'anim_strike': 'smash'},
        {'name': 'dark_roar', 'type': 'shockwave', 'range': 180, 'reach': 170, 'telegraph': 0.8, 'active': 0.3,
         'recovery': 0.8, 'cooldown': 5.0, 'weight': 1, 'damage': 1, 'poise': 50, 'knockback': 420,
         'radius': 220, 'shake': 0.7, 'anim_telegraph': 'summon', 'anim_strike': 'roar', 'tell': '!'},
        {'name': 'shadow_dash', 'type': 'dash', 'range': 560, 'min_range': 0, 'max_dy': 64, 'telegraph': 0.5,
         'active': 0.32, 'recovery': 0.9, 'cooldown': 4.0, 'weight': 0, 'damage': 2, 'poise': 60,
         'knockback': 360, 'contact': 40, 'anim_telegraph': 'summon', 'anim_strike': 'dash', 'tell': '!'},
        {'name': 'quake', 'type': 'shockwave', 'range': 900, 'reach': 900, 'telegraph': 0.9, 'active': 0.3,
         'recovery': 0.6, 'cooldown': 9.0, 'weight': 0, 'damage': 2, 'poise': 70, 'knockback': 420,
         'radius': 420, 'shake': 0.9, 'anim_telegraph': 'summon', 'anim_strike': 'smash', 'tell': '≋'},
    ],
})
tor['dash'] = {'speed': 640.0, 'time': 0.32, 'cooldown': 1.8, 'telegraph': 0.0}
VILLAINS['boss_torudo'] = (tor, None)

SCENE = '''[gd_scene format=3]

[ext_resource type="PackedScene" path="res://scenes/enemies/enemy_base.tscn" id="1_eb"]
[ext_resource type="Resource" path="res://resources/enemies/enemy_kenshi.tres" id="2_prof"]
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
{extra_ext}
[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_body"]
radius = {r}
height = {h}

[sub_resource type="CapsuleShape2D" id="CapsuleShape2D_hurt"]
radius = {hr}
height = {hh}

[node name="{node}" instance=ExtResource("1_eb")]
{script_line}profile = ExtResource("2_prof")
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
'''

# kind -> (node name, capsule r, h, script)
BODIES = {
    'shadowkhan': ('Shadowkhan', 8, 26, None),
    'shadowkhan_elite': ('ShadowkhanElite', 8, 28, None),
    'rairakku_clone': ('RairakkuClone', 12, 40, 'res://scenes/zodiac/enemies/rairakku_clone.gd'),
    'boss_rairakku': ('BossRairakku', 12, 40, 'res://scenes/zodiac/bosses/boss_rairakku.gd'),
    'razorkhan': ('Razorkhan', 8, 28, None),
    'razorkhan_elite': ('RazorkhanElite', 8, 28, None),
    'boss_murasaki': ('BossMurasaki', 11, 36, 'res://scenes/zodiac/bosses/boss_murasaki.gd'),
    'batkhan': ('Batkhan', 9, 24, 'res://scenes/zodiac/enemies/batkhan.gd'),
    'boss_kiiro': ('BossKiiro', 16, 40, 'res://scenes/zodiac/bosses/boss_kiiro.gd'),
    'sumokhan': ('Sumokhan', 13, 40, None),
    'boss_midori': ('BossMidori', 16, 48, 'res://scenes/zodiac/bosses/boss_midori.gd'),
    'samuraikhan': ('Samuraikhan', 9, 30, 'res://scenes/zodiac/enemies/samuraikhan.gd'),
    'boss_ikazuki': ('BossIkazuki', 13, 44, 'res://scenes/zodiac/bosses/boss_ikazuki.gd'),
    'squidkhan': ('Squidkhan', 9, 30, 'res://scenes/zodiac/enemies/squidkhan.gd'),
    'boss_orenji': ('BossOrenji', 14, 44, 'res://scenes/zodiac/bosses/boss_orenji.gd'),
    'crabkhan': ('Crabkhan', 11, 32, 'res://scenes/zodiac/enemies/crabkhan.gd'),
    'boss_kuro': ('BossKuro', 16, 46, 'res://scenes/zodiac/bosses/boss_kuro.gd'),
    'minikhan': ('Minikhan', 6, 16, 'res://scenes/zodiac/enemies/minikhan.gd'),
    'boss_mosugurin': ('BossMosugurin', 14, 44, 'res://scenes/zodiac/bosses/boss_mosugurin.gd'),
    'mantiskhan': ('Mantiskhan', 8, 30, 'res://scenes/zodiac/enemies/mantiskhan.gd'),
    'mantiskhan_spitter': ('MantiskhanSpitter', 8, 30, 'res://scenes/zodiac/enemies/mantiskhan.gd'),
    'boss_aka': ('BossAka', 13, 46, 'res://scenes/zodiac/bosses/boss_aka.gd'),
    'boss_torudo': ('BossTorudo', 18, 56, 'res://scenes/zodiac/bosses/boss_torudo.gd'),
}

for kind, (data, _base) in VILLAINS.items():
    with open(os.path.join(ZODIAC_DATA, kind + '.json'), 'w', encoding='utf8', newline='\n') as f:
        json.dump(data, f, indent=1, ensure_ascii=False)
        f.write('\n')
    node, r, h, script = BODIES[kind]
    extra = '[ext_resource type="Script" path="%s" id="13_zd"]\n' % script if script else ''
    text = SCENE.format(extra_ext=extra, r=float(r), h=float(h), hr=float(r + 1), hh=float(h + 2), node=node,
                        script_line='script = ExtResource("13_zd")\n' if script else '', kind=kind)
    out_dir = os.path.join(ROOT, 'scenes', 'zodiac', 'bosses') if kind.startswith('boss_') else SCENES
    with open(os.path.join(out_dir, kind + '.tscn'), 'w', encoding='utf8', newline='\n') as f:
        f.write(text)
    print(kind)
