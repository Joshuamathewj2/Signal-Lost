# v3 Team Contract: 3 Claude Code sessions, one repo, zero clashes

Three Claude Code sessions build SIGNAL LOST v3 **in the same working tree** (`C:\vibe-game`,
branch `step-0-fighter-playground`) at the same time. Read the plan first:
`docs/v3/V3_OVERVIEW.md`, `V3_WEAPONS_PROGRESSION.md`, `V3_ENEMIES_AI.md`, `V3_CHAPTER3_LEVELS.md`, `V3_IMPLEMENTATION_PLAN.md`.

## The 3 lanes

| Lane | Who | Milestones | One-line goal |
|---|---|---|---|
| **A: Lead / Hero & Meta** | the original session | M1 progression, M2 weapons, M3 upgrades, M7 menus/awards UI, M9 integration | The hero's arsenal, upgrades, Armory, Awards, main menu |
| **B: Villains & Boss** | terminal #2 | M4 adaptive AI + Choir villains, M6 The Curator | Harder, smarter enemies and the Chapter III boss |
| **C: World & Chapter III** | terminal #3 | M5 Chapter III props/rooms/host, M8 background redesign | The Cathedral: rooms, gimmicks, backgrounds |

## File ownership (the anti-clash rule)

**Only the owner edits a file.** If you need a change in a file you don't own, message its owner
(`SendMessage`; use `ListAgents` to find them) and write the request in your `STATUS_<lane>.md`. Do not edit the file yourself.
New files are fine as long as they sit inside your own area below.

