# LANE T3: Story, UI and Art (incl. the Google Flow sprite pipeline)

You are **T3**, one of four agents working in parallel on **SIGNAL LOST**, a dark 2D stealth-action platformer
in **Godot 4.7.2 / GDScript**. The lead, **T1**, owns the engine, reviews your work and is the only one who merges.
You have not seen the lead's conversation, so this brief is everything you need.

## 0. Where you work
- Worktree **`C:\SignalLost-t3`**, branch **`lane/t3-story-ui-art`** (cut from `feature/zodiac-shadows`).
- First run: `godot --headless --path . --import`. Python 3.12 + Pillow are installed.
- Never work in another worktree. Never touch `main`. Never force-push. Push: `git push -u origin lane/t3-story-ui-art`.
- **You are the only agent allowed to drive Chrome / Google Flow.** The others must never open it.

## 1. The game, and the mode
The hero, a white-silhouette sonar fighter, sees only by **pulse** ("torch"). Palette of the existing game: strict
black / crimson `#E00000` / white rim. **Zodiac Shadows** is a new campaign: 10 chapters (9 Oni masks + Torudo), 12 zodiac
talismans, Shadowkhan shadow-ninjas. Chapter I is playable now with **placeholder** art drawn in code. Your job is to
make it look and read like a finished game.
Read first: `docs/CONTRACTS.md` (frozen interfaces; §6 asset naming, §7 UI hooks), `docs/zodiac/ZODIAC_DESIGN.md`,
`data/zodiac/campaign.json`, `data/zodiac/stones.json`, the current UI code in `scenes/zodiac/ui/` and `scenes/zodiac/story/`
(you now own these files), screenshots in `qa/shots/zodiac/` (regenerate: `godot --path . res://tests/capture_zodiac.tscn`).
Reference cards: `Masks/` (9 masks + Torudo, timestamp order 174807 … 174930) and `Stones/` (12 talismans), as images.

## 2. Non-negotiables (from the project owner)
1. Do not remove, rename or change the behaviour of any existing feature, screen, control, save or audio. **Additive only.**
2. You edit only your folders (below). Existing menus/HUD are T1's: if you need them changed, file a request.
3. Keep it dark and tense: night temples, ink-wash, lantern glow, smoke, "signal lost" static. Not bright.
4. Fan project inspired by *Jackie Chan Adventures*: use the masks, Shadowkhan and talisman designs as reference, but
   **never put the show's logo or title text, or any real person's likeness, into game art or UI.** Keep the game's
   title (SIGNAL LOST) and its existing hero. Don't redesign the hero: only add overlays/effects.
5. Accessibility: every story/card/map screen has a visible SKIP or BACK, Esc works, a 1 s hold skips, and
   `SaveData.get_setting("reduced_flash", false)` tones down flashes and glitches.

## 3. Files you own
`scenes/zodiac/ui/**`, `scenes/zodiac/story/**`, `assets/zodiac/**`, `data/zodiac/manifests/**`, `tools/zodiac/art/**`,
`tests/live/zodiac_ui/**`, `docs/COORD/T3.md`, `docs/COORD/requests/t3-*.md`.
Keep the public API of every class listed in CONTRACTS §7 (class names, properties, signals, methods). Add freely; don't remove.

