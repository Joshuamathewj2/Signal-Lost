# SIGNAL LOST v4 — "OVERDRIVE"

- **Status**: Implemented · 2026-10-25
- **Scope**: Chapter III upgrade, not a Chapter IV. Chapter III's final boss was the weakest encounter in
  the game and the chapter was barely harder than Chapter II. v4 fixes both: a new finale boss, four new
  villains, four hidden hero powers, and a story that ties Chapters I–III together and sets up Chapter IV.
- **Sources**: a design session with ChatGPT (summarised in §7) and sprite sheets made in Google Flow
  (Nano Banana 2.1, §6).

## 1. Story — *The Great Listening*

Before the game, the kingdom ran an acoustic network called **the Great Listening**: resonance engines under
every city that found quakes, guided travellers in the dark and let armies talk without light. The Shogun
found it could do more. It could record how people moved, rebuild rooms from their echoes and predict what
anyone inside them would do next. He made it a weapon.

The hero was one of the Shogun's silent guard. While trying to destroy the network, they were caught in its
central engine. Ordinary sound died across the land, and the hero woke able to see only by sonar. They
believe they destroyed the network. They only cut its outer layers.

| Chapter | What happens | Reveal |
|---|---|---|
| I · The Shogun's Signal | Nine guarded sites, each enemy a different way of detecting sound. The Shogun Mech falls. | The Mech was transmitting to something under the capital. |
| II · The Undercroft | Five seals hold the machinery around the Leviathan, the network's old guardian, which now attacks any recognisable signal. | The network keeps a perfect acoustic record of the kingdom, including its people's fighting habits. |
| III · Cathedral of Silence | The network's memory core. The Curator keeps the archive. Under it waits the thing the Cathedral was built to contain: **the Last Listener**, which has been studying the hero's patterns. | The network is rebuilding the whole kingdom from recorded echoes, and it needs the hero's sonar to finish. |
| IV · The World That Remembers *(next)* | After the Last Listener falls, the hero's last pulse comes back from a city that should not exist, and thousands of red outlines turn toward them. | Survivors or replicas? The Shogun's voice returns over the network: real, recorded, or improvising? |

In game: the Chapter III intro, the Sanctum intro, the boss's lines ("THE CURATOR WAS ONLY ITS KEEPER", "THE
WORLD IS LYING", "IT IS NOT DEAD. DO NOT PULSE.") and the Chapter IV teaser on the Chapter III complete screen.

## 2. THE LAST LISTENER (Chapter III finale)

`scenes/enemies/boss_listener.gd` · art `data/manifests/boss_listener.json` · replaces the Curator in the
Sanctum (the Curator scene and its tests stay in the project).

Why it is scarier than the Leviathan: it is bigger (~140 px tall against the Leviathan's ~90 and the hero's
~38), and its attacks punish the hero's own information. Pulsing is no longer free even in a boss fight.

| | Leviathan (Ch II) | Curator (old Ch III) | **Last Listener** |
|---|---|---|---|
| HP / poise | 28 / 260 | 30 / 300 | **44 / 320** |
| Art | sprite sheet | thin procedural lines | **sprite sheet, 1.5× Leviathan** |
| Phase III tells | ×0.75 | — | ×0.8, cooldown 0.45 s |

| Phase | Attacks |
|---|---|
| I · SOMETHING HEARD YOU | **Talon slam** (2 dmg + a floor shockwave you can jump) · **Sound blade** along the floor (jump it) · **Scream** ring (r 200, hits airborne too) |
| II · THE WORLD IS LYING | + **Dead Air** (pulses fail within 300 px for 5 s, red ring) · **Bell rain** (3 bells) · **Unheard Execution**: a white tether to the hero goes taut and red, then a *silent* glide across the arena (2 dmg) |
| III · YOU ARE THE SIGNAL | Opens with the **False Death**: it shatters and fades; after 2 s, or at once if you pulse, it reforms behind you mid-slam (a red mote shows where). Twin sound blades (one from the far wall), 5 bells |
| Always | **Punishment Echo**: a Normal or Scream pulse is answered 0.8 s later by a red ring erupting where you pulsed. Whispers are ignored. Pulse, then move. |

Poise break → 2.2 s stagger, double damage. Phase changes → 1.4 s invulnerable plus a shove.

## 3. New villains

All data-driven (`tools/gen_villains.py` → `data/enemies/*.json` + `scenes/enemies/*.tscn`). Each one answers
sound differently, with its own tell glyph.

| Villain | HP / poise | Signature (JSON flag) | Tell | Counter |
|---|---|---|---|---|
| **Sumo** – Iron Mountain | 12 / 210, hyper-armour | `seismic` + new **`ground_wave`** attack: a shockwave that runs 460 px along the floor and rings the floor as it goes | ≋ + stomp raise | Jump the wave; stay off his floor |
| **Blade** – Twin Fang | 6 / 55 | **`rhythm_parry`**: a frontal light blow on the same beat (±0.14 s) as the last one is turned aside (⟂) and answered with the X-cut. Its clash is loud | ⟂ | Vary your timing, strike from behind, or go heavy (≥ 50 poise) |
| **Speedster** – Red Streak | 5 / 40 | **`echo_sprint`**: blurs to any hero sound within 460 px · `counter_dash` | » (0.4 s) | Stop making noise; it loses you |
| **Electro** – Storm Priest | 8 / 90 | **`conductive`**: a hero pulse within 300 px charges it (ϟ, 4 s); step within 130 px and it discharges (r 130, 2 dmg). New **`pillars`** attack: 3 lightning strikes under you | ϟ + red columns | Don't pulse near it; leave the columns |

