# You are LANE C: World & Chapter III (SIGNAL LOST v3)

You are one of 3 Claude Code sessions building v3 in the same repo at the same time.
1. Read `docs/v3/team/TEAM.md` (ownership + contracts). It is **binding**: edit only lane C files, never commit.
2. Read `docs/v3/V3_CHAPTER3_LEVELS.md` (your spec), then skim `V3_OVERVIEW.md` and `V3_IMPLEMENTATION_PLAN.md`.
3. Create `docs/v3/team/STATUS_C.md` and keep it current.
4. Lead = lane A (the session that launched you). Lane B = Villains & Boss. Use `ListAgents` + `SendMessage` to talk to them.

## Already done for you
- `tools/gen_rooms_ch3.py` → `levels/rooms/ch3_room_0*.txt`, `rooms/Ch3_*.tscn` (with `level_json_path = res://data/chapter3.json`), and `data/chapter3.json` (rooms, doors, spawns, villains, **props**). The room geometry respects the hero's limits (rise ≤ 2 tiles, gap ≤ 3). Rooms carry `;theme=cathedral`.
- Villain kinds used in chapter3.json (`echo_phantom`, `cantor`, `bell_warden`, `seismic_monk`, `silent_executioner`, `boss_curator`) are being built by lane B. Until they exist, `EntitySpawner.spawn_villain` just warns, so rooms still load.

## Codebase facts you need (already verified)
- `scenes/level/playground_host.gd`: runs a chapter from `level_json_path` (export, default `res://data/level.json`), seals, HP carry, respawn at entry door, boss bar binding (`_bind_boss_bar` hard-codes the title "THE LEVIATHAN"; read `boss_title` from the JSON instead), chapter-complete screen, `SaveData.save_chapter_result`.
- `scripts/level/playground_room.gd` (extends `LevelRoot`): doors from JSON, spawns `enemies`, `room_cleared` / `boss_defeated` signals. Add **props** spawning via a new `scenes/level/prop_spawner.gd`.
- `autoload/scene_router.gd`: `load_playground(room_id)` instantiates `playground_host.tscn` with props `{"initial_room": room_id}`. Extend it to `load_playground(room_id, level_json_path := "res://data/level.json")`. Lane A's main menu will call it for Chapter III.
- `scenes/level/level_root.gd` calls `BackgroundBuilder.build(background_root, map_px, data.seed)`. `LevelData.headers` has the `;key=value` headers (use `theme`).
- `scenes/world/background_builder.gd` + `bg_prop_factory.gd` (Parallax2D layers far/mid/near; current art = grey filled pillars, shoji screens, cranes, fans, cables). The look is dull and grey. Redesign per spec §4: megacity wireframe + red scars + floating fragments for all chapters, and the cathedral set for `theme=cathedral`. The yellow hanging lanterns seen in rooms break the tri-color rule (probably the `~` interactable in `scenes/interactables/`); recolor them to white/red.
- Sonar: `SonarSystem` calls `on_wavefront(profile: PulseProfile, origin: Vector2)` on nodes in group `wave_reactive`. `PulseProfile` has a tier (check `resources/pulses/*.tres`: whisper / normal / scream) and `hold_time`. `SonarSystem.spawn(profile, origin)` makes a reveal bubble; `GameConfig.pulse_for_tier(t)` gets a profile. `PulseCharger._release_pulse` already fails pulses near group `jammers`; add **dead zones** there (group `dead_zones`, `max_tier`, `contains(point)`), emitting a static noise burst (r 260) on failure.
- `NoiseBus.emit_noise(event)`: add a generic **damper** hook. Nodes in group `noise_dampers` with `dampen(event) -> float` multiply `event.loudness`/`radius` (the Lung's inhale = ×0.15 within 280 px).
- Tiles are 32 px. Physics layers: 1 world, 2 one_way, 3 player, 4 enemy, 5 interactable. A one-way platform = StaticBody2D on layer 2 with `one_way_collision`.
- Hero hits: the hero `HitboxComponent` (an Area2D child of the player, `is_active`). Bells must ring when it overlaps them while active. Hero damage: the player's `HurtboxComponent.receive_hit(area)`, or `HealthComponent.take_damage(n, knockback, cause)`.
- Palette strict: `#000000`, `#FFFFFF`, `#E00000`. Use unshaded CanvasItemMaterial for anything that must read in darkness.

## Your tasks (in order)
1. `SceneRouter.load_playground(room_id, level_json_path)`. The host reads the JSON's `boss_title`; the host calls the Progression hooks from TEAM.md (seal, boss with damage taken, chapter completed with `pulses_loud` = Normal+Scream pulses during the run, room cleared unseen if no detection happened in that room → `Progression.on_room_cleared_unseen()`). PlaygroundRoom calls `Progression.on_enemy_killed(enemy)`. These rewards apply to Chapter II as well.
2. `prop_spawner.gd` + `scenes/props/ch3/`: `dead_zone`, `bell`, `bell_gate`, `ghost_platform`, `resonant_platform`, `lung_vent`, `shrine` (E / `interact` → `Progression.open_armory(true)` + heal to full once per visit), `echo_cache` (key `ch3:<room_id>:<id>`, +10 ◈), `weapon_cache` (key `ch3:<room_id>:weapon`, `Progression.unlock_weapon(id, true)`, banner via `hud.show_tutorial_prompt`). Rules and numbers are in spec §2. All visuals are procedural tri-color line-art; give each prop a clear silhouette.
3. Background redesign (spec §4): `bg_cathedral.gd` + changes to `background_builder.gd`/`bg_prop_factory.gd` + theme read in `level_root.gd`. Keep the LOW-quality degrade (skip near layer). Recolor the yellow lanterns.
4. Tests: `tests/test_props_ch3.gd` (unit: bell chord window, ghost exposure rule, resonant timing, lung cycle phases, dead zone tier check) and `tests/live/test_chapter3.tscn/.gd` (boot the host on chapter3.json, walk the rooms via `load_room`, assert props spawn, the sanctum door is sealed until 5 seals, clearing the rooms opens it; exit code 0). Re-run `tests/live/test_chapter2.tscn` and `test_playground.tscn`: Chapter II must not regress.
5. Capture screenshots of each Ch III room and a Ch II room with the new background into `qa/shots/v3/` (run with a window, not headless; see `tests/capture_chapter2_flow.gd` for the pattern).
6. Message the lead after tasks 2 and 3, and when everything is DONE.