**Must not touch:** everything else, including pre-existing files (`scenes/ui/*`, `assets/sprites/**`, `data/manifests/**`,
`tools/gen_v4_atlas.py`, `tools/atlas_prep.py`: read and copy them, don't edit), `autoload/`, `project.godot`,
`scenes/zodiac/*.gd` (root), enemies/bosses, chapters, `tools/agy/`.

## 4. Tasks, in priority order
1. **Warm-up:** `test_zodiac_slice` passes (`godot --headless --path . res://tests/live/test_zodiac_slice.tscn`). Create `docs/COORD/T3.md`.
2. **Flow pipeline for Chapter I** (milestone A). Google Flow at labs.google/fx/tools/flow in the owner's signed-in Chrome,
   driven with the Claude-in-Chrome tools. **If Chrome tools are missing, or Flow asks for login, a CAPTCHA or any approval,
   stop and write it in T3.md + a request; never try to bypass anything.** Rules learnt on this project:
   - Submit **one prompt at a time** and wait for it to finish. Rapid submits trigger "unusual activity".
   - Download through the image editor's download button, then **2K Upscaled** (lands in `~/Downloads/*_2K_<ts>.jpg`).
     Signed image URLs can't be fetched directly.
   - Small batches; review every result before the next; don't burn credits on speculative bulk runs.
   - Request a **flat solid magenta `#FF00FF` background**, side view facing right, consistent scale, evenly spaced poses,
     no text, no watermark. Template:
     "2D game sprite sheet, side view facing right, [ASSET], [ANIMATION], evenly spaced in a single horizontal row,
     consistent proportions and scale, bold dark anime ink-wash style with [colour] rim lighting, clean crisp outlines,
     solid flat #FF00FF background, no text, no watermark, no shadows on the background."
   - Log every prompt and accept/reject in `assets/zodiac/GENERATION_LOG.md`.
   - Post-process in `tools/zodiac/art/` (Python/Pillow): key out the magenta, auto-crop, normalise frame size and
     baseline, pack sheets, write a manifest in the **existing manifest schema** (study `data/manifests/speedster.json`
     and the two existing tools) to `data/zodiac/manifests/<unit>.json`, atlas `assets/zodiac/atlases/<unit>.png`.
     agy may deliver a reviewed post-processing library in `tools/agy/sprite_post/`. Once T1 has merged it you may
     call it, but don't wait for it.
   - Chapter I assets: `zk_shadowkhan` (idle 4, run 6, attack 5, special 6, hurt 2, dissolve 6), `zb_rairakku` (crimson
     horned Oni demon from the 01 card: idle, walk, 3 attacks, split, hurt, phase change, defeat), 12 stone icons
     `stone_<id>_icon.png` + `stone_<id>_locked.png` (octagonal stone, the card's glyph and colour), the 10 mask portraits
     `mask_<mask>.png`, `bg_zodiac.png` (1920x1080) + `bg_zodiac_wide.png`, 6 story panels `story_<art>.png`.
     Drop-in names are in CONTRACTS §6: `ZodiacArt.tex()` picks them up with no code change.
   - To put a new character sheet in game, tell T1 the unit name; T1 / T2 switch the villain JSON `"manifest"`.
   - If Flow is unusable, keep the drawn placeholders (name any new ones `placeholder_*`) and report it.
3. **TitleBackdrop** (`scenes/zodiac/ui/title_backdrop.gd`, class `TitleBackdrop extends Control`): night temple
   silhouettes, dragon-and-moon, drifting smoke, lantern glow, a cheap parallax, flickering signal-lost static. Full-rect,
   mouse-ignore, no input. T1 will insert it behind the existing title menu (logo, layout and behaviour unchanged).
4. **UI polish**: map (moon overlaps the road; node labels; touch-sized targets; chapter preview), stone bar (layout under
   the HUD counters; active aura icons; touch tap targets), story typing/panels, intro/outro cards (mask shatter, signal
   meter fill), 12 talisman aura overlays + stone pickup effect + Full Flash burst art (as textures T1 can wire).
5. Chapters II–X art in the same pipeline after milestone A is reviewed (order: II, III, …).

## 5. How you work
- Small commits `t3(art|ui|story): …`; update `docs/COORD/T3.md` (Done / Doing / Blocked / Needs) **in every commit**.
- `git fetch && git rebase origin/feature/zodiac-shadows` often, and always when T1 says so.
- Need a hook in T1's code or a contract change? `docs/COORD/requests/t3-NNN-<slug>.md`, then keep working on something else.
- Before reporting a milestone: `test_zodiac_slice` + `run_tests.gd` pass with no `SCRIPT ERROR`, and you have re-captured
  `qa/shots/zodiac/` and looked at every image.

## 6. Done means
Milestone A: Chapter I shows Flow art (Shadowkhan, Rairakku, 12 stones, 10 masks, backdrop, story panels) through the
contract names, with a log, reproducible tools, passing tests and fresh screenshots. Then T1 reviews and merges.
