# Zodiac Shadows: pre-upgrade audit (2026-12-02)

Snapshot audited: tag `signal-lost-v1-stable` (commit "Backup: Signal Lost v1 stable before
Zodiac Shadows upgrade"). Work branch: `feature/zodiac-shadows`.
Baseline: `godot --headless --path . -s res://tests/run_tests.gd`, **43 suites, ALL TESTS PASSED**.

## 1. Stack, entry point, running

| | |
|---|---|
| Engine | Godot **4.7.2**, GDScript, GL Compatibility renderer, 1920x1080 `canvas_items` stretch |
| Entry | `scenes/main/main.tscn` (`main.gd`): LevelHost / PostFx / HUD / Menus layers, opens `MainMenu` |
| Run | open the project in Godot 4.7 and press F5, or `godot --path .` |
| Tests | headless unit suite `tests/run_tests.gd` (`tests/test_*.gd`), live scene tests in `tests/live/*.tscn` |
| Tools | Python 3.12 + Pillow in `tools/` (room generators, Flow sheet slicer `gen_v4_atlas.py`, `atlas_prep.py`) |
| Web | `export_presets.cfg` (HTML5 export to `build/`), `package.json` for Playwright QA only |

Autoloads (`project.godot`): GameConfig, Palette, NoiseBus, PulseRegistry, AttackTokenManager,
GameState, AudioManager, SceneRouter, SaveData, EnemyRegistry, TrapRegistry, DebugFlags,
DebugBridge, Progression.

## 2. Correction to the brief: there are three play modes, not "two chapters"

| Menu entry | What it is | Runtime |
|---|---|---|
| PLAY CAMPAIGN | 9 "sectors" (`levels/level_01..09.txt`), Shogun Mech boss in sector 9 | `SceneRouter.load_level(i)` → `LevelRoot` |
| CHAPTER II: UNDERCROFT | 6 rooms in `data/level.json`, boss The Leviathan | `SceneRouter.load_playground("room_01_hub")` → `PlaygroundHost` |
| CHAPTER III: CATHEDRAL OF SILENCE | 6 rooms in `data/chapter3.json`, boss The Last Listener (v4 Overdrive) | `load_playground("ch3_room_01_nave", "res://data/chapter3.json")` |

All three stay untouched. Zodiac Shadows becomes a **fourth entry** that reuses the Chapter II/III
room engine.

## 3. How the core works (the brief's terms → this codebase)

**"Torch" = the sonar pulse** (`scenes/player/pulse_charger.gd`, `scenes/sonar/sonar_system.gd`,
`resources/pulses/*.tres`). Hold `pulse` (Space / LMB) and release:

| Brief | In game | Reveal radius | Battery | Cooldown | Loudness |
|---|---|---|---|---|---|
| tap = narrow beam | **Whisper** (charge < 35 %) | small | low | short | 0.4 (sub-threshold) |
| long press = wave | **Normal** (35–85 %) | 350 px | 22 | 0.6 s | 2.0 |
| (exists already) | **Scream** (≥ 85 %, full charge 1 bar) | 700 px | 55 | 3.5 s | 3.0 |

- Releasing spawns a pooled `PulseBubble` (max 6) and a `NoiseEvent` on `NoiseBus`.
- **Visibility rule**: `VisionComponent._check_vision()` only sees the hero when
  `PulseRegistry.player_revealed(pos)` is true (the hero stands inside a live bubble with line of
  sight), or within the villain's short `close_sense`. Villains in turn are drawn in darkness and
  only show inside bubbles. **That is the "neither side sees until light is used" rule.**
- Loud pulses are also *heard* (`HearingComponent` via NoiseBus) → awareness → alert/chase.
- `charge_time` keeps counting past full charge while the button is held. That makes a fourth,
  "Full Flash" tier possible **without changing the three existing tiers**.

**Hero** (`scenes/player/player.tscn`): `PlayerMotor` + `Fighter` locomotion, `HealthComponent`
(HP carried through doors), `Battery` (pulse energy), `PulseCharger`, `CombatController` (katana /
naginata / kunai… combos, parry, takedowns), **shuriken sidearm** (`G`, self-recharging stack,
`subweapons/shuriken.gd`), decoy (`F`), `PowerController` (v4 hidden powers on keys **1–4**,
shared Resonance meter).

**Enemies**: `scenes/enemies/enemy_base.gd` (1 063 lines) + `StateMachine` states
(Patrol / Investigate / Search / Chase / Attack / Return / Stagger), `VisionComponent`,
`HearingComponent`, `Awareness`, `AttackTokenManager` (limits simultaneous attackers).
**Data-driven villains**: `data/enemies/<kind>.json` (health, poise, locomotion, `attacks[]` with
telegraph/active/recovery, `anim_map`, flags like `seismic`, `echo_sprint`, `counter_dash`,
`hyper_armor`, `halo`) + `data/manifests/<unit>.json` (Flow sprite atlas) + a 60-line `.tscn` that
instances `enemy_base.tscn` with `kind = &"<kind>"`. Spawned by name through
`EntitySpawner.VILLAIN_SCENES`.

Archetypes available for reskinning: `sumo` (seismic brute), `speedster` (echo-sprint ninja),
`blade` (dual-blade dasher, x-cuts, parry), `electro` (ranged lightning), `archer`,
`blood_archer`, `acoustic_hunter`, `phantom`, `warden` (shield), `executioner`, `iron_monk`.
Bosses are bespoke `CharacterBody2D` scripts (`boss_leviathan.gd`, `boss_curator.gd`,
`boss_listener.gd`) with `boss_defeated` signal + group `boss` → HUD `BossHealthBar`.

**Rooms / chapters**: `PlaygroundHost` (`scenes/level/playground_host.gd`) loads one room at a
time from a chapter JSON (`rooms{}` → `txt_file` ASCII tile map + `scene_file` 6-line `.tscn` +
`spawns`, `doors`, `enemies`, `props`, `seal`, `boss`). `PlaygroundRoom` spawns villains/props,
emits `room_cleared` / `boss_defeated`. Doors can require N seals. Props are data-driven through
`PropSpawner.SCRIPTS` (dead zones, bells, caches, shrines…). Rooms are generated by
`tools/gen_rooms_ch3.py` (ASCII + JSON + tscn).

**Saves**: one `ConfigFile` at `user://save.cfg`.
`SaveData` owns `settings`, `progress`, `level_N`, `chapter_N`; `Progression` owns `progression`
(echoes, weapons, upgrades, caches, powers, stats) and `awards`, re-loading before every write.
Test runs write `user://save_tests.cfg` instead. **New sections are safe**: unknown sections are
ignored by both owners.

**Assets**: Flow sprite sheets → `assets/sprites/_source/*.jpg` → `tools/gen_v4_atlas.py` +
`atlas_prep.py` → `assets/sprites/atlases/<unit>.png` + `data/manifests/<unit>.json`, played by
`ManifestSprite` / `ManifestVisual`. Palette is strict tri-colour (black / crimson `#E00000` /
white rim). Hero ≈ 38 px tall in world. All villain atlases are crimson silhouettes.

**Performance**: pooled bubbles (6), `sonar_quality` low mode (4 bubbles), `performance_mode`
setting; target 60 fps on GL Compatibility.

## 4. Integration plan (least invasive)

New code lives in **`scenes/zodiac/`, `autoload/zodiac.gd`, `data/zodiac/`, `levels/rooms/zd*`,
`rooms/zodiac/`, `tools/gen_rooms_zodiac.py`**. Existing behaviour is unchanged unless
`Zodiac.active` is true (only while a Zodiac chapter runs).

| Piece | How |
|---|---|
| Mode entry | New `ZODIAC SHADOWS` button on the main menu → `ZodiacMap` (campaign map). Classic modes stay as they are. |
| Chapters | `data/zodiac/campaign.json` (10 chapters meta) + `data/zodiac/chNN.json` (room files in the **existing** PlaygroundHost format), generated by `tools/gen_rooms_zodiac.py`. 5 rooms each; room 5 = boss. |
| Runner | `ZodiacHost extends PlaygroundHost` (override, no edits): attaches talismans to each room's hero, handles waves, Full Flash, outro → map. `ZodiacRoom extends PlaygroundRoom` adds reinforcement **waves**. |
| Talismans | `TalismanController` node added to the hero by ZodiacHost; Chi meter; data in `data/zodiac/stones.json`. |
| Full Flash | 4th tier read from `PulseCharger.charge_time` (hold ≥ full + 0.7 s) on `pulse_released`; no change to the 3 tiers. |
| Hidden stones | New prop `talisman_seal` registered in `PropSpawner.SCRIPTS`. |
| Shadowkhan | New `data/enemies/<kind>.json` + 60-line `.tscn` each, reusing existing manifests with a data `skin_tint` until Flow art lands. |
| Save | New `[zodiac]` section (`version`, stones, chapters cleared, story_seen) written by the `Zodiac` autoload with the same re-load-then-write pattern as Progression. |

**Existing files I expect to touch (all one-line hooks, no behaviour change outside Zodiac):**

| File | Hook | Why |
|---|---|---|
| `project.godot` | `Zodiac` autoload; input actions `talisman_1..0`, `talisman_prev/next/use` (Z / C / X) | Q, E and the mouse wheel are already taken (weapon swap / interact), so the brief's Q/E can't be used. |
| `scenes/ui/main_menu.tscn` / `.gd` | one button + handler | menu entry |
| `autoload/scene_router.gd` | `load_zodiac(chapter)` | spawn ZodiacHost like `load_playground` |
| `scenes/level/entity_spawner.gd` | new villain names in `VILLAIN_SCENES` | spawn by name |
| `scenes/level/prop_spawner.gd` | `talisman_seal` entry | hidden stones |
| `scenes/enemies/vision_component.gd` | `Zodiac.hero_hidden()` → not seen | Snake invisibility |
| `scenes/enemies/visuals/manifest_visual.gd` | optional `skin_tint` from enemy JSON | reskins |
| `scenes/player/power_controller.gd` | v4 powers inert while `Zodiac.active` | keys 1–4 belong to the stones in Zodiac mode |
| `scenes/player/subweapons/shuriken.gd` | `Zodiac.on_shuriken(self)` + optional `pierce` | Ox piercing / Dragon fire stars |
| `scenes/player/player.gd` (`intercept_hit`) | Dog immortality check | invulnerability |
| `README.md`, `CHANGELOG.md` | docs | |

## 5. Design calls made during the audit

- **Keys**: stones on `1 2 3 4 5 6 7 8 9 0` (only while in Zodiac), cycle **Z / C**, use selected **X**
  (Monkey and Tiger have no number key). The brief's Q/E and mouse wheel already swap weapons and interact.
- **Archetype mapping** (reskin, not duplicate): Shadowkhan → `speedster` body, lighter stats;
  Razorkhan → `blade` (its x-cuts *are* razor blades; speedster becomes Shadowkhan); Sumokhan →
  `sumo`; Samuraikhan → `executioner`/`warden` (armour + guard); Batkhan → `phantom` (dashes / jump);
  Mantiskhan ranged variant → `archer`; Crabkhan → `warden` (front shield); Squidkhan →
  `iron_monk` (chain reach); Minikhan → scaled-down `speedster`.
- **Rairakku** is a new boss built on `EnemyBase` (not a 600-line bespoke script), on the
  `boss_listener` art tinted crimson until Flow art exists; clones are 1-HP decoys whose eyes do
  not glint in pulse light.
- **Difficulty**: `data/zodiac/campaign.json` → `difficulty` multiplier on enemy HP and wave
  timers; per-stone numbers in `stones.json`.
- **Art**: no Claude-in-Chrome tools are connected in this session, so Flow can't be driven yet
  (see `assets/zodiac/GENERATION_LOG.md`). The vertical slice ships with clearly named
  procedural/tinted placeholders.
