# DONE

# STATUS · Lane C (World & Chapter III)

## Done
- Task 1: `SceneRouter.load_playground(room_id, level_json_path)` (empty / unknown room -> JSON start_room).
  `PlaygroundHost`: boss bar title from JSON (`boss_title`, else `boss_name`), "<TITLE> FALLS";
  Progression hooks: `on_seal_broken`, `on_room_cleared_unseen` (no GameState.detected in that seal room),
  `on_boss_defeated(boss_id, damage taken in boss rooms)`, `on_chapter_completed(stats)`;
  stats also carry `detections`, `pulses_loud`, `level_json_path`, `start_room`.
  `PlaygroundRoom`: `Progression.on_enemy_killed(enemy)` per villain death (host-run rooms only); props via PropSpawner.
- Task 2: `scenes/level/prop_spawner.gd` + `scenes/props/ch3/`: dead_zone, bell, bell_gate, ghost_platform,
  resonant_platform, lung_vent, shrine, echo_cache, weapon_cache (+ `ch3_style.gd` helper).
  `PulseCharger.dead_zone_blocking()` (group `dead_zones`, static burst r 260), `NoiseBus.apply_dampers()` (group `noise_dampers`).
- Task 3: background redesign. `scenes/world/bg_sketch.gd` (single-_draw line-art, drift / sway / noise-reactive),
  megacity wireframe towers + red scars + floating fragments (all chapters), wire gantries / shoji / cables (Ch I-II),
  `scenes/world/bg_cathedral.gd` rib vaults, rose window, organ pipes, hanging bells + chains (`;theme=cathedral`).
  Layers dimmed (far x0.62, mid x0.72, near x0.85) so unlit rooms stay dark. LOW quality still skips the near layer.
  `level_root.gd` passes the room theme. Cables jolt on loud NoiseBus events.
  Lanterns recoloured white/red (lantern.tscn/.gd, harmonic_lantern cyan -> red); dust + steam pure white.
- Lane A request: Lingering Echo (`PulseBubble.hold_mult` = 1.6 with upgrade `lingering_echo`).
- Task 4 tests: `tests/test_props_ch3.gd` (unit) + full `run_tests.gd`: ALL TESTS PASSED.
  Live: `test_chapter3` PASS 47 checks, `test_chapter2` PASS 21, `test_playground` PASS 12.
- Task 5: `tests/capture_chapter3.tscn` (windowed) -> `qa/shots/v3/`: ch3_room_0X_{dark,scream}, gimmick close-ups
  (dead zone burst, shrine, bells ringing, gate open + Kusarigama, ghosts exposed, Lung exhale/inhale, bridge ringing,
  Odachi bank), ch2 hub/catwalks with the megacity set.

## Open notes
- `test_chapter3` boss-fight checks auto-skip (note line) until lane B's `scenes/enemies/boss_curator.tscn` exists;
  they then verify the "THE CURATOR" bar title, chapter completion and the curator_slain / cathedral_cleared awards.
- Other campaign interactables still carry legacy off-palette colours (door/one_way_door/vent cyan, keycard yellow,
  pressure plate green, echo_glyph / seal_lock cyan). Out of the Ch III scope; I can recolour them on request.

## Requests to other lanes
- (all answered: lane A added `interact` = E and the chapter_complete per-chapter retry)
