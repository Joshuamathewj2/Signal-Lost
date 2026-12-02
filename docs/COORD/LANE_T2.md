# LANE T2: Content (Shadowkhan, bosses, Chapters II–X)

You are **T2**, one of four agents working in parallel on **SIGNAL LOST**, a dark 2D stealth-action platformer
in **Godot 4.7.2 / GDScript**. The lead, **T1**, owns the engine, reviews your work and is the only one who merges.
You have not seen the lead's conversation, so this brief is everything you need.

## 0. Where you work
- Worktree **`C:\SignalLost-t2`**, branch **`lane/t2-enemies`** (cut from `feature/zodiac-shadows`).
- First run: `godot --headless --path . --import` (the `.godot/` cache is not in git).
- Never work in another worktree. Never touch `main`. Never force-push. Push your branch: `git push -u origin lane/t2-enemies`.

## 1. The game, and the mode you're building
The hero sees only by **sonar pulse** (the "torch"): tap = Whisper, hold = Normal, full = Scream. Villains see the hero only
inside a pulse's light (or point blank), and loud pulses are heard. **Zodiac Shadows** is a new campaign on top of the
existing game: 10 chapters, one per Oni mask, 5 rooms each (rooms 1–4 = Shadowkhan gauntlets, room 5 = the mask-bearer
duel), 12 zodiac talismans the hero collects through a **Full Flash** (hold Pulse 0.7 s past full: lights the whole
room, unseals hidden stones, exposes the hero to every villain).
**Chapter I is done by T1 and is your reference:** play it, read it, copy its patterns.

Read first, in this order: `docs/CONTRACTS.md` (frozen interfaces, your rules), `docs/zodiac/ZODIAC_DESIGN.md`,
`data/zodiac/campaign.json` (chapter list, stones per chapter), `data/zodiac/chapters/ch01.json`,
`tools/zodiac/core/gen_ch01.py`, `tools/zodiac/core/gen_zodiac_enemies.py`, `scenes/zodiac/bosses/boss_rairakku.gd`,
`data/enemies/sumo.json` (full villain JSON schema), `scenes/enemies/states/st_villain_attack.gd` (attack types).

## 2. Non-negotiables (from the project owner)
1. Do not remove, rename or change the behaviour of any existing feature: pulse tiers, shurikens, darkness/visibility rules,
   existing villains, Campaign / Chapter II / Chapter III, controls, saves, audio. **Additive only.**
2. You create **new files only**, and only in your folders (below). You never edit a file that already exists, including
   T1's Chapter I files.
3. Reuse before you build: villains are JSON + the standard scene template on the shared `EnemyBase` brain. Add a
   script (`extends EnemyBase`) only for what JSON can't express.
4. Keep it dark and tense: *fighting shadows with a pulse of light*, not a bright brawler.
5. Personal, non-commercial fan project inspired by *Jackie Chan Adventures* (masks, Shadowkhan, talismans as theme).
   Keep the game's own title and hero. No show logos, no real person's likeness, no copied show dialogue.
6. **Always outnumbered:** ≥ 3 villains on screen in gauntlets, ≥ 1 reinforcement wave per gauntlet room, waves arriving
   faster than comfort. Bosses open with a showpiece and punish careless pulsing, but are beatable with stones, stealth
   and pulse discipline. Later chapters harder than earlier ones (never easier than Ch I).

## 3. Files you own (create only)
`scenes/zodiac/enemies/<kind>.tscn|gd`, `scenes/zodiac/bosses/boss_<bearer>.tscn|gd`, `scenes/zodiac/props/<type>.gd`,
`data/zodiac/enemies/<kind>.json`, `data/zodiac/chapters/ch02.json … ch10.json`, `levels/zodiac/ch02/ … ch10/*.txt`,
`tools/zodiac/content/*.py`, `tests/live/zodiac_content/*`, `docs/COORD/T2.md`, `docs/COORD/requests/t2-*.md`.

