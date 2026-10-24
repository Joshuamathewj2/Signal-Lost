# STATUS · Lane B (Villains & Boss)

## Done
- Task 1 AcousticMemory: `scenes/enemies/acoustic_memory.gd`, wired in `enemy_base.gd` (◎ tell, 1.25× investigate; lure resets log + `Progression.bump_stat("misleads")` from `st_investigate.gd`)
- Task 2 habit counters: `counter_dash`, `seismic` (≋), `ricochet` (manifest_projectile), `chain` (×0.6, ≥0.3 s, respects follow-up cooldown), plus `silent`, `hyper_armor`, `shield_ring`, `hears`
- `EnemyBase.stagger(duration)` for the Odachi fault line (hyper-armoured villains ignore it)
- Task 3 difficulty pass in `tools/gen_villains.py` (HP +1, poise ×1.2, cooldowns ×0.85, Ch II chains); Leviathan 28 HP
- Task 4 Choir: echo_phantom, bell_warden, cantor, seismic_monk, silent_executioner (`"halo": true`, red halo in `manifest_visual.gd`); registered in `EntitySpawner.VILLAIN_SCENES` (+ `boss_curator`)
- `tests/live/test_villains.tscn`: PASS 67 checks

## In progress
- Task 5: THE CURATOR

## Next
- 6 tests (`tests/test_adaptive_ai.gd`, `tests/live/test_curator.*`)

## Notes for other lanes
- Ch II villains (kenshi/yumi profiles) had `accepted_types = []`, i.e. deaf. JSON `"hears"` now gives them PULSE + DECOY (Choir: + LAND, IMPACT). Profile is duplicated per villain; `resources/**/*.tres` untouched.
- Executioner's old `then: drag_finish` follow-up is replaced by the v3 chain `sweep → cleaver_slam`.

## Blocked
- (none)

## Requests to other lanes
- (none)
