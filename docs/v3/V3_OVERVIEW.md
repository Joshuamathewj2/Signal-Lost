# SIGNAL LOST v3 — "RESONANCE" · Overview

- **Status**: Approved plan · 2026-10-24
- **Scope**: an extension of the existing game, not a rewrite. Chapters I and II, the Fighter layer, NoiseBus,
  sonar and the ASCII room pipeline stay exactly as they are; v3 builds on top of them.
- **Read next**: [V3_WEAPONS_PROGRESSION.md](V3_WEAPONS_PROGRESSION.md) · [V3_ENEMIES_AI.md](V3_ENEMIES_AI.md) ·
  [V3_CHAPTER3_LEVELS.md](V3_CHAPTER3_LEVELS.md) · [V3_IMPLEMENTATION_PLAN.md](V3_IMPLEMENTATION_PLAN.md)

## 1. Vision

> *Sound was your sight. Now it is your weapon, your map and your currency.*

In v1/v2 sound was a **cost**: pulse to see, pay with exposure. v3 turns sound into a **tool you can shape**:
chain anchors that keep ringing, a greatsword whose slam runs through the floor, a fan that throws your noise
somewhere else, bells that route sound across a room, bridges that only exist while they resonate — and a boss
that steals your pulses and replays your own combo back at you.

## 2. What changes (headline features)

| # | Feature | Pillar served | Why it is novel |
|---|---------|---------------|-----------------|
| 1 | **Chapter III — Cathedral of Silence** (6 rooms, 5 seals) | Vertical escape-room | Each room bends one sonar rule: jammed pulses, ringing bells, ghost geometry, breathing vents, resonant bridges |
| 2 | **The Curator** (3-phase boss) | Acoustic asymmetry | Attacks the player's *information*: fake echoes, a sonar blackout, then your own combo replayed |
| 3 | **3 new weapons** (Kusarigama, Odachi, War Fan) + Kunai rework | Lethal deliberate combat | Every weapon manipulates sound differently, not just numbers |
| 4 | **Resonance progression** — Echo Fragments, Echo Shrines, Armory | Mastery | Upgrades change *behaviour* (Ghost Return, Cold Dash…), never +5 % stats |
| 5 | **Adaptive villains** — AcousticMemory, counter-dashers, seismic sensing, combo chains, ricochet arrows | Fair determinism | Enemies punish habits (pulsing from the same spot, dashing the same way) with readable tells |
| 6 | **Awards** — 16 achievements, Awards screen, unlock toasts | Replay | Rewards *how* you play: silence, deception, parries, speed |
| 7 | **Background redesign** — vanishing megacity, floating architecture, cathedral theme | Tri-color legibility | Architecture drawn as white line-work with red structural scars; no new colours |

## 3. What is cut / fixed

| Item | Decision | Reason |
|------|----------|--------|
| *Sprite Atlas Preview* and *Combat Arena* on the main menu | **Removed from the menu** (scenes kept for devs) | Dev tools in a player-facing menu |
| `F` fired **both** the decoy and a kunai throw | **Fixed**: `F` = decoy only; the kunai throw becomes the Kunai's heavy | Input conflict, double action |
| Kunai as "Katana but faster" | **Reworked** into the silent assassin (silent kills, wider rear cone, thrown heavy) | It needs a role of its own |
| Weapons looked identical with sprite art | **Weapon overlay** drawn on the hero for every non-katana weapon + HUD badge | Players could not tell weapons apart |
| Yellow lantern glow / grey filled pillars in backgrounds | **Restyled** to white line-work + red | Broke the tri-color rule |

Rejected outright: procedural levels, loot rarity, crafting, durability, PvP, dialogue trees, voice acting.

## 4. Pillar check

1. **Acoustic asymmetry** — every new mechanic either *makes* sound (bells, anchors, fault line) or *moves* it (fan, lung vents).
2. **Lethal deliberate combat** — new weapons have clear startup/recovery; villains gain chains and feints but keep ≥ 0.3 s red tells.
3. **Vertical escape-room** — Chapter III rooms are puzzles first, arenas second.
4. **Tri-color** — all new art is procedural `#000/#FFF/#E00000` line-work.
5. **Fair determinism** — adaptive behaviour is shown with a dedicated tell (`◎` triangulated, `!` counter).

## 5. Success criteria

- Chapter III is playable start to finish from the main menu; the Curator can be beaten; the victory screen saves.
- 6 weapons: each can be unlocked, equipped and upgraded, and each has its own sound interaction.
- At least 10 upgrades; Echo Fragments are earned in all three chapters.
- At least 16 awards that unlock in play and persist in `user://save.cfg`.
- `run_tests.gd` ALL PASS plus new live tests (`test_v3_weapons`, `test_chapter3`) PASS; screenshots in `qa/shots/v3/`.
