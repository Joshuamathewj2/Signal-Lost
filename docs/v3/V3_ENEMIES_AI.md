# v3 · Enemies & Adaptive AI

Every rule below is deterministic given the same inputs, and each one is announced by a visible tell.
The 2-attacker token limit (`AttackTokenManager`) is unchanged.

## 1. AcousticMemory — "they learn where you hide"

Every Fighter-driven villain (`EnemyBase` + `data/enemies/*.json`) keeps a short memory of the hero's **pulses** it heard.

| Field | Meaning |
|---|---|
| `pulse_log` | the last 4 heard pulse origins with timestamps |
| `TRIANGULATE_WINDOW` = 8 s | how far back to look |
| `TRIANGULATE_RADIUS` = 120 px | how close 2 origins must be |

**Rule**: if 2 heard pulses within 8 s came from within 120 px of each other, the villain has **triangulated**.
It shows a red `◎` tell for 0.6 s, raises awareness to max, and investigates *that exact spot* at 1.25× speed.
Counter-play: pulse, then move at least 4 tiles before pulsing again, or use a decoy, snare or fan to split the evidence.
A decoy heard between the two pulses resets the log (*enemies cannot tell a beacon from you*).

## 2. Habit counters (per-villain JSON flags)

| Flag | Behaviour | Tell | Counter |
|---|---|---|---|
| `counter_dash: true` | When the hero dashes within 220 px and the villain's `dash` attack is ready, it predicts the exit (hero + facing × 96 px) and dashes *there* | `!` + red tint, 0.35 s | Delay the dash, parry on the ground, or dash *toward* it |
| `seismic: true` | Hears the hero's **land / dash / heavy / fault-line** vibrations through walls when standing on the same floor height (\|Δy\| < 28 px, ≤ 420 px) | `≋` tell | Fight from a different platform; sneak; stay airborne |
| `ricochet: N` | Arrows bounce off walls N times (bounce shown as a white flash) | normal arrow tell | Parry the bounce, keep off-angle |
| `chain` on an attack | After this attack's active frames, the villain chains straight into the named follow-up with telegraph ×0.6 (never < 0.3 s) | The follow-up still flashes red | Do not panic-roll into the second hit |

## 3. Global difficulty pass (Chapter II + III villains)

- Health +1 on every manifest villain, poise +20 %.
- Attack cooldowns ×0.85.
- Chapter II gains chains: Phantom `slash → dash_slash`, Warden `shield_bash → skewer`, Executioner `sweep → cleaver_slam`, Iron Monk `flail_spin → flail_lob`.
- Leviathan HP 24 → 28.

## 4. Chapter III villains — "the Choir" (existing art, new behaviour; marked with a **red halo**)

| Kind | Art | HP / Poise | Weight | New behaviour | Attacks |
|---|---|---|---|---|---|
| `echo_phantom` | phantom | 5 / 45 | light | `counter_dash`, chain slash→dash | slash, double slash, dash slash |
| `bell_warden` | warden | 7 / 95 | medium | frontal guard; **bash → skewer** chain; its shield *rings* when blocked (reveals it, r 160) | thrust, skewer `!`, shield bash |
| `cantor` | archer | 3 / 35 | light | ricochet 1; 3-arrow chord volley | snap shot, chord volley `!`, roll away |
| `seismic_monk` | iron_monk | 7 / 110 | medium | `seismic`; spin → lob chain | flail spin, flail lob, ground pound shockwave |
| `silent_executioner` | executioner | 10 / 170 | heavy | `seismic`, hyper-armour; slam has **no wind-up sound** (visual tell only) | cleaver slam, sweep→slam |

## 5. Boss — THE CURATOR, Keeper of the Last Echo

Procedural vector art: a 3-tile-tall robed silhouette with an organ-pipe spine, a tuning-fork halo and one red eye.
30 HP · 300 poise · boss weight · a stagger gives a 2.2 s window with double damage · each phase change gives 1.4 s of invulnerability and a shove.

| Phase | HP | Rule twist | Attacks (telegraph / active / recovery, s) |
|---|---|---|---|
| **I · Reflection** | 100–66 % | — | **Toll** (0.8/0.2/0.8): bell slam + shockwave r130, 2 dmg · **Chord** (0.6/0.3/0.7): 2-hit sweep reach 92 · **Echo Choir** (0.9/1.0/0.8): splits into 3 identical Curators that all telegraph a dash. The 2 fakes are *echoes*: any sonar wavefront that touches one shatters it (white burst). Only the real one deals damage. Striking an echo shatters it with a shriek that alerts you (no damage) |
| **II · Dead Air** | 66–33 % | **Sonar is jammed arena-wide**: pulses fail with static. The Curator is drawn only by its **red eye** and a red outline that flashes on every footstep (every 0.45 s) | **Silent Lunge** (0.55/0.3/0.7): the tell is an eye flare plus a ring · **Bell Rain** (0.6/–/0.8): 3 bells drop at the hero's x ± 64 with red floor markers 0.9 s before impact · Toll |
| **III · Borrowed Rhythm** | < 33 % | The jam ends. The Curator **replays your last 4 attack inputs**: light → a horizontal slash wave (jump or parry), heavy → a tall wave (dash through), dash → it dashes. The sequence shows as glyphs over its head (`◇` light, `◆` heavy, `»` dash) during a 1.0 s tell, then plays at your original timing (each gap clamped to 0.25–0.6 s) | Rhythm Replay, Toll, Chord, Silent Lunge |

Mashing the same input becomes the fight's main danger in phase III: your own spam turns into a wall of waves.
