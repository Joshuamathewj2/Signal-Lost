# T1 Zodiac Core — Independent Bug Review (agy)

- **Scope:** `git diff signal-lost-v1-stable..HEAD -- autoload scenes scripts` (at commit `5af2299`: `autoload/zodiac.gd`, `scenes/zodiac/**`, and hooks in `autoload/scene_router.gd`, `scenes/enemies/*`, `scenes/level/*`, `scenes/player/*`, `scenes/ui/main_menu.*`, `scripts/core/manifest_loader.gd`).
- **Verification environment:** Godot `4.7.2.stable` headless (`godot_console --headless --path .`).
  - Baseline slice test `res://tests/live/test_zodiac_slice.tscn`: **PASS (39 checks)**.
  - Findings marked **[Verified live]** were reproduced directly in Godot 4.7.2 headless against the real `Main` / `ZodiacHost` / `ZodiacRoom` scenes (using `user://save_tests.cfg`).
- **Areas checked and found clean:**
  - `Engine.time_scale`: `HitStop` uses wall-clock `Time.get_ticks_msec()` on `process_frame`; no Zodiac code modifies `Engine.time_scale`.
  - `StoryPlayer` click / Enter / Space advance: verified live in Godot 4.7.2 that `LMB`, `Space`, and `Enter` all advance panels.
  - `ZodiacHost._on_boss_defeated()` 3 s timer if host is freed early: verified live in Godot 4.7.2 that the freed-node lambda is dropped cleanly without errors.
  - `ManifestVisual` `"skin_tint"` (`sprite.modulate`): verified safe against `ManifestSprite._process` (which only writes `self_modulate`) and `ManifestVisual.set_alert` (which writes parent `modulate`).
  - `Shuriken` pierce double-hit guard (`_pierced[entity]`): correctly suppresses duplicate hits from simultaneous `body_entered` + `area_entered`.

---

## Summary

| Severity | Count | Highlights |
|---|---|---|
| **crash** | 3 | Save-file wipe / boot crash on bad `[zodiac]` values; null deref + orphan leak in `_make_zodiac_prop`; unguarded `GameConfig.data` in `_FlashCharge._draw` |
| **wrong behaviour** | 21 | Spurious `room_cleared` (+Echoes/award) on quit-to-menu; `load_zodiac` reload kills `Zodiac.active`; `carried_chi` 1-room lag + `StoneBar` renamed to `StoneBar2`; pause menu doesn't pause rooms/talismans & strands paused state after outro; wave/clone/Full Flash `on_spotted` leaves enemies in `Patrol`; same-frame double wave spawn; Rairakku `echo_sprint` broken, splits skipped at `phase == 0` or on one-way platforms, clones survive death in i-frames, Tiger double `died`; Dog broken by Dash/Parry; Rabbit+Monkey `run_speed` clobber; Rabbit `dash_speed` no-op; Monkey scale overwritten next frame; Sheep doesn't freeze combat & resurrects dead hero input; `PowerController` catches unowned stone keys `1`–`4`; Dragon/Pig/Monkey edge bugs; outro input leak & false `"FULL FLASH"` ring; `ZodiacMap._busy` softlock; `[progression]`/`[awards]` written in Zodiac runs |
| **perf** | 3 | Per-frame `get_nodes_in_group` + array allocations in `TalismanFx`; ~286 `draw_rect` calls/frame (incl. 16 zero-alpha no-ops) in `ZodiacBackdrop`; unconditional per-frame `queue_redraw()` / allocations on idle UI & FX |

---

## Crash / Save-Corruption Risks

### 1. Save-file wipe on `ConfigFile.load` failure & boot crash on corrupt `[zodiac]` values
- **Location:** `autoload/zodiac.gd:80-104`
- **Severity:** `crash` (on boot) / `wrong behaviour` (save corruption)
- **Failure scenario:**
  1. `save_state()` (`autoload/zodiac.gd:96-104`) calls `f.load(save_path)` and ignores the returned `Error`. If `user://save.cfg` already exists on disk but fails to parse or is momentarily locked (`err != OK and err != ERR_FILE_NOT_FOUND`), `f` stays empty and `f.save(save_path)` overwrites `user://save.cfg` with only `[zodiac]`, destroying all Classic `[settings]`, `[progress]`, `[level_N]`, `[chapter_N]`, `[progression]`, and `[awards]` sections.
  2. `load_state()` (`autoload/zodiac.gd:84, 88, 92`) iterates `f.get_value("zodiac", ...)` without verifying the value `is Array`. If `stones`, `cleared`, or `intros_seen` is corrupted to a non-iterable value (e.g. `null` or `int`), the `Zodiac` autoload fails in `_ready()` on startup.
- **Suggested fix:** Check `var err := f.load(save_path)`; in `save_state()`, abort with `push_error(...)` when `err != OK and err != ERR_FILE_NOT_FOUND` rather than overwriting. In `load_state()`, validate `raw is Array` before iterating (and deduplicate `cleared` and `intros_seen` just like `stones`).

