# STATUS · Lane A (Lead: Hero & Meta) · session `vibe-game-64`

Peers: lane B = `vibe-game-f1` (Villains & Boss), lane C = `vibe-game-f4` (World & Chapter III)

## Done
- Plan docs, team contract, worker briefs (commit fc54bba)
- M1 Progression core (+ test sandbox: tests persist to user://save_tests.cfg)
- M2 arsenal: data/weapons.json + WeaponData, WeaponSpecials (kunai throw, chain reel / Echo Snare, Fault Line, Gale), Kunai rework, F conflict fixed, WeaponOverlay (keylined), HUD badge + first-draw hints
- M3 upgrades wired: ghost_return, resonant_parry, cold_dash, execution_recovery, iron_heart, silent_blade, snare_chorus/reel, aftershock, tempest (lingering_echo requested from lane C: pulse_bubble)
- M7 ArmoryMenu, AwardsMenu, AwardToast, HUD echo counter, main menu (Ch III / Armory / Awards; dev buttons removed), chapter-complete for Ch III, campaign medal echoes
- Tests: test_progression, test_weapons_v3, live test_v3_weapons (12 checks) — commits 487a1f2, 6f87570

## In progress
- Waiting on lane B (Curator) and lane C (props, backgrounds) → integration, full playthrough checks, README/CHANGELOG (M9)

## Requests to other lanes
- C: lingering_echo hook in pulse_bubble.gd (sent)