### Lane A owns
- `autoload/progression.gd`, `data/upgrades.json`, `data/awards.json`, `data/weapons.json`, **`project.godot`** (autoloads, input)
- `scenes/player/**` (player.gd, combat_controller.gd, combat/*, subweapons/*, visuals/*, player_visual.gd, player.tscn), **except `scenes/player/pulse_charger.gd` (lane C)**
- `scripts/combat/**`, `scenes/combat/**`
- `scenes/ui/**` (hud, main_menu, chapter_complete, level_complete, armory, awards, toasts)
- `autoload/save_data.gd`, `autoload/game_state.gd`, `autoload/audio_manager.gd`
- `README.md`, `CHANGELOG.md`, `docs/v3/*.md` (plan docs)
- tests: `tests/test_progression.gd`, `tests/test_weapons_v3.gd`, `tests/live/test_v3_weapons.*`, `tests/test_main_menu.gd`

### Lane B owns
- `scenes/enemies/**` (enemy_base.gd, states/*, visuals/*, components/*, manifest_projectile.gd, boss_leviathan.gd, NEW boss_curator*, NEW acoustic_memory.gd, generated villain .tscn)
- `data/enemies/**`, `data/manifests/**` (read-only unless needed), `tools/gen_villains.py`
- `scenes/level/entity_spawner.gd` (only the `VILLAIN_SCENES` table + spawn helpers)
- `autoload/enemy_registry.gd`, `autoload/attack_token_manager.gd`
- tests: `tests/test_adaptive_ai.gd`, `tests/live/test_curator.*`, `tests/live/test_villains.*`

### Lane C owns
- `scripts/level/playground_room.gd`, `scenes/level/**` **except `entity_spawner.gd` (lane B)**, NEW `scenes/level/prop_spawner.gd`
- NEW `scenes/props/ch3/**`, existing `scenes/props/**`, `scenes/interactables/**`, `scenes/traps/**`
- `scenes/world/**` (background_builder, bg_prop_factory, NEW bg_cathedral.gd), `shaders/**`
- `scenes/sonar/**`, `scenes/player/pulse_charger.gd`, `autoload/noise_bus.gd`, `autoload/pulse_registry.gd`, `autoload/scene_router.gd`
- `data/level.json`, `data/chapter3.json`, `tools/gen_rooms*.py`, `levels/**`, `rooms/**`
- tests: `tests/live/test_chapter3.*`, `tests/live/test_chapter2.*`, `tests/live/test_playground.*`, `tests/test_props_ch3.gd`

Not listed? Ask lane A before touching it.

## Shared contracts (the APIs you can rely on; call them duck-typed and null-guarded)

### `Progression` autoload (lane A, ALREADY EXISTS: `autoload/progression.gd`)
```
Progression.add_echoes(amount: int, reason := "")      Progression.spend_echoes(n) -> bool
Progression.has_weapon(id) / unlock_weapon(id, auto_equip := false) / equip(id)
Progression.has_upgrade(id) -> bool                     Progression.bonus_max_hp() -> int
Progression.take_cache(key) -> bool  (false = already taken)   is_cache_taken(key)
Progression.bump_stat(name, n := 1)                     Progression.unlock_award(id)
Progression.on_enemy_killed(enemy, weapon_id := "")     Progression.on_seal_broken()
Progression.on_boss_defeated(boss_id, damage_taken)     Progression.on_chapter_completed(stats)
Progression.on_room_cleared_unseen()                    Progression.open_armory(from_shrine := false)
signals: echoes_changed, weapon_unlocked, weapon_equipped, upgrade_bought, award_unlocked(id, def), armory_requested(from_shrine)
```
Weapon ids: `katana, naginata, kunai, kusarigama, odachi, war_fan`. Boss ids for awards: `leviathan`, `curator`.
Stats used by awards: `misleads`, `perfect_parries`, `executions`, `assassinations`, `bell_chords`, `kills_<weapon>`.

### Noise tags (lane A emits from the hero, lane B listens)
`NoiseEvent.tag` from the hero: `land`, `dash`, `parry`, `clash` (existing) + NEW `heavy`, `fault_line`, `lure`.
Lures (decoy beacon, Echo Snare, Gale Redirect) use `NoiseEvent.NoiseType.DECOY` and tag `lure`.
**Lane B** counts a villain moving to investigate a `lure` as `Progression.bump_stat("misleads")` and resets that villain's AcousticMemory pulse log.

### Villain contract (lane B provides, lane C spawns)
- Lane B adds kinds `echo_phantom, bell_warden, cantor, seismic_monk, silent_executioner, boss_curator` to `EntitySpawner.VILLAIN_SCENES`.
- Choir villains set `"halo": true` in their JSON (Progression gives 4 ◈ for those).
- `boss_curator.tscn` root: groups `enemies` + `boss`, signal `boss_defeated`, `phase_changed(n)`, a `HealthComponent` child (for the boss bar), `max_health` 30.
- While jamming (phase II) the Curator joins group `jammers` with `jam_radius` (pulse_charger already fails pulses near jammers).
- Echo decoys join group `wave_reactive` and implement `on_wavefront(profile, origin)` (SonarSystem already calls it).

### World contract (lane C provides)
- `SceneRouter.load_playground(room_id: String, level_json_path := "res://data/level.json")`. Lane A's menu calls it with `"ch3_room_01_nave", "res://data/chapter3.json"`.
- `PlaygroundHost` reads `boss_title` from the chapter JSON for the boss bar, and calls `Progression.on_seal_broken()`, `on_boss_defeated(id, dmg)`, `on_chapter_completed(stats)` (stats include `pulses_loud`). `PlaygroundRoom` calls `Progression.on_enemy_killed(enemy)` per villain death in **chapter rooms only**.
- Shrine prop → `Progression.open_armory(true)` (lane A shows the Armory UI on `armory_requested`).
- Weapon cache → `Progression.unlock_weapon(id, true)` + `take_cache("ch3:<room>:weapon")`.
- Bell gate opened in one chord → `Progression.bump_stat("bell_chords")`.

## Git & tooling rules
- **Never** run `git commit`, `git add`, `git stash`, `git checkout`, `git reset`, `git restore`, `git clean`, or any rebase/merge. Lane A commits for everyone at milestones. Read-only git (`status`, `diff`, `log`) is fine.
- Never delete or rename a file you don't own. Never mass-format files.
- Godot: `godot --headless --path . --quit-after 60` to parse-check; `godot --headless --path . -s res://tests/run_tests.gd` for unit tests; live tests via `godot --headless --path . res://tests/live/<name>.tscn`. If another lane's half-finished file breaks the parse, do not fix it: message that lane and test your own files in isolation.
- Data files you generate (rooms, villains) are regenerated from their tool scripts, never hand-edited.

## Status & coordination
- Keep `docs/v3/team/STATUS_<A|B|C>.md` current (only you write yours): done / in progress / blocked / requests to other lanes.
- When you finish a milestone, `SendMessage` lane A ("lead") with a 2–3 line summary and the tests you ran.
- When your lane is completely done and tests pass, write `DONE` at the top of your STATUS file and message the lead.
