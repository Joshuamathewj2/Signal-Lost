# v3 · Weapons & Resonance Progression

All frame data is at 60 FPS. Noise is the radius in px of the `NoiseEvent` the attack emits.
Source of truth: `data/weapons.json` (loaded by `WeaponData`), so tuning needs no code changes.

## 1. Arsenal (6 weapons; `Q` cycles through the unlocked ones)

| Weapon | Role | Sound interaction | Unlock |
|---|---|---|---|
| **Katana** | All-rounder; 3-hit combo, parry riposte | Baseline | Start |
| **Naginata** | Reach and crowd control; pierces 2 | Long thrusts, loud | Start |
| **Kunai** | **Silent assassin** | Light hits are near-silent; assassinations with Kunai make **no noise** and use a 90° rear cone (default 60°); heavy = **thrown kunai** (silent ranged, 1 dmg) | Start |
| **Kusarigama** | Mid-range control | Heavy throws the chain. On a wall or floor it becomes an **Echo Snare** that rings 3 times (lure noise every 1.2 s). On an enemy it **reels** them to you and stuns them for 0.6 s | Ch III · Bell Foundry cache |
| **Odachi** | Slow greatsword, poise breaker | Heavy = **Fault Line**: a slam whose vibration runs along the platform you stand on. It **reveals** the platform (3 sonar reveals) and **staggers** every enemy on that same surface | Ch II Leviathan reward · or Ch III Resonance Bridge cache |
| **Iron War Fan** | Defensive trickster | Parry window 10 frames (others 6). Light hits are gusts with big knockback. Heavy = **Gale Redirect**: pushes enemies and projectiles back and **throws a decoy sound 260 px ahead**, so enemies investigate there | Ch III · The Lung cache |

Any weapon not yet found can be bought in the **Armory** for 60 ◈, so players can never get locked out.

## 2. Frame data

| Move | Startup | Active | Recovery | Dmg | Poise | Reach | Knockback | Noise |
|---|---|---|---|---|---|---|---|---|
| Katana 1 / 2 / 3 | 6/5/9 | 3/3/4 | 12/14/20 | 1/1/2 | 15/15/30 | 38/38/42 | 120/150/320 | 180/200/280 |
| Katana heavy (iai) | 14 | 4 | 24 | 2 | 50 | 46 | 380 | 300 |
| Naginata 1 / 2 | 8/10 | 4/5 | 16/22 | 1/2 | 35/40 | 52 | 220/280 | 240/280 |
| Naginata heavy | 16 | 5 | 28 | 3 | 60 | 58 | 450 | 320 |
| Kunai 1–4 | 3/3/4/6 | 2/2/3/3 | 8/8/10/14 | 1/1/1/2 | 8/8/12/20 | 20 | 40–180 | **30/30/40/60** |
| Kunai heavy (throw) | 6 | — | 14 | 1 | 10 | projectile 420 px/s | 60 | 20 |
| Kusarigama 1 / 2 / 3 | 7/7/10 | 4/4/8 | 14/14/22 | 1/1/2 | 18/18/30 | 62/62/58 (3 = both sides) | 140/160/260 | 200/200/240 |
| Kusarigama heavy (chain) | 10 | chain 560 px/s, 220 px | 20 | 1 | 25 | — | reel 420 | 160 + snare 300 ×3 |
| Odachi 1 / 2 | 13/15 | 5/6 | 24/30 | 2/3 | 45/60 | 58/62 | 320/420 | 300/340 |
| Odachi heavy (Fault Line) | 22 | 6 | 34 | 2 | 70 + stagger 1.2 s | platform-wide | 260 | 520 |
| Fan 1 / 2 | 4/5 | 3/3 | 10/12 | 1/1 | 20/25 | 34/36 | **300/360** | 140/160 |
| Fan heavy (Gale) | 9 | 4 | 18 | 0 | 30 | 90 cone | 520 + projectile reflect | decoy at +260 px (r 300) |

## 3. Echo Fragments (◈) — the only currency

| Source | ◈ |
|---|---|
| Villain killed (Ch II/III) | 2 |
| Cathedral elite killed (red halo) | 4 |
| Seal broken | 5 |
| Echo Cache prop (hidden, one per room) | 10 |
| Boss (Leviathan / Curator) | 30 |
| Campaign level clear: Ghost / Quiet / Loud | 8 / 5 / 3 |

The total in one Chapter III run is about 150 ◈. Owning everything costs about 330 ◈, which takes about 2 full chapter runs.

## 4. Upgrades (behaviour, not stats)

Bought at an **Echo Shrine** (in-world, `E` to open) or in the **Armory** (main menu).

| Id | Name | Cost | Effect | Requires |
|---|---|---|---|---|
| `ghost_return` | Ghost Return | 20 | A perfect parry emits a free **Whisper** reveal at the hero | — |
| `resonant_parry` | Resonant Parry | 30 | A perfect parry deals 35 poise to **every** enemy within 110 px | — |
| `cold_dash` | Cold Dash | 15 | The dash makes no noise (the landing still does) | — |
| `lingering_echo` | Lingering Echo | 20 | Pulse hold time ×1.6 (the map stays lit longer; noise is unchanged) | — |
| `execution_recovery` | Execution Recovery | 25 | Executions and assassinations heal 1 HP | — |
| `iron_heart` | Iron Heart | 50 | +1 max HP (rare, the only stat upgrade) | — |
| `silent_blade` | Silent Blade | 15 | Kunai light noise ×0.3 | Kunai |
| `snare_chorus` | Snare Chorus | 20 | Echo Snare rings 6 times instead of 3 · **excludes** Reel | Kusarigama |
| `snare_reel` | Iron Reel | 20 | Reel also staggers 1.2 s and deals +1 dmg · **excludes** Chorus | Kusarigama |
| `aftershock` | Aftershock | 25 | Fault Line pulses a second time 0.5 s later | Odachi |
| `tempest` | Tempest | 25 | Gale Redirect decoy goes 2× farther and is louder | War Fan |

The test applied to every upgrade: *after buying it, can the player solve a room differently?*

## 5. Save schema (`user://save.cfg`, section `progression`)

```ini
[progression]
echoes=42                       ; ◈ balance
weapons=["katana","naginata","kunai","kusarigama"]
equipped="kusarigama"
upgrades=["ghost_return","cold_dash"]
caches=["ch3:room_02:cache","ch3:room_02:weapon"]   ; one-shot pickups already taken
stats={"kills":12,"executions":3,"perfect_parries":9,"decoys_heard":4,...}
[awards]
the_unheard=1729771200          ; unix time unlocked
```