New engine pieces: `GroundWave` (`scenes/enemies/ground_wave.gd`), `StVillainAttack` types `ground_wave` and
`pillars`, weight-0 "forced only" attacks, and `BossHazard` with a configurable unit and animations.

## 4. Hidden hero powers

`scenes/player/power_controller.gd` (on every hero) · HUD strip `scenes/ui/power_bar.gd` · saved in
`Progression.powers`. Each power is found once, in a **Power Reliquary** (`scenes/props/ch3/power_cache.gd`),
off the main route in a Chapter III room. A reliquary is a faint red seam until you are within 150 px.

One shared **Resonance** meter (100, +5/s starting 2.5 s after the last use) pays for all four. Only one body
power (armour or giant) can run at a time, and every power costs stealth.

| Key | Power | Cost · time · cooldown | Effect | Stealth cost | Reliquary |
|---|---|---|---|---|---|
| 1 | **Echo Shield** | 25 · 1.5 s · 8 s | Eats one hit (melee or shot); blocked in the first 0.3 s = attacker −60 poise | Raising it rings out (noise r 200) | Nave, in the collapsed floor |
| 2 | **Iron Veil** (armour suit) | 40 · 6 s · 18 s | Every hit loses 1 damage, no knockback | Heavy steps (r 180), no silent takedowns | Foundry, ledge above the bell gate |
| 3 | **Colossus** (giant, Ant-Man style) | 60 · 5 s · 25 s | ×2.2 body and reach, +1 weapon damage, landing stomp (r 90, 2 dmg) | Every step thunders (r 320); needs headroom | Lung, off the west ladder |
| 4 | **Arc Blaster** (chest reactor) | 50 · 0.6 s charge · 10 s | 460 px beam: 3 dmg + 80 poise to every foe in line, bosses included | The charge is heard (r 300); the shot is scream-loud | Bridge, bottom of the chasm |

Award **Overdrive**: find all four. Award **Unheard**: defeat the Last Listener.

## 5. Chapter III difficulty (must be above Chapter II)

| | Chapter II | Chapter III before | **Chapter III v4** |
|---|---|---|---|
| Villains | 14 | 14 | **20** |
| Total villain HP | 66 | 71 | **120** |
| Boss HP | 28 | 30 | **44** (3 phases) |

New placements: Speedster on the Nave's east gallery (it hunts sound in the room that jams loud pulses) ·
Sumo on the Foundry floor among the bells · Blade on the False Corridor's climb · Electro in the Lung's
vent lane · Sumo + Blade on the Bridge's east bank.

## 6. Art pipeline (Google Flow → game)

Seven 2752×1536 sheets made in Google Flow (Nano Banana 2.1), all on pure black in the tri-color palette,
one labelled pose per grid cell: `boss_listener`, `sumo`, `blade`, `speedster`, `electro`, `hero_powers`,
`hero_turnaround` (8 views, 45° apart). Originals are in `assets/sprites/_source/` (names in `ORIGINAL_NAMES.txt`).

```
python tools/gen_v4_atlas.py      # find captions -> grid cells, erase captions + ground lines, write atlas_prep.json
python tools/atlas_prep.py --unit boss_listener --unit sumo ...   # key, slice, pack -> atlases + manifests
python tools/gen_villains.py      # villain JSON + scenes
python tools/gen_rooms_ch3.py     # Chapter III room data
```

`gen_v4_atlas.py` finds the white captions, works out each cell from them (and fills in a caption that touches
art from the grid's column centres), trims stray fragments of neighbouring poses, and splits the turnaround at
its seven emptiest columns.

## 7. The ChatGPT design session: used, adapted, deferred

| Idea | Status |
|---|---|
| "The Last Listener" replaces the Curator; Punishment Echo, Dead Air, Unheard Execution tether, False Death | **Used** (§2). Made physically huge too: the Leviathan works because of its size |
| Echo Theft (fake terrain), Delayed Pulse, Borrowed Footsteps, Stolen Technique | Deferred; the Curator already replays your combo |
| Sumo groundquake, Blade sound-parry, Speedster echo sprint, Electro conduction | **Used** (§3) |
| Shared Resonance meter, costs, cooldowns, stealth drawbacks, one body power at a time | **Used** (§4) |
| Power discovery rooms as mini-tutorials | Partly: reliquaries sit in hidden spots in existing rooms |
| Story: the Great Listening, Chapter IV "The World That Remembers" | **Used** (§1) |
| Unheard Route (secret paths), two endings (Preserve / Sever), Echo Trials challenge mode, adaptive "memory of a run", fragment synthesis | Backlog for Chapter IV |

## 8. Title screen

The menu options moved right (`CenterContainer` anchored 0.46–0.96, same node paths). On the left,
`HeroTurntable` (`scenes/ui/hero_turntable.gd`) turns the hero through 360° on a red sonar pedestal,
cross-fading between the eight turnaround views. Subtitle: **O V E R D R I V E**.

## 9. Tests

- `tests/live/test_v4_overdrive.tscn`: 67 checks covering the menu turntable, Chapter III data, the four
  villains' signatures, the four powers, and every Last Listener phase.
- `tests/run_tests.gd` unit suite passes.
