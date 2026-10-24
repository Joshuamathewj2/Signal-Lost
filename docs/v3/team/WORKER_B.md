# You are LANE B: Villains & Boss (SIGNAL LOST v3)

You are one of 3 Claude Code sessions building v3 in the same repo at the same time.
1. Read `docs/v3/team/TEAM.md` (ownership + contracts). It is **binding**: edit only lane B files, never commit.
2. Read `docs/v3/V3_ENEMIES_AI.md` (your spec), then skim `V3_OVERVIEW.md` and `V3_IMPLEMENTATION_PLAN.md`.
3. Create `docs/v3/team/STATUS_B.md` and keep it current.
4. Lead = lane A (the session that launched you). Lane C = World & Chapter III. Use `ListAgents` + `SendMessage` to talk to them.

## Codebase facts you need (already verified)
- Villains = `scenes/enemies/enemy_base.gd` (732 lines; `_on_heard`, `_on_bus_noise` reacts to hero tags `dash`/`parry`, `intercept_hit`, `_shield_raised`, `mark_attack_active`, `dodge_away`, `enemy_data` from `data/enemies/<kind>.json`) + `states/st_villain_attack.gd` (data-driven attacks: melee/lunge/dash/spin/shockwave/projectile/reposition, `pick_attack`, phases TELEGRAPH→ACTIVE→RECOVERY) + `visuals/manifest_visual.gd` (ManifestSprite art, `show_tell(text)`) + Fighter locomotion.
- `tools/gen_villains.py` writes `data/enemies/<kind>.json` and `scenes/enemies/<kind>.tscn`. The JSON `"manifest"` key = art unit; it currently equals the kind. **Add an optional per-spec `"manifest"` override** so `echo_phantom` can use the `phantom` art, etc. Regenerate with `python tools/gen_villains.py`.
- `scenes/enemies/manifest_projectile.gd` = arrows (add ricochet).
- `scenes/enemies/boss_leviathan.gd` (461 lines) is the template for a boss: Action enum state-machine, ATTACKS dict, `_strike`, `_shockwave`, phase change with invulnerability + shove, stagger window = double damage, `boss_defeated` signal, groups enemies+boss, `EnemyRegistry.register_enemy(self)`. `BossHazard` helpers (`pillar`, `clone_dash`) exist.
- Hero hits: `HurtboxComponent.receive_hit(hitbox)`, so parry/guard/clash all apply. Use a `VillainHitbox` configured from an attack dict (see the Leviathan).
- Sonar: `SonarSystem` calls `on_wavefront(profile, origin)` on nodes in group `wave_reactive` when a pulse wavefront reaches them. `PulseCharger` fails pulses within `jam_radius` of nodes in group `jammers`.
- Pulses heard by villains arrive as `NoiseEvent` type `PULSE` (source = player) through `HearingComponent` → `EnemyBase._on_heard(event, strength)`. Hero action tags arrive in `_on_bus_noise`.
- The tri-color palette is strict: `#000000`, `#FFFFFF`, `#E00000`.

## Your tasks (in order)
1. **AcousticMemory** (`scenes/enemies/acoustic_memory.gd`, RefCounted or Node owned by EnemyBase): pulse log of the last 4 heard player pulses. Triangulate rule from the spec (2 pulses ≤ 120 px apart within 8 s → `◎` tell via `show_tell`, awareness to max, investigate that spot at 1.25× speed). A heard `lure` (DECOY type or tag `lure`) resets the log, and if the villain goes to investigate it, call `Progression.bump_stat("misleads")` (null-guard `Progression`).
2. **Habit counters** as JSON flags handled in enemy_base / st_villain_attack: `counter_dash`, `seismic` (listen for hero tags `land`, `dash`, `heavy`, `fault_line`; same floor height |Δy|<28 px, ≤ 420 px, ignores walls, `≋` tell), `ricochet: N` on projectile attacks, `chain: "<attack name>"` on attacks (follow-up telegraph ×0.6, min 0.3 s).
3. **Difficulty pass + chains** for the Chapter II roster in `gen_villains.py` (HP +1, poise +20 %, cooldowns ×0.85, chains listed in the spec). Leviathan max_health 24 → 28.
4. **The Choir**: `echo_phantom`, `bell_warden` (shield ring reveal on block), `cantor`, `seismic_monk`, `silent_executioner` via gen_villains (with `"halo": true`). Draw the **red halo** in `manifest_visual.gd` when `enemy_data.halo` is set (a thin #E00000 ring behind the head, self-lit/unshaded so it reads in darkness). Register all of them in `EntitySpawner.VILLAIN_SCENES`.
5. **THE CURATOR** (`scenes/enemies/boss_curator.gd/.tscn` + procedural visual + echo decoy + rhythm wave): follow spec §5 exactly. Phase II jam: join group `jammers` (`jam_radius` = 2000), leave it in phase III. Echoes: group `wave_reactive`, shatter in `on_wavefront`. Borrowed Rhythm: record hero attack inputs (listen on NoiseBus for the hero's `attack`/`heavy`/`dash` tagged events, or poll the hero's `CombatController` state) and replay the last 4 with glyph tells. Register `boss_curator` in VILLAIN_SCENES. Visual: procedural line-art (Polygon2D/Line2D/_draw), unshaded material, 3 tiles tall, organ-pipe spine, tuning-fork halo, one red eye. It must be readable in pitch black.
6. **Tests**: `tests/test_adaptive_ai.gd` (unit: triangulation, decoy reset, chain timing floor, ricochet count) and `tests/live/test_curator.tscn/.gd` (spawn in a flat arena: 3 phases reachable via damage, jammer group in II only, echoes shatter on_wavefront, boss_defeated fires; exit code 0 on pass). Also make sure the existing `tests/live/test_villains.tscn` and `run_tests.gd` still pass.
7. Message the lead after each of tasks 2, 4 and 5, and when everything is DONE.

Quality bar: every new attack has ≥ 0.3 s red telegraph; no randomness that can't be read; typed GDScript matching the surrounding style.