### 2. Null-dereference crash & orphan leak in `PropSpawner._make_zodiac_prop`
- **Location:** `scenes/level/prop_spawner.gd:104-116` (line `108`)
- **Severity:** `crash`
- **Failure scenario:** A room JSON specifies a custom Zodiac prop (`res://scenes/zodiac/props/<kind>.gd`) whose script has a compile error (`load(path)` returns `null`). Line 108 executes `(load(path) as GDScript).new()`, crashing with a null-instance call instead of returning `null`. If the script compiles but extends `Node` instead of `Node2D`, `.new()` allocates an orphan `Node` that `as Node2D` casts to `null` and leaks.
- **Suggested fix:** Bind `var scr := load(path) as GDScript; if scr == null: return null`, create `var obj: Variant = scr.new()`, and if `not (obj is Node2D)`, free `obj` (when `obj is Object and not obj is RefCounted`) and return `null`.

### 3. Null-dereference crash in `_FlashCharge._draw` when `GameConfig.data` is null
- **Location:** `scenes/zodiac/zodiac_host.gd:193`
- **Severity:** `crash`
- **Failure scenario:** `_FlashCharge._draw()` accesses `GameConfig.data.charge_full_time` without null-checking `GameConfig` or `GameConfig.data` (unlike `ZodiacHost.flash_threshold()` on line `76`). If a hero is tested or instanced with `is_charging == true` before `GameConfig.data` is initialized, `_draw()` crashes.
- **Suggested fix:** Guard `GameConfig != null and GameConfig.data != null` (or compute `var full: float = ZodiacHost.flash_threshold() - ZodiacHost.FLASH_EXTRA`).

---

## Wrong Behaviour — State Leaks & Lifecycle Races

### 4. Quitting to Main Menu from an uncleared room spuriously emits `room_cleared` (+5 Echoes & unearned `"the_unheard"` award) **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_room.gd:58-61` (same pattern as `scripts/level/playground_room.gd:126-129`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** Start Chapter I in `zd1_r1_torii` (uncleared, seal room). Trigger the reinforcement wave (`next_wave == waves.size()`, 6 Shadowkhan alive), then quit to Main Menu via Pause Menu (`SceneRouter.return_to_main_menu()` → `ZodiacHost.queue_free()`). In Godot 4, calling `queue_free()` on parent `ZodiacHost` does **not** mark child `ZodiacRoom` as `is_queued_for_deletion()`, and `Node::_propagate_exit_tree()` tears down children bottom-up—so each enemy's `tree_exiting` runs while `ZodiacRoom.is_inside_tree() == true` and `ZodiacRoom.is_queued_for_deletion() == false`. `_on_enemy_down` counts `_alive` down to `0` and emits `room_cleared("zd1_r1_torii")`, calling `PlaygroundHost._on_room_cleared()`. Verified live: quitting from an uncleared room printed `cleared_signals=["zd1_r1_torii"]`, awarded `+5 Echoes`, and unlocked `"the_unheard"` (`false -> true`). If waves have not yet spawned, `spawn_next_wave.call_deferred()` is also queued on the dying room.
- **Suggested fix:** Guard `_on_enemy_down` / `tree_exiting` against ancestor deletion (walk `var n: Node = self; while n != null: if n.is_queued_for_deletion(): return; n = n.get_parent()`) or set an `_exiting: bool = true` flag from `ZodiacHost._exit_tree()` / `ZodiacRoom._notification(NOTIFICATION_PREDELETE)` before teardown.

### 5. Calling `SceneRouter.load_zodiac()` while a `ZodiacHost` is running leaves `Zodiac.active == false` on the new run **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_host.gd:29-39`, `autoload/scene_router.gd:112-129, 156-171`
- **Severity:** `wrong behaviour`
- **Failure scenario:** While a `ZodiacHost` is active, call `SceneRouter.load_zodiac(1)` (e.g., direct chapter reload/switch). `_spawn_scene_instant()` calls `current_level_root.queue_free()` (deferred to frame end) and immediately `host.add_child(new_root)`. The new `ZodiacHost._ready()` calls `Zodiac.begin_run(1)` (`active = true`, `chapter = 1`). At frame end, the old `ZodiacHost._exit_tree()` runs and unconditionally calls `Zodiac.end_run()`. Verified live: after reloading, `Zodiac.active == false` and `Zodiac.chapter == 0` for the entire new run, disabling all Zodiac hooks (`hero_hidden`, `on_shuriken`, `melee_bonus`, Tiger boss damage) and re-enabling v4 powers. Simultaneously, the old room's `TalismanController._exit_tree()` overwrites `TalismanController.carried_chi` after the new host reset it to `-1.0`.
- **Suggested fix:** Have `Zodiac.begin_run(chapter_id, owner_node)` record the active host reference (or monotonic run ID) and have `Zodiac.end_run(owner_node)` ignore calls from a superseded host. Reset `TalismanController.carried_chi = -1.0` on run end only for the active owner.

