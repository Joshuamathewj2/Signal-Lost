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
- Follow-up (lead request, NOT committed, awaiting review): legacy campaign props recoloured to #000/#FFF/#E00000.
  Locked / hazard = red, interactable = white; colourblind hatch untouched.
  Files: scenes/interactables/{door.tscn, one_way_door.tscn, vent.tscn, keycard.tscn, exit_terminal.tscn, exit_terminal.gd,
  pressure_plate.tscn, pressure_plate.gd, resonance_panel.gd, seal_lock.gd, echo_glyph.gd (+ tier_pips(): whisper 1 / normal 2 / scream 3)};
  scenes/traps/{arrow_trap, ceiling_spikes, falling_rock, fire_trap, floor_spikes, guillotine, rolling_boulder, spear_launcher,
  swinging_blade, wall_blade}.tscn, arrow_trap_projectile.gd, extra_projectile.gd (deflected = white), trap_base.gd (disarmed = grey);
  tests/test_puzzle_glyphs.gd + tests/test_puzzle_live.gd (4 colour asserts + 1 pip check, approved by lead);
  scenes/level/{level_builder.gd (lit solid tint navy -> neutral grey), door_transition.gd (sealed-door reds -> #E00000),
  playground_host.gd (seal counter red -> #E00000)};
  NEW tests/capture_campaign_v3.gd/.tscn -> qa/shots/v3/campaign_*.png, final set of 7 (reviewed):
  campaign_level02_spawn, campaign_level03_spawn, campaign_level08_{spawn, pressure_plate, vent, door, trap_base}.
  (Level 2 / 3 prop close-ups were dropped on purpose: their door glyphs are too small to read at that zoom.)
  Tests after recolour (final): run_tests ALL TESTS PASSED; live test_chapter2 PASS 21, test_chapter3 PASS 47, test_playground PASS 12.
  Untouched as asked: tools/gen_rooms.py, levels/rooms/room_04_catwalks.txt.

## Requests to other lanes
- (all answered: lane A added `interact` = E and the chapter_complete per-chapter retry)
