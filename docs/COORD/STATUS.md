# Zodiac Shadows: project status (owner T1, updated 2026-12-03)

Integration branch: **`feature/zodiac-shadows`** (cut from tag `signal-lost-v1-stable`, pushed). `main` untouched.
Lanes: T2 and T3 were removed for not producing work; T1 did all remaining work (see `T1.md`).
Contracts: `docs/CONTRACTS.md`. Design notes: `docs/zodiac/ZODIAC_DESIGN.md`. Audit: `docs/zodiac/AUDIT.md`.

## Done
- Phase 0: backup commit + tag `signal-lost-v1-stable`, branch, audit.
- Phases 2–4: `Zodiac` autoload, `[zodiac]` save section (v1), campaign map (10 masks, signal meter, talisman panel),
  `TalismanController` (12 stones, Chi), Full Flash and `talisman_seal` hidden stones.
- Phase 5–7: **all ten chapters** (`data/zodiac/chapters/ch01`–`ch10.json`, `levels/zodiac/ch01`–`ch10/`), each with a
  new Shadowkhan kind, a bearer boss and its stone(s). Generators `tools/zodiac/core/gen_ch01`–`gen_ch10.py`; villains
  from `gen_zodiac_enemies.py`.
- Finale: Torudo (`boss_torudo.gd`): Shield of Nine (a third of each blow) broken only while the Tiger runs; cycles all
  nine generals' powers; summons capped at 5; phases at 66 / 33 %. The Tiger seal is in Chapter X room 4.
- Ending story (`campaign.json` `ending`), played once on the map after Torudo falls; `ending_seen` saved.
- Phase 6 art: Google Flow sheets for every Shadowkhan and bearer, 10 masks, 12 stones (+ locked), fish lure, the
  title painting (`TitleBackdrop`). Log: `assets/zodiac/GENERATION_LOG.md` (22 entries).
- Platforms: real hero apex measured (88 px); `roomkit.can_move` + `check_rooms.py` enforce reachable 2-tile steps.
- Settings → Reduced Flash.

## Tests (all passing at 00a86dd)
- Unit suite `tests/run_tests.gd`: ALL TESTS PASSED.
- Zodiac live: slice 48, core fixes 21, jumps 9, ch02 19, ch03 21, ch04 16, ch05 19, ch06 17, ch07 20, ch08 25, ch09 18, ch10 24.
- Classic live tests: all pass (Chapter II, Chapter III, v3, v4 Overdrive, playground, villains, interactions…).
- Screenshots: `tests/capture_zodiac*.tscn` → `qa/shots/zodiac/`.

## Known gaps
- No human playtest of Chapters II–X yet; difficulty multiplier lives in `campaign.json`.
- Chapters V/VI and III/VII reuse room geometry (Chapter X has its own); varying them is cosmetic follow-up work.
- Rabbit / Sheep / Rat / Dragon / Pig / Dog / Horse / Monkey are functional first-pass visuals.

## Decisions not in the master prompt
1. The "torch" is the existing sonar pulse. Full Flash = hold 0.7 s **past** a full Scream charge; it costs the Scream's battery.
2. Stone cycle is **Z / C** with **X** to use, because Q / E / mouse wheel are already weapon swap / interact. Keys 1–4 drive the
   stones in Zodiac runs, and the v4 hidden powers are inert there.
3. Archetype mapping: Shadowkhan ← speedster, elite ← blade, Razorkhan ← blade, Mantiskhan ← blade, Sumokhan ← sumo.
4. The Classic menu stays as it is. Zodiac never writes the `chapter_N` save records, so Zodiac chapters can't mark Classic chapters cleared.
5. Talisman cooldowns start on use. Horse: 2 uses per room. Pig: press again for the eye-beam (10 Chi).
6. A chapter is "built" when `data/zodiac/chapters/chNN.json` exists; unbuilt chapters show SEALED on the map.
7. `Masks/` and `Stones/` reference screenshots got a `.gdignore`, so the show's logos never enter the game build. Flow
   prompts are text-only descriptions of original designs; no reference image was uploaded.
8. The master prompt's `src/zodiac/...` lanes map onto this Godot layout (CONTRACTS §9).
9. `docs/AUDIT.md` kept its old v1 audit; the new audit is `docs/zodiac/AUDIT.md`, linked from the top of `docs/AUDIT.md`.