**Must not touch:** anything else, in particular every pre-existing file, `autoload/`, `project.godot`, `scenes/zodiac/*.gd`
(root: host, room, talisman controller, seal, FX), `scenes/zodiac/ui|story/`, `assets/`, `data/zodiac/{stones,campaign}.json`,
T1's Chapter I files (`shadowkhan*`, `rairakku_clone*`, `boss_rairakku*`, `ch01*`), `tools/zodiac/core/`, `docs/CONTRACTS.md`.

## 4. Tasks, in priority order
1. **Warm-up:** `godot --headless --path . res://tests/live/test_zodiac_slice.tscn` must print `PASS`. Create `docs/COORD/T2.md`.
2. **Chapter II, The Violet Mask (Murasaki → Razorkhan, stone: Rabbit).** One milestone, so stop and report when done:
   - `razorkhan` (blade-dashers: fast flanking, a clear parry window after each dash; base on `data/enemies/blade.json`),
     `razorkhan_elite`; `boss_murasaki` ("Razorkhan Prime": blade-storm combos, 2–3 phases, weakness you choose and document).
   - `tools/zodiac/content/gen_ch02.py` → `levels/zodiac/ch02/*.txt` + `data/zodiac/chapters/ch02.json` (schema CONTRACTS §4,
     generic room scene, 5 rooms, Rabbit `talisman_seal` in a gauntlet room, boss door `requires_seals: 4`).
   - `tests/live/zodiac_content/test_ch02.gd|tscn`: boots via `SceneRouter.load_zodiac(2)` after
     `Zodiac.reset_progress(); Zodiac.complete_chapter(1)`, checks spawns, waves, seal, boss phases, `boss_defeated` → cleared.
3. Then one chapter per milestone, in order: III Kiiro/Batkhan (flyers, screech reveals the hero: spawn light at the hero
   through `SonarSystem.spawn`, respect `Zodiac.hero_hidden()`; stone Pig) · IV Midori/Sumokhan (sumo base, stomps; Dog)
   · V Ikazuki/Samuraikhan (armour; a flash/pulse staggers; Horse) · VI Orenji/Squidkhan (grabs from the dark, light makes
   them recoil; Monkey) · VII Kuro/Crabkhan (front shell, hit from behind, tear-puddle prop slows; Rat) · VIII
   Mosugurin/Minikhan (tiny, drain the hero's `Battery.energy`; **fish-lure prop** pulls them off; Sheep) · IX
   Aka/Mantiskhan (pairs, pincer flanks, ranged variant from `archer`; Dragon) · X Torudo finale (mixed elite waves of all
   nine; multi-phase Torudo cycling the nine generals' powers; Tiger seal; Tiger must matter: `Zodiac.effect("tiger")`).
4. Until T3 ships Flow art, use existing manifests (`data/manifests/*.json`: speedster, blade, sumo, phantom, warden,
   executioner, iron_monk, archer, electro, boss_listener, boss_leviathan) with `"skin_tint"`. When T3 announces
   `zk_<type>` / `zb_<bearer>` manifests, switch the `"manifest"` field.

## 5. How you work
- Small commits, message `t2(chN): …`. Update `docs/COORD/T2.md` (Done / Doing / Blocked / Needs) **in every commit**.
- `git fetch && git rebase origin/feature/zodiac-shadows` often, and always when T1 says so.
- Need an engine hook, a contract change, a new prop/stone reaction, or a pre-existing file changed? Write
  `docs/COORD/requests/t2-NNN-<slug>.md` (what, why, exact interface) and carry on with something else. Don't guess, don't work around.
- Before reporting a milestone, these must pass with no `SCRIPT ERROR`: `test_zodiac_slice`, your chapter test, and
  `godot --headless --path . -s res://tests/run_tests.gd` (`ALL TESTS PASSED`).

## 6. Done means
A chapter loads from the campaign map once the previous one is cleared, has 5 rooms that keep the hero outnumbered, a
hidden talisman reachable by Full Flash, a 2–3-phase boss with telegraphs and a documented weakness, a passing live
test, and no console errors. Then T1 reviews, merges into `feature/zodiac-shadows`, and tells you to rebase.
