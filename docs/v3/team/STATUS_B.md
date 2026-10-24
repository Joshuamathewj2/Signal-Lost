DONE

# STATUS · Lane B (Villains & Boss)

## Done
- Task 1 AcousticMemory: `scenes/enemies/acoustic_memory.gd`, wired in `enemy_base.gd` (◎ tell, 1.25× investigate; lure resets log + `Progression.bump_stat("misleads")` from `st_investigate.gd`)
- Task 2 habit counters: `counter_dash`, `seismic` (≋), `ricochet` (manifest_projectile), `chain` (×0.6, ≥0.3 s, respects follow-up cooldown), plus `silent`, `hyper_armor`, `shield_ring`, `hears`
- `EnemyBase.stagger(duration)` for the Odachi fault line (hyper-armoured villains ignore it)
- Task 3 difficulty pass in `tools/gen_villains.py` (HP +1, poise ×1.2, cooldowns ×0.85, Ch II chains); Leviathan 28 HP
- Task 4 Choir: echo_phantom, bell_warden, cantor, seismic_monk, silent_executioner (`"halo": true`, red halo in `manifest_visual.gd`); registered in `EntitySpawner.VILLAIN_SCENES`
- Task 5 THE CURATOR: `boss_curator.gd/.tscn`, `visuals/boss_curator_visual.gd` (procedural, unshaded), `curator_echo.gd`, `rhythm_wave.gd`, `curator_bell.gd`; registered as `boss_curator`
- Task 6 tests: `tests/test_adaptive_ai.gd` (in run_tests: ALL PASS), `tests/live/test_curator.tscn` PASS 33 checks, `tests/live/test_villains.tscn` PASS 67 checks

## Verification (2026-10-24)
- `run_tests.gd`: ALL TESTS PASSED (42 suites, incl. test_adaptive_ai)
- live: test_curator 33 ✓ · test_villains 67 ✓ · test_chapter2 21 ✓ · test_playground 12 ✓ · test_v3_weapons 12 ✓ · test_chapter3 47 ✓ · interactions 16 ✓
- Curator visual checked in a windowed run in the dark (`test_curator.tscn -- --shots=<dir>`): echoes identical, Dead Air = eye only, glyphs ◆ » ◇ ◇, bell markers, low/tall waves
- Follow-up (lead request): NEW `tests/live/test_habits.tscn` PASS 29 checks — counter_dash (predicted exit, 0.35 s ! + red tint, dashes toward it, needs dash off cooldown), seismic (land / heavy felt through a wall on the same floor, not from a 64 px higher platform, not airborne), triangulation (2 pulses 90 px / <8 s → ◎ + investigate the origin at 1.25×; 200 px apart or a lure between → nothing)
- Fixes found by it: Investigate no longer overwrites the ◎ / ≋ tell; ManifestVisual showed the literal word "question" for the `?` tell (now `?`)
- Screenshots: `qa/shots/v3/curator_p1.png` (Echo Choir), `curator_p2.png` (Dead Air: eye only + Bell Rain markers), `curator_p3.png` (Borrowed Rhythm glyphs ◆ » ◇ ◇)
- Re-run after the fixes: run_tests ALL PASS · test_villains 67 ✓ · test_curator 33 ✓

## Curator API (for lane C host / lane A)
- `boss_curator.tscn` root `BossCurator`: groups `enemies` + `boss`; signals `boss_defeated`, `phase_changed(n)`, `echoes_spawned(list)`, `rhythm_started(kinds)`; `HealthComponent` 30 HP; `BOSS_ID = "curator"`
- Phase II: in group `jammers` with `jam_radius = 2000`; leaves it in phase III and on death
- It does NOT call `Progression.on_boss_defeated` itself (host does, per TEAM.md)
- HUD prompts on phase change via `hud.show_tutorial_prompt(text)` if present (same as the Leviathan)

## Notes for other lanes
- Ch II villains (kenshi/yumi profiles) had `accepted_types = []`, i.e. deaf. JSON `"hears"` now gives them PULSE + DECOY (Choir: + LAND, IMPACT). Profile is duplicated per villain; `resources/**/*.tres` untouched.
- Executioner's old `then: drag_finish` follow-up is replaced by the v3 chain `sweep → cleaver_slam`.
- Unit tests that use game classes can't run standalone with `-s` (autoloads missing at compile); run them through `run_tests.gd`.

## Blocked
- (none)

## Requests to other lanes
- (none)
