# v3 · Implementation Plan

Rules: typed GDScript; duck-typed collision handlers (Web safety, AGENT_RULES.md); tuning lives in JSON;
generated content is regenerated, never hand-edited; every milestone ends with `run_tests.gd` ALL PASS.

## Milestones

| # | Milestone | New modules | Touched | Test |
|---|---|---|---|---|
| M1 | **Progression core** — Echo Fragments, unlocks, upgrades, stats, awards persisted | `autoload/progression.gd` (`Progression`), `data/upgrades.json`, `data/awards.json` | `project.godot` (autoload), `save_data.gd` (section helpers) | `tests/test_progression.gd` |
| M2 | **Data-driven arsenal** — 6 weapons from `data/weapons.json`; Kunai rework; F conflict fixed; weapon overlay + HUD badge | `scripts/combat/weapon_data.gd`, `scenes/player/combat/weapon_specials.gd`, `scenes/player/subweapons/chain_snare.gd`, `scenes/player/visuals/weapon_overlay.gd` | `weapon_swap.gd`, `combat_controller.gd`, `assassination.gd`, `hud.gd` | `tests/test_weapons_v3.gd` + live `test_v3_weapons` |
| M3 | **Upgrades in play** — Ghost Return, Resonant Parry, Cold Dash, Lingering Echo, Execution Recovery, Iron Heart, weapon upgrades | (inside Progression hooks) | `combat_controller.gd`, `pulse_bubble.gd`, `player.gd` | unit asserts in `test_weapons_v3.gd` |
| M4 | **Adaptive villains** — AcousticMemory triangulation, counter-dash, seismic, ricochet, attack chains, difficulty pass, 5 Choir villains | `scenes/enemies/acoustic_memory.gd` | `enemy_base.gd`, `st_villain_attack.gd`, `manifest_projectile.gd`, `manifest_visual.gd` (halo), `tools/gen_villains.py` | `tests/test_adaptive_ai.gd` |
| M5 | **Chapter III** — props, rooms, host pointed at chapter3.json, rewards | `scenes/level/prop_spawner.gd`, `scenes/props/ch3/*.gd` (bell, bell_gate, ghost_platform, resonant_platform, lung_vent, dead_zone, shrine, echo_cache, weapon_cache) | `playground_room.gd`, `playground_host.gd`, `scene_router.gd`, `pulse_charger.gd` (dead zones), `noise_bus.gd` (dampers) | live `test_chapter3` |
| M6 | **The Curator** | `scenes/enemies/boss_curator.gd/.tscn`, `boss_curator_visual.gd`, `curator_echo.gd`, `rhythm_wave.gd` | `entity_spawner.gd` | live `test_chapter3` boss checks |
| M7 | **Menus & awards UI** — Chapter III entry, Armory, Awards, toasts; dev buttons removed | `scenes/ui/armory_menu.gd`, `scenes/ui/awards_menu.gd`, `scenes/ui/award_toast.gd` | `main_menu.gd/.tscn`, `chapter_complete.gd` | `test_main_menu.gd` updated |
| M8 | **Background redesign** — megacity wireframe, floating fragments, cathedral theme | `scenes/world/bg_cathedral.gd` | `background_builder.gd`, `level_root.gd` (theme header), lantern colours | screenshots `qa/shots/v3/` |
| M9 | **Verification** — full test run, live tests, screenshots, docs/CHANGELOG | — | `README.md`, `CHANGELOG.md` | all |

## Hooks (signals Progression and AwardTracker listen to)

- `HealthComponent.died` on enemies → `Progression.on_enemy_killed(enemy, weapon)`
- `CombatController.parry_success` → perfect-parry stat, Ghost Return, Resonant Parry
- `EnemyBase.executed` / `AssassinationSystem` → executions stat, Execution Recovery
- `PlaygroundHost.seal_broken` / `chapter_completed` → ◈, chapter awards
- `NoiseBus.noise_emitted` with a decoy/snare/fan source heard by a villain → `misleads` stat

## Acceptance checklist

- [ ] Main menu: CONTINUE · PLAY CAMPAIGN · CHAPTER II · CHAPTER III · ARMORY · AWARDS · SETTINGS · QUIT (no dev tools)
- [ ] Q cycles only unlocked weapons; each weapon looks different on the hero and in the HUD
- [ ] Each special works: snare rings 3×, reel pulls, fault line staggers the same floor, gale throws a decoy
- [ ] Shrine opens the Armory; buying deducts ◈ and persists; exclusive upgrades block each other
- [ ] Repeating a pulse from one spot → `◎` and the villain comes to that spot
- [ ] Chapter III: 5 seals → Sanctum opens → Curator 3 phases → victory → save + awards
- [ ] Backgrounds: cathedral set in Ch III, megacity set in Ch I/II; no colour outside the palette
- [ ] `run_tests.gd` ALL PASS; live tests exit 0

## Cut list (if time runs short, cut from the bottom)

1. Post-run noise timeline on the chapter-complete screen
2. Chain sway reacting to noise
3. Rose-window parallax detail
4. Aftershock / Tempest upgrades (keep the base specials)
