# Zodiac Shadows: Google Flow generation log

Project: Google Flow "SignalLost - Ch1 Rairakku" (Nano Banana 2.1 image, 16:9, 1376x768 download).
Method: text prompts only. The `Masks/` / `Stones/` reference cards are fan art of a copyrighted show, so they were
**not uploaded** (Flow asks the uploader to confirm rights). Designs are original "in the spirit of" the cards.
Every sheet uses a flat magenta `#FF00FF` background → `tools/zodiac/art/sheet_to_atlas.py` (spec in `units.json`).

| # | Asset (unit) | Prompt (summary) | Result |
|---|---|---|---|
| 1 | `zk_shadowkhan` | Original "shadow ninja": black hooded garb, faceless mask, white slit eyes, black claws, thin crimson rim; 15 poses 3x5 (idle x2, run x3 / ready, knee, flurry x2, slide / dash, hurt, dizzy, kneel, smoke-dissolve), facing right, magenta bg, no text | **Accepted.** Flow still printed captions under row 3 (removed with `erase_below_frac`), and a sparkle mark on pose 14 (inked out with `ink_rects`). Too dark at game scale, so a 7 px crimson outline + lift 22 were baked in. |
| 2 | `zb_rairakku` | Original "Crimson Oni": towering crimson demon, golden curved horns, wild dark mane, red eyes, golden talons, tattered black/red robe, white rim; 15 poses (idle x2, walk x2, wind-up / slam, rake, shadow rush, stomp wave, split into shadows / hurt, dazed, roar, kneel, crumble to smoke) | **Accepted** first try. No captions; sparkle mark on pose 14 inked (dark crimson). Thin white outline (4 px, 55 %). Clones share the art; only the real eyes glint. |