### 6. `TalismanController.carried_chi` lags one room behind & `StoneBar` is renamed to `StoneBar2` on Room 2+ **[Verified live]**
- **Location:** `scenes/zodiac/talisman_controller.gd:61, 68, 71-88`, `scenes/zodiac/zodiac_host.gd:42-52` (interacting with `scenes/level/playground_host.gd:227-236`)
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. In Room 1 (`chi = 100`), cast Ox (`chi -> 70`) and walk through the door to Room 2. `PlaygroundHost.load_room()` calls `current_room.queue_free()` (deferred) and immediately adds `new_room`; `ZodiacHost.load_room()` immediately adds Room 2's `TalismanController`. Its `_ready()` reads `carried_chi == -1.0` **before** Room 1's `_exit_tree()` runs, so Room 2 starts at **`100.0` chi** (free refill). At frame end, Room 1's `_exit_tree()` writes `carried_chi = 70.0`. Leaving Room 2 with `100.0` chi for Room 3 then drops Room 3's hero to **`70.68` chi** (Room 1's stale chi). Same one-room lag occurs on respawn.
  2. Room 2's `_attach_bar.call_deferred()` runs in idle processing **before** Room 1's `queue_free()` destroys Room 1's `StoneBar` in `HUD`. Because `"StoneBar"` is still a sibling in `HUD`, Godot silently renames Room 2's bar to **`StoneBar2`** (`hud.get_node_or_null("StoneBar")` returns `null`), breaking `docs/CONTRACTS.md §7` (`name = "StoneBar"`).
- **Suggested fix:** Before `super.load_room()` in `ZodiacHost.load_room()`, detach and clean up the outgoing room's `TalismanController` synchronously: save `carried_chi = old_tc.chi`, stop its active effects, and `remove_child` + `queue_free` its `_bar` so the new room starts with accurate chi and owns the `"StoneBar"` node name.

### 7. Pausing does not pause Zodiac gameplay/waves/talismans, and post-boss outro timer fires during Pause Menu **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_host.gd:2, 105, 116, 156-170`, `scenes/zodiac/zodiac_room.gd:75-82`, `scenes/zodiac/talisman_controller.gd:109-114, 123-143, 215-253`
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. `ZodiacHost` inherits `PlaygroundHost._ready()`'s `process_mode = Node.PROCESS_MODE_ALWAYS` (`playground_host.gd:46`). Because `ZodiacRoom` leaves `process_mode = PROCESS_MODE_INHERIT`, opening `PauseMenu` (`get_tree().paused = true`) leaves `ZodiacRoom`, `Player`, `Enemies`, and `TalismanController` all processing (`can_process() == true` verified live for all four). Waves spawn, enemies attack, talisman timers tick down, and pressing `1`–`0` / `Z` / `C` / `X` fires talismans behind the Pause Menu. `cooldown_left()` also uses wall-clock `Time.get_ticks_msec()`, so cooldowns expire while paused.
  2. `do_full_flash()` (`zodiac_host.gd:105, 116`) and `_on_boss_defeated()` (`zodiac_host.gd:156`) call `get_tree().create_timer(...)` with default `process_always = true`. Verified live: pausing right after killing Rairakku still spawns the outro `ZodiacCard` 3 s later over `PauseMenu`, and dismissing the card calls `SceneRouter.show_zodiac_map()` without unpausing—landing on `ZodiacMap` with `get_tree().paused == true`, `PauseMenu.visible == true`, and audio pause-muted.
- **Suggested fix:** Set `process_mode = Node.PROCESS_MODE_PAUSABLE` on `ZodiacRoom` (in `ZodiacRoom._ready()` or `ZodiacHost.load_room()`). Pass `process_always = false` (`create_timer(delay, false)`) in `do_full_flash()` and `_on_boss_defeated()`. Decrement per-stone cooldowns in `_process(delta)` instead of wall-clock `Time.get_ticks_msec()`, guard `TalismanController._unhandled_input()` when paused or a `modal_overlay` exists, and resume `PauseMenu` / clear `get_tree().paused = false` in `SceneRouter.show_zodiac_map()`.

---

## Wrong Behaviour — Enemies, Waves, Full Flash, & Boss Rairakku

### 8. Wave reinforcements, Rairakku clones, and distant enemies hit by Full Flash stay in `Patrol` instead of hunting **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_room.gd:110-113`, `scenes/zodiac/enemies/rairakku_clone.gd:12-13`, `scenes/zodiac/zodiac_host.gd:109-119`
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. `ZodiacRoom.spawn_next_wave()` and `RairakkuClone._ready()` call `awareness.call_deferred("on_spotted")`; `ZodiacHost.do_full_flash()` calls `enemy._on_player_spotted(origin)` (which only sets `last_seen = origin` and `awareness.on_spotted()`).
  2. `Awareness.on_spotted()` only raises `awareness.value` to `1.0`. None of `StPatrol`, `StInvestigate`, `StSearch`, or `StReturn` read `awareness.value`; they only transition to `Chase` when `vision.is_spotted == true` or to `Investigate` when `last_noise` is populated.
  3. Verified live: all 7 living Shadowkhan in `zd1_r3_court` after wave spawn remained in `"Patrol"`, and distant enemies in `zd1_r2_lanterns` after Full Flash (`dist = 1019 px`, `1293 px`) had `awareness = 0.84 / 0.88` yet `vision.is_spotted == false` and stayed in `"Patrol"` (only enemies close enough for regular `VisionComponent` LOS attacked).
  4. In `do_full_flash()` (`zodiac_host.gd:109-119`), `hidden` is evaluated once at release rather than when each delayed timer arrives (up to ~2.5 s later): activating Snake/Monkey right after releasing Full Flash still exposes the hero to distant foes when the wave reaches them.
- **Suggested fix:** Add a helper on `EnemyBase` (e.g., `alert_to(pos: Vector2)`) that sets `last_seen = pos`, `awareness.on_spotted()`, and transitions calm states into `Investigate` (`{"pos": pos, "force": true}`) or sets `vision.last_known_pos = pos` + transitions to `Chase`. Call it for wave spawns (passing current hero pos unless `Zodiac.hero_hidden()`), `RairakkuClone`, and Full Flash (re-checking `not Zodiac.hero_hidden()` inside the timer callback).

### 9. Killing 2+ enemies on the same frame triggers multiple reinforcement waves at once **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_room.gd:85-94, 98-121`
- **Severity:** `wrong behaviour`
- **Failure scenario:** In `zd1_r3_court` (2 waves: `when_alive = 2`, then `when_alive = 1`), reduce `_alive` to `3`, then kill 2 enemies in the same frame (e.g. Dragon burst, Ox piercing shuriken, or cleave). Both deaths execute `_on_enemy_down()` before `next_wave` increments, queueing `spawn_next_wave.call_deferred()` twice. At frame end, Call 1 spawns Wave 1 (`next_wave -> 1`, `_alive -> 4`), and Call 2 immediately spawns Wave 2 too (`next_wave -> 2`, dumping 7 foes simultaneously). Verified live: `next_wave == 2`.
- **Suggested fix:** Guard `_on_enemy_down()` with a `_wave_queued: bool` flag (set `true` when deferring, reset to `false` at the start of `spawn_next_wave()`), and re-verify the wave condition inside `spawn_next_wave()` when triggered by `when_alive`.

### 10. Boss Rairakku's `echo_sprint` never triggers because `"blur_dash"` attack is missing **[Verified live]**
- **Location:** `scenes/zodiac/bosses/boss_rairakku.gd:12` & `data/zodiac/enemies/boss_rairakku.json:9, 83-162` (via `scenes/enemies/enemy_base.gd:1022-1041`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** Hero fires a loud pulse within `ECHO_SPRINT_RANGE` on Rairakku's level. `EnemyBase._try_echo_sprint()` shows the `"»"` tell, starts the `2.4 s` cooldown, and calls `_force_attack("blur_dash", ...)`. `boss_rairakku.json` defines only `"claw_slam"`, `"rake"`, `"shadow_rush"`, and `"shadow_wave"` — no `"blur_dash"` — so `find_attack("blur_dash")` returns `{}` and `_try_echo_sprint()` returns `false` (verified live: `returned=false, _sprint_ready_at>0=true`). Rairakku flashes `"»"` and never sprints.
- **Suggested fix:** Add a `"blur_dash"` attack (e.g., `weight: 0` forced-only dash) in `boss_rairakku.json`, or update `EnemyBase._try_echo_sprint()` to fall back to `atk_state.ready_attack_of_type("dash")` when `"blur_dash"` is absent.

### 11. Boss Rairakku skips all Shadow Splits if damaged before spotting the hero (`phase == 0`) **[Verified live]**
- **Location:** `scenes/zodiac/bosses/boss_rairakku.gd:47-50, 72-74`
- **Severity:** `wrong behaviour`
- **Failure scenario:** Enter `zd1_r5_sanctum` using Snake (found in Chapter I), Monkey, or Tiger—or attack Rairakku from outside his vision cone before `_on_player_spotted()` runs. `_on_boss_damaged()` checks `if phase < SPLITS.size() and phase >= 1 and frac <= float(SPLITS[phase]["at"]):`, which is always `false` while `phase == 0`. Verified live: damaging Rairakku to `5 / 30 HP` (16%) left `phase == 0` and `clones.size() == 0`; he can be killed without ever splitting.
- **Suggested fix:** Drop `and phase >= 1` on line `73` (since `SPLITS[0]["at"] == 1.01`, the first hit at `phase == 0` will immediately trigger the opening Shadow Split).

### 12. Boss Rairakku `_shadow_split()` spawns 0 clones and wastes the phase on one-way platforms or mid-air **[Verified live]**
- **Location:** `scenes/zodiac/bosses/boss_rairakku.gd:78-100, 120-128`
- **Severity:** `wrong behaviour`
- **Failure scenario:** Rairakku (`can_jump: true`) jumps onto either of `zd1_r5_sanctum.txt`'s two one-way platforms (`=====`) or is mid-air when crossing 66% or 33% HP. `_standable()` probes `feet + 8.0` with `q.collision_mask = 1` only (ignoring layer 2 one-way platforms). Every slot fails `_standable()`, `slots` is empty, yet line `82` still increments `phase += 1`, permanently wasting that split. Verified live: on the one-way platform (`is_on_floor == true`) and mid-air, `phase` incremented to `1` and `2` with `clones.size() == 0` both times.
- **Suggested fix:** Use `q.collision_mask = 1 | 2` for the floor probe at `feet + 8.0` (keep mask `1` for the body clearance probe at `feet - 16.0`), and if `slots.is_empty()` (e.g., airborne), raycast straight down onto `1 | 2` to anchor `feet` to the floor below before computing slots (or defer `_shadow_split()` until `is_on_floor()`).

### 13. Rairakku clones in i-frames survive Rairakku's death **[Verified live]**
- **Location:** `scenes/zodiac/bosses/boss_rairakku.gd:151-156`
- **Severity:** `wrong behaviour`
- **Failure scenario:** `RairakkuClone` inherits `HealthComponent.invulnerability_duration = 1.2` from `enemy_base.tscn`. If the player hits a 2-HP clone once (leaving 1 HP and 1.2 s of `is_invulnerable = true`) and kills Rairakku within that window, `BossRairakku._on_died()` calls `hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")` without clearing `hc.is_invulnerable`. `HealthComponent.take_damage()` returns `false` and the clone survives (verified live: `alive_after_boss_died=true`), continuing to attack during the 3 s victory delay.
- **Suggested fix:** Set `hc.is_invulnerable = false` before calling `hc.take_damage(...)` on each clone in `BossRairakku._on_died()`.

### 14. Tiger double-damage on Boss Rairakku emits `health_component.died` twice and clobbers the cause **[Verified live]**
- **Location:** `scenes/zodiac/bosses/boss_rairakku.gd:59-70` (interacting with `scenes/combat/health_component.gd:41-48`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** With Tiger active, hit Rairakku at `2 HP` for `1` damage (`cause = &"combat"`). `HealthComponent.take_damage()` emits `damaged` (line `43`) before checking `current_health <= 0` (line `45`). `_on_boss_damaged()` subtracts `1` again (`current_health -> 0`) and manually calls `health_component.died.emit(&"hit")` (line `68`). When `_on_boss_damaged()` returns, `HealthComponent.take_damage()` sees `current_health <= 0` and emits `died.emit(&"combat")` a second time. Verified live: `died_causes=[&"hit", &"combat"] (count=2)`.
- **Suggested fix:** Remove lines `67–68` (`if health_component.current_health <= 0: health_component.died.emit(&"hit")`); `HealthComponent.take_damage()` already emits `died(cause)` right after `damaged` returns, preserving the true `cause`.

---

## Wrong Behaviour — Talismans (`TalismanController`, `TalismanFx`, & Hooks)

### 15. Dog talisman (4 s immortality) is cancelled after 0.20 s by Dash, Dash Slash, or Parry **[Verified live]**
- **Location:** `scenes/zodiac/talisman_controller.gd:323-326` (interacting with `scenes/combat/health_component.gd:54-57` & `scenes/player/combat_controller.gd:432, 642, 797`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** Activate Dog (`45 Chi`, `30 s` cooldown): `hc._invuln_timer` becomes `4.0`. Press Dash (`L`): `CombatController.handle_dash_input()` calls `health_comp.start_invulnerability(0.20)`, which unconditionally overwrites `_invuln_timer = 0.20` (verified live: `4.0 -> 0.2`). 0.20 s later the hero takes full damage and can die for the remaining ~3.6 s while Dog's golden aura is still drawn. Conversely, ending Dog early via `end("dog")` does not clear `hc.is_invulnerable`.
- **Suggested fix:** Make `HealthComponent.start_invulnerability(duration)` keep `maxf(_invuln_timer, duration)` when `is_invulnerable` is already `true`—or even cleaner, intercept hits via `Zodiac.effect("dog")` inside `Player.intercept_hit()` / `HurtboxComponent` so Dog's lifetime matches `active_left["dog"]` exactly.

### 16. Rabbit + Monkey overlap clobbers `FighterStats.run_speed` **[Verified live]**
- **Location:** `scenes/zodiac/talisman_controller.gd:266-278, 296-301, 330-335, 350-353`
- **Severity:** `wrong behaviour`
- **Failure scenario:** Activate Rabbit (`run_speed: 180 -> 324`, `_saved_stats["run_speed"] = 180`), then activate Monkey (`run_speed: 324 -> 453.6`). If Monkey ends early (e.g., hero attacks while Rabbit still has time left) or Rabbit expires while Monkey is still running, `_restore_stats(["run_speed", ...])` resets `st.run_speed` to `180.0` and deletes `_saved_stats["run_speed"]`, wiping out the other active stone's speed buff. Verified live: `after monkey ends (rabbit still active=true): run_speed=180.0`.
- **Suggested fix:** Snapshot base `FighterStats` values once in `_ready()` and recompute `gravity`, `max_fall_speed`, `run_speed`, `dash_speed`, and `jump_velocity` from the active set (`active_left`) in a single `_apply_stat_mods()` helper whenever any stone starts or stops.

### 17. Rabbit talisman's `st.dash_speed *= 1.5` has no effect on the hero
- **Location:** `scenes/zodiac/talisman_controller.gd:299-301` (vs `scenes/player/combat_controller.gd:54, 590, 833`, `scenes/player/player_motor.gd:139-148`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** Activate Rabbit (`"Run x1.8 and dash x1.5"` in `data/zodiac/stones.json:17`) and press Dash. `PlayerMotor` never drives `Fighter.request_dash()`, and `CombatController._process_dash()` / `_process_dash_slash()` hardcode `const DASH_SPEED: float = 400.0`, completely ignoring `FighterStats.dash_speed`.
- **Suggested fix:** Have `CombatController` read `motor.fighter.stats.dash_speed` (falling back to `DASH_SPEED`) when setting dash velocity.

### 18. Monkey talisman's `Visual.scale = Vector2(0.65, 0.65)` is overwritten to `(1.0, 0.65)` on the next physics frame **[Verified live]**
- **Location:** `scenes/zodiac/talisman_controller.gd:336-338, 354-356` (interacting with `scenes/player/player_visual.gd:186-195, 244-249`)
- **Severity:** `wrong behaviour`
- **Failure scenario:** Activate Monkey (`vis.scale` set to `(0.65, 0.65)`). On the very next physics frame, `PlayerMotor._physics_process()` calls `PlayerVisual.set_facing(facing)`, which sets `scale.x = 1.0` (`player_visual.gd:193`), squashing the hero horizontally to `(1.0, 0.65)` (verified live after 3 frames). Landing from a jump triggers `_play_land_squash()` (`player_visual.gd:249`), tweening `scale` back to `Vector2.ONE` and erasing Monkey's scale altogether.
- **Suggested fix:** Add a `base_scale: Vector2` property (or scale multiplier) on `PlayerVisual` that `set_facing()` and `_play_land_squash()` multiply against instead of hardcoding `1.0` / `Vector2.ONE`.

### 19. Sheep talisman: hero can still dash/attack while frozen, and Sheep expiring after death re-enables dead-body movement **[Verified live]**
- **Location:** `scenes/zodiac/talisman_controller.gd:242-253, 302-309, 357-361, 385-396`, `scenes/zodiac/talisman_fx.gd:110-125`
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. Activate Sheep (`_set_hero_frozen(true)` sets `motor.input_enabled = false` and `charger.set_process(false)`). `CombatController._unhandled_input()` (`combat_controller.gd:144-159`) and `Player._unhandled_input()` (`player.gd:72-76`) never check `motor.input_enabled`, so pressing Dash/Attack/Heavy/Parry/Shuriken/Decoy makes the supposedly frozen body dash across the room and attack (verified live: `combat.current_state == DASHING`). If Rooster is also active, `TalismanController._physics_process()` (`242-253`) also levitates the frozen body when steering the spirit with Jump/Sneak.
  2. If an enemy kills the hero while Sheep is running (`Player.die()` sets `is_alive = false`, `motor.input_enabled = false`, and waits `0.6 s` to respawn), and Sheep expires during that window, `_set_hero_frozen(false)` sets **`motor.input_enabled = true`** and `charger.set_process(true)` on the dead hero (verified live: `false -> true`), letting the corpse move and pulse. `TalismanFx.Spirit` also keeps moving and pulsing while dead.
  3. Activating Sheep while holding Pulse freezes `PulseCharger` with `is_charging == true`, preventing battery regen and leaving `_FlashCharge` visible until Sheep ends.
- **Suggested fix:** In `_set_hero_frozen(true)`, clear `charger.is_charging = false; charger.charge_time = 0.0` and disable `CombatController.set_process_unhandled_input(false)`. In `_set_hero_frozen(false)`, only re-enable motor/charger/combat when `_alive()`. In `TalismanController._process()`, end `"sheep"` (and guard Rooster `_physics_process` & `Spirit._process`) as soon as `not _alive()`.

### 20. `PowerController._unhandled_input` intercepts unowned talisman keys `1`–`4` during Zodiac runs **[Verified live]**
- **Location:** `scenes/player/power_controller.gd:131-135, 157-164`, `scenes/zodiac/talisman_controller.gd:126-133`
- **Severity:** `wrong behaviour`
- **Failure scenario:** In Chapter I (player owns only Ox `[1]`), press `2`, `3`, or `4`. `TalismanController.stone_for_key("2")` searches only `owned()`, returns `""`, and does not mark the event handled. The event falls through to `PowerController._unhandled_input()`, which has no `Zodiac.active` guard, calls `activate("armour")`, and emits `power_denied("armour", "NOT FOUND YET")` (verified live). Meanwhile `TalismanController` produces no `"NOT FOUND YET"` denial feedback for unowned direct hotkeys despite implementing that branch at `talisman_controller.gd:178-179`.
- **Suggested fix:** Add `if Zodiac != null and Zodiac.active and not force_unlocked: return` at the top of `PowerController._unhandled_input()`. In `TalismanController.stone_for_key()`, search `Zodiac.stone_order` instead of `owned()` so pressing `2`–`0` for an unowned stone cleanly invokes `use(id)` → `stone_denied(id, "NOT FOUND YET")` and consumes the input.

### 21. Dragon/Pig/Monkey stone power bugs (contract mismatch, wall bypass, uncapped beam spam, disguise leak)
- **Location:** `scenes/zodiac/talisman_controller.gd:236-239, 400-447`, `scenes/zodiac/talisman_fx.gd:42-49, 137, 148, 189`
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. **Dragon (`400-420`):** `docs/CONTRACTS.md §2` states *"Dragon / Full Flash call `_on_player_spotted(pos)`"* and the banner reads `"they all saw that"`, but `_dragon_burst()` only spawns a `light_burst` and never alerts enemies via `_on_player_spotted` / state transition.
  2. **Pig (`424-447`):** `_pig_beam()` does no wall raycast (hits enemies through solid walls), calls `hc.take_damage()` directly (bypassing `HurtboxComponent`/shields/frontal guard), does not reset `_regen_wait` (Chi keeps regenerating immediately), and has no fire cooldown (rapid taps fire 10 beams instantaneously against any `invulnerability_duration == 0.0` boss). Also lacks `if player == null: return`.
  3. **Monkey (`236-239`):** Disguise only breaks on `attack` / `attack_heavy` (polled in `_process`, so even menu presses break it), not on `ability_secondary` (shurikens) or offensive stones (Dragon/Pig), letting an invisible Monkey clear rooms safely.
  4. **Aura vs death fade (`talisman_fx.gd:44-49`):** If Snake or Monkey ends during `PlayerVisual.play_death()`'s `0.6 s` fade-out, `Aura._process()` snaps `Visual.modulate.a = 1.0`, making the faded corpse pop back into view. Also `Aura._process`/`_draw` and `Spirit._process` (`44, 53, 122`) check `controller != null` without `is_instance_valid(controller)`.
  5. **Guardian (`talisman_fx.gd:137, 148, 189`):** `hp` (`ally_hp = 6`) is written by `TalismanController` but never read (`collision_layer = 0`, no `HealthComponent`/`HurtboxComponent`), making the guardian invincible; its strikes also bypass `HurtboxComponent`.
- **Suggested fix:** Alert foes in `_dragon_burst()` via the shared alert helper. In `_pig_beam()`, raycast layer 1 for wall clipping (like `PowerController._fire_beam()`), route hits through `HurtboxComponent.receive_hit()`, reset `_regen_wait`, add a short cooldown (~0.35 s), and guard `player == null`. Break Monkey disguise in `_unhandled_input()` on `attack`, `attack_heavy`, `ability_secondary`, and offensive stone activation. Guard `Aura._process()` with `is_instance_valid(controller) and controller._alive()`.

---

## Wrong Behaviour — UI, Input Leaks, & Save Contract

### 22. Outro `ZodiacCard` leaks gameplay input to the live hero; `_FlashCharge` shows `"FULL FLASH"` when battery cannot afford Scream
- **Location:** `scenes/zodiac/zodiac_host.gd:156-170, 190-204`, `scenes/zodiac/story/zodiac_card.gd:67-70`
- **Severity:** `wrong behaviour`
- **Failure scenario:**
  1. `ZodiacHost._on_boss_defeated()` spawns the outro `ZodiacCard` on layer 90 while the room remains unpaused. `ZodiacCard._unhandled_input()` only consumes `ui_cancel` and `pause`, so movement, attacks, shurikens, pulses, and talisman hotkeys (`1`–`0`, `Z`, `C`, `X`) all leak straight to the live hero behind the outro card—violating `docs/CONTRACTS.md §7` (*"no input leaks to gameplay"*).
  2. Holding Pulse with less battery than Scream requires (or while Scream is on cooldown) still fills `_FlashCharge` to 100% and pulses `"FULL FLASH"` (`zodiac_host.gd:190-204`), because `_draw()` never checks `PulseCharger.get_affordable_tier(2, energy) == 2` or `cooldowns[2] <= 0.0`. Releasing then fails to trigger Full Flash.
- **Suggested fix:** Consume all keyboard/mouse events in `ZodiacCard._unhandled_input()` while active (and pause the room cleanly on outro). In `_FlashCharge._draw()`, check Scream affordability and cooldown before drawing the Full Flash ring/label.

### 23. `ZodiacMap._busy` permanently deadlocks the map if `SceneRouter.load_zodiac()` returns early
- **Location:** `scenes/zodiac/ui/zodiac_map.gd:125-158`, `autoload/scene_router.gd:112-114`
- **Severity:** `wrong behaviour`
- **Failure scenario:** `ZodiacMap.start_chapter(id)` sets `_busy = true` (line `145`) before calling `SceneRouter.load_zodiac(id)`. If `SceneRouter.is_transitioning` is `true`, OR if a chapter marked `cleared` in save data has no built JSON (`status(id)` at lines `128–133` returns `"cleared"` before checking `is_chapter_built(id)`), `load_zodiac()` returns silently without transitioning. `_busy` stays `true` forever, locking out `Esc`, `BACK`, `REPLAY STORY`, and all chapter nodes.
- **Suggested fix:** Have `SceneRouter.load_zodiac()` return `bool` indicating whether the transition started, and reset `_busy = false` in `ZodiacMap.start_chapter()` on `false`. Check `Zodiac.is_chapter_built(id)` before allowing replay of a `"cleared"` node.

### 24. Zodiac runs write Classic `[progression]` and `[awards]` save sections (contradicts `docs/CONTRACTS.md §5`) **[Verified live]**
- **Location:** `scenes/zodiac/zodiac_host.gd:147-148`, `scenes/zodiac/zodiac_room.gd:47, 55`, inherited `scenes/level/playground_host.gd:185-188`
- **Severity:** `wrong behaviour`
- **Failure scenario:** `docs/CONTRACTS.md §5` states *"Classic sections (`settings`, `progress`, `level_N`, `chapter_N`, `progression`, `awards`) are never written by Zodiac code"*. Yet killing Shadowkhan, clearing Zodiac rooms, and defeating Rairakku invoke `Progression.on_enemy_killed()`, `Progression.on_seal_broken()`, `Progression.on_room_cleared_unseen()`, and `Progression.on_boss_defeated()` (confirmed in `test_zodiac_slice.tscn` output: `echoes +2 (kill) ... +5 (seal) ... +30 (boss) -> 49`), writing Echoes, lifetime stats, and Classic awards (`the_unheard`, `perfect_stillness`) to `user://save.cfg`.
- **Suggested fix:** Either suppress `Progression` writes in Zodiac mode (remove line `148` in `zodiac_host.gd` and override `_reward_kill` / `_on_room_cleared` in `ZodiacRoom` / `ZodiacHost`), or explicitly amend `docs/CONTRACTS.md §5` if shared Echoes/awards are intended.

---

## Performance (`perf`)

### 25. Per-frame `get_nodes_in_group` & heap allocations in `TalismanFx` (`Thermal`, `Guardian`, `Spirit`)
- **Location:** `scenes/zodiac/talisman_fx.gd:78-94, 119, 171`
- **Severity:** `perf`
- **Failure scenario:**
  - `Thermal._draw()` (`78–94`) calls `get_tree().get_first_node_in_group(&"player")` and `get_tree().get_nodes_in_group(&"enemies")` every frame, and inside `for k in range(3):` constructs a new 3-element `[Color(...), Color(...), Color(...)]` array **3× per enemy per frame**.
  - `Guardian._physics_process()` (`171`) calls `get_tree().get_nodes_in_group(&"enemies")` every physics tick (60 Hz).
  - `Spirit._process()` (`119`) calls `get_tree().get_first_node_in_group(&"player")` every frame even though it holds `controller`.
- **Suggested fix:** Promote `Thermal`'s palette to `const COLORS: Array[Color]`, pass `player` references into `Thermal` and `Spirit` from `TalismanController`, and read `EnemyRegistry.living_enemies` (or throttle target scans to ~10 Hz) in `Guardian`.

### 26. `ZodiacBackdrop._draw()` issues ~270 scanline `draw_rect` calls + 16 invisible zero-alpha `draw_rect` calls every frame
- **Location:** `scenes/zodiac/ui/zodiac_backdrop.gd:68-75`
- **Severity:** `perf`
- **Failure scenario:** At 1920×1080, `ZodiacBackdrop._draw()` runs every frame and issues `1080 / 4 = 270` separate `draw_rect()` calls for scanlines (`lines 68–71`), plus a dead vignette loop (`lines 72–75`) issuing **16 `draw_rect()` calls with `Color(0, 0, 0, 0.0)`** (invisible no-ops). When `StoryPlayer` or `ZodiacCard` sits over `ZodiacMap`, two `ZodiacBackdrop` instances execute concurrently (~572 wasted draw calls/frame).
- **Suggested fix:** Remove lines `72–75` (or give them real vignette alpha), replace the scanline loop with a single tiled 1×4 `ImageTexture` (`draw_texture_rect(..., true)`) or shader, and pause/hide `ZodiacMap`'s backdrop while a modal child (`StoryPlayer`/`ZodiacCard`) covers it.

### 27. Unconditional per-frame `queue_redraw()` & allocations on idle UI / FX nodes
- **Location:** `scenes/zodiac/zodiac_host.gd:66-73, 186-188`, `scenes/zodiac/talisman_fx.gd:42-50`, `scenes/zodiac/bosses/boss_rairakku.gd:173-180`, `scenes/zodiac/talisman_seal.gd:90-94`, `scenes/zodiac/ui/stone_bar.gd:34-37, 43`, `scenes/zodiac/ui/zodiac_map.gd:233-235`
- **Severity:** `perf`
- **Failure scenario:**
  - `_FlashCharge._process` redraws every frame even when not charging; `Aura._process` redraws every frame with zero active stones; `_EyeGlint._process` calls `queue_redraw()` even when `visible == false`; `TalismanSeal._process` redraws every frame even when `TAKEN` (static line) or between 4 s shimmers; all 10 `ZodiacMap._MaskNode` controls redraw every frame even though only the 1 selected node pulses.
  - `StoneBar._draw` allocates a fresh `controller.owned()` array and re-parses hex strings (`Color.from_string`) for every stone every frame; `ZodiacHost._process` overwrites `_status_label.text` (already formatted by `super._process`) and iterates `campaign.chapters` in `Zodiac.signal_percent()` every frame.
- **Suggested fix:** Guard `queue_redraw()` behind active/visible state changes (e.g., redraw `_FlashCharge` only while charging, `Aura` only while `not active_left.is_empty()`, `_EyeGlint` only when `visible`, `TalismanSeal` only while shimmering/unsealed, `_MaskNode` only when `sel` or state changes). Cache `ZodiacHost`'s status text per integer second + room/signal, and cache stone colors/owned list in `StoneBar`.

---

## Out-of-scope note observed during headless verification
- Loading Chapter I Room 3 (`zd1_r3_court`) logs an engine error in debug builds: `ERROR: LevelRoot: validation errors in res://levels/zodiac/ch01/zd1_r3_court.txt: ["Width 54 exceeds max 48"]` (`scenes/level/level_root.gd:36`, from `levels/zodiac/ch01/zd1_r3_court.txt` / `data/zodiac/chapters/ch01.json:233`).
