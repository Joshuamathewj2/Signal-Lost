# Zodiac Shadows: project status (owner T1, updated 2026-12-02)

Integration branch: **`feature/zodiac-shadows`** (cut from tag `signal-lost-v1-stable`, pushed).
Lanes: T1 lead (main dir `C:\vibe-game`), T2 content, T3 story/UI/art, agy support (see `LANE_*.md`).
Contracts: `docs/CONTRACTS.md`. Design notes: `docs/zodiac/ZODIAC_DESIGN.md`. Audit: `docs/zodiac/AUDIT.md`.

## Done (on feature/zodiac-shadows)
- Phase 0: backup commit + tag `signal-lost-v1-stable` pushed, branch, audit.
- Phase 2, data layer: `Zodiac` autoload, `data/zodiac/stones.json`, `campaign.json`, `[zodiac]` save section (v1),
  menu entry `ZODIAC SHADOWS`, campaign map with 10 nodes, signal meter, talisman panel.
- Phase 3, stones: `TalismanController` with Chi, cooldowns, keys 1–0 + Z/C/X, stone bar; **all 12 powers work as a first pass**;
  Ox / Rooster / Snake are the polished ones.
- Phase 4: Full Flash (4th pulse tier, hold 0.7 s past full), `talisman_seal` hidden stones, collection panel.
- Phase 5, Chapter I slice: 5 rooms (`data/zodiac/chapters/ch01.json`, `levels/zodiac/ch01/`) with reinforcement waves;
  Shadowkhan, Shadowkhan elite, Rairakku (3 shadow splits, eye-glint tell, echo-sprint) + clones; opening story,
  intro/outro cards with SKIP; outro → map; signal 10 %.
- Tests: `tests/live/test_zodiac_slice.tscn` (39 checks). Screenshots: `tests/capture_zodiac.tscn` → `qa/shots/zodiac/`.
- Regression at checkpoint: unit suite ALL PASS; Chapter II (21), Chapter III (48), v4 (67), v3 flow (15), playground (12) all pass.

## Half-done
- All art is **placeholder** (drawn masks/stones/backdrop; Shadowkhan and Rairakku are tinted reuses of existing atlases).
  The Flow pipeline belongs to T3.
- Rabbit / Sheep / Rat / Dragon / Pig / Dog / Horse / Monkey / Tiger are first-pass: functional, plain visuals, not tuned.
- Chapter I balance has not been playtested by a human yet. Difficulty multiplier is in `campaign.json`.
- Title/menu background refresh: not started (T3 builds `TitleBackdrop`; T1 hooks it into the menu).

## Since the checkpoint
- Chapter II "The Violet Mask": Razorkhan + elite (blade brain), Murasaki boss (blade storm, light-blind weakness, phase III summons), 5 rooms, Rabbit seal; `tests/live/test_zodiac_ch02.tscn` (19).
- Reachability: `tools/zodiac/core/check_rooms.py` (rise <= 2, gap <= 3) runs in every generator; Chapter I rooms re-laid in 2-tile steps (several ledges, both seal shelves and the altar door were unreachable).
- Google Flow: blocked on Google sign-in in the Playwright browser (no Claude-in-Chrome connection). Waiting for the owner to sign in.

## Remaining (master plan)
- Phase 6: Flow art for Chapter I, then replace placeholders and refresh the background (T3).
- Phase 7: Chapters II–IX + Torudo finale (T2), tuning pass (T1 + T2).
- Phase 8: reduced-flash toggle in Settings (T1, setting key already read), remappable keys, audio hooks per stone,
  perf pass, README / TESTING.md, final regression.

## Decisions not in the master prompt
1. The "torch" is the existing sonar pulse. Full Flash = hold 0.7 s **past** a full Scream charge; it costs the Scream's battery.
2. Stone cycle is **Z / C** with **X** to use, because Q / E / mouse wheel are already weapon swap / interact. Keys 1–4 drive the
   stones in Zodiac runs, and the v4 hidden powers are inert there.
3. Archetype mapping: Shadowkhan ← speedster, elite ← blade, **Razorkhan ← blade** (not speedster: its razor x-cuts fit),
   Rairakku ← EnemyBase + boss_listener art.
4. The Classic menu stays as it is. Zodiac never writes the `chapter_N` save records, so Zodiac chapters can't mark Classic chapters cleared.
5. Talisman cooldowns start on use. Horse: 2 uses per room. Pig: press again for the eye-beam (10 Chi).
6. A chapter is "built" when `data/zodiac/chapters/chNN.json` exists; unbuilt chapters show SEALED on the map.
7. `Masks/` and `Stones/` reference screenshots got a `.gdignore`, so the show's logos never enter the game build.
8. The master prompt's `src/zodiac/...` lanes map onto this Godot layout (CONTRACTS §9).
9. `docs/AUDIT.md` kept its old v1 audit; the new audit is `docs/zodiac/AUDIT.md`, linked from the top of `docs/AUDIT.md`.
