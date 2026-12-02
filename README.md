# SIGNAL LOST

> *You are a tiny robot in an abandoned subterranean facility. The world is pitch black. You see only by emitting sonar pulses, but enemies hear every pulse. Seeing reveals your position.*

A 2D stealth-platformer exploration puzzle game built in **Godot Engine 4.4+** using GL Compatibility renderer and strictly typed GDScript.

---

## 1. Core Mechanics

- **Echolocation & Sonar Waves:** The environment is pitch black. Charge and release acoustic pulses to emit expanding wavefronts that physically illuminate solid terrain, reveal hidden catwalks, and cast hard dynamic shadows.
- **Pulse Tiers & Noise Budget:**
  - **Whisper (Tier 0):** Short 72 px reveal, low noise (43.2 px radius). Completely safe near standard patrols.
  - **Normal (Tier 1):** Medium 200 px reveal, standard noise. Triggers enemy investigation.
  - **Scream (Tier 2):** Massive 560 px reveal, thunderous shockwave (728 px radius). Breaks glass floors and sways lanterns, but alerts all enemies in the sector.
- **Acoustic Enemies:**
  - **Listener:** Floor patrol that tracks sound origin and searches around alert points.
  - **Sentry:** Balcony turret with 40° vision cone, laser targeting, and lethal red projectiles.
  - **Hunter:** Aggressive apex stalker with 3-position sound memory and high sprint speed.
  - **Deaf Brute:** Blind and deaf to airborne pulses, but hears running steps and charges instantly.
- **Interactables & Tools:**
  - **Decoy Beacon (`F` / Button 3):** Thrown acoustic beacon that creates a remote diversion.
  - **Shuriken (`G`):** Ranged sidearm usable with any weapon. Holds 6 stars (one recharges every 1.5 s), soft-aims at the nearest enemy ahead, deals 1 damage and chips poise so a volley staggers a footsoldier for an execution. Shields block frontal stars.
  - **Acoustic Vents:** Intake `V` teleports and amplifies sound to outlet `v`. Mute vent `M` damps pulse noise by 70%.
  - **Keycards & Doors:** Color-coded security terminals, pressure plates, and directional one-way gates.
- **Scoring & Medals:**
  - **Ghost:** Zero Normal or Scream pulses, zero detections.
  - **Quiet:** Zero Scream pulses, at most 1 detection.
  - **Loud:** Completed through any means.

---

## 2. Controls

| Action | Keyboard & Mouse | Gamepad |
|---|---|---|
| **Move Left / Right** | `A` / `D` or `Left` / `Right` | Left Stick / D-Pad |
| **Jump** | `Space` / `W` / `Up` | Bottom Action (`A` / Cross) |
| **Sneak (Silent)** | `Shift` (Hold) | Left Trigger / `L2` |
| **Drop Through Platform** | `S` + `Space` / `Down` + `Jump` | Down + Jump |
| **Charge Sonar Pulse** | `K` (Hold) or `Left Mouse Button` | Right Trigger / `R2` |
| **Quick Scream** | `E` (when enabled in Settings) | Right Shoulder / `R1` |
| **Throw Decoy Beacon** | `F` | Left Shoulder / `L1` or `X` |
| **Throw Shuriken** | `G` | — |
| **Attack / Heavy / Parry / Dash** | `J` / `I` / `K` / `L` | `X` / `RB` / `LB` / `B` |
| **Swap Weapon** | `Q` | D-Pad Up |
| **Shrine (Armory)** | `E` | — |
| **Interact / Terminal** | `E` / `Enter` | Top Action (`Y` / Triangle) |
| **Pause Menu** | `Escape` | `Start` / `Menu` |
| **Restart Level** | `R` | `Select` / `Back` |
| **Debug Overlay** | `F1` (Toggle) / `F2` (Next Page) | — |

---

## 2b. Chapter II — The Undercroft

Pick **CHAPTER II: UNDERCROFT** on the main menu. Six connected rooms, seven new sprite-drawn villains and a finale boss:

- **Break the five seals.** Kill every villain in a room to break its seal (and recover 1 HP). Cleared rooms stay empty.
- **The Sanctum is sealed** until all five are broken; then face **the Leviathan** (three phases: slams and sweeps → floor fractures and energy pillars → shadow clones and sword rain). Break its poise to stagger it; staggered hits deal double damage.
- Red flashing wind-ups mark every attack. A **!** over a villain means the hit is unblockable: dodge it instead of guarding.
- Dying respawns you at the door you entered by. Time, deaths and best time are recorded.

| Villain | Watch for |
|---|---|
| Phantom | dashes in from mid-range after a red tell |
| Warden | shield blocks frontal light hits — strike from behind, or break through with a heavy strike or parry riposte |
| Executioner | cannot be flinched mid-swing; bait the slam, punish the recovery |
| Iron Monk | flail spin hits both sides; lobs the flail at range |
| Blood Archer / Archer | keep their distance; charged arrows are unblockable |
| Acoustic Hunter | hears footsteps — sneak, then strike first |

---

## 2c. v3 "Resonance": Chapter III, the Arsenal, and the Armory

Pick **CHAPTER III: CATHEDRAL OF SILENCE** on the main menu. A buried acoustic research cathedral where each room bends one sonar rule:

| Room | Rule |
|---|---|
| Nave of the Dead Frequency | Loud pulses are jammed in the middle of the nave: whisper, and listen |
| Bell Foundry | Bells ring when struck or sung to; three in one breath open the gate |
| False Corridor | Some ledges are only echoes; pulse from two places to expose them |
| The Lung | Vents breathe: inhale hushes every sound, exhale blasts the floor lane |
| Resonance Bridge | The bridge exists only while it rings |
| Anechoic Sanctum | **The Last Listener** (v4, see 2d), the thing the Curator was keeping |

**Six weapons** (`Q` cycles through the ones you've unlocked, `I` = heavy):

| Weapon | Heavy / trait |
|---|---|
| Katana | Iai heavy; parry → riposte |
| Naginata | Impale; long reach, pierces two |
| Twin Kunai | Throws a kunai; silent takedowns with a 90° rear cone |
| Kusarigama | Chain: reels a foe in, or sticks as an **Echo Snare** that rings lures |
| Odachi | **Fault Line**: the slam runs through the floor, staggering and lighting the whole platform |
| Iron War Fan | **Gale**: shoves foes, turns arrows, throws your sound 260 px away; widest parry |

**Echo Fragments** come from kills, seals, hidden caches, bosses and campaign medals. Spend them at **Echo Shrines** or in the **Armory** on behaviour upgrades: Ghost Return, Resonant Parry, Cold Dash, Lingering Echo, Execution Recovery, Iron Heart, plus weapon-specific ones. The **Awards** screen tracks 20 achievements. Villains now **learn**: pulse twice from the same spot and they triangulate you (`◎`); Phantoms counter your dash; seismic foes feel your landings through the floor.

Design docs: `docs/v3/` (overview, weapons & progression, enemies & AI, Chapter III levels, implementation plan).

---

## 2d. v4 "Overdrive": the Last Listener, four new villains, hidden powers

Chapter III gets harder (20 villains / 120 HP against Chapter II's 14 / 66) and a new finale.

- **The Last Listener** (44 HP, 3 phases): talon slams, sound blades along the floor, a scream ring; then
  **Dead Air** (your pulses die near it), bell rain and the **Unheard Execution** (a white tether goes taut,
  then a silent glide: jump it); then the **False Death**: it shatters, and reforms behind you if you pulse.
  All fight long, a loud pulse is answered by a red ring where you made it. Whisper, or pulse and move.
- **New villains**: **Sumo** (ground wave runs along the floor: jump it) · **Blade** (parries blows struck
  on the same beat: vary your timing) · **Speedster** (sprints at any sound you make) · **Electro** (charged by
  your pulses, drops lightning pillars).
- **Hidden powers**: four Power Reliquaries hide off the main route in Chapter III. All four share one
  Resonance meter, and every one costs stealth.

| Key | Power | Effect |
|---|---|---|
| `1` | Echo Shield | eats one hit; raising it rings out |
| `2` | Iron Veil | armour suit for 6 s: −1 damage per hit, loud steps |
| `3` | Colossus | grow ×2.2 for 5 s: +1 damage, stomp landings, thunderous steps |
| `4` | Arc Blaster | chest-reactor beam, 3 damage to everything in line; the charge is heard |

- **Title screen**: the hero turns 360° on a sonar pedestal; the menu sits on the right.
- **Story**: the Great Listening, and what waits in Chapter IV. See `docs/v4/V4_OVERDRIVE.md`.

## 2e. Zodiac Shadows: a new campaign (fan mode)

**ZODIAC SHADOWS** on the main menu opens a separate campaign map. The Campaign, Chapter II and Chapter III
play exactly as before.

Nine Oni masks jam the world's signal; each mask calls its own kind of **Shadowkhan**, and their master
**Torudo** waits behind them. Ten chapters (one per mask, then Torudo), five rooms each: four Shadowkhan
gauntlets that always outnumber you, then a duel with the mask's bearer. Each fallen bearer brings back
part of the **signal** (shown on the map). All ten chapters are playable; each opens when the one before it is cleared.

| Ch | Mask (bearer) | Shadowkhan | What changes | Stone |
|---|---|---|---|---|
| I | Crimson Oni (Rairakku) | Shadowkhan | the bearer splits into shadow clones | Rooster, Snake |
| II | Violet (Murasaki) | Razorkhan | blade storms; light blinds him | Rabbit |
| III | Yellow (Kiiro) | Batkhan | flyers dive from the dark; light stuns them | Pig |
| IV | Green (Midori) | Sumokhan | stomp waves along the floor; jump or stay high | Dog |
| V | Blue (Ikazuki) | Samuraikhan | guards that only light can crack | Horse |
| VI | Orange (Orenji) | Squidkhan | grabs and squeezes; light makes them let go | Monkey |
| VII | Black (Kuro) | Crabkhan | shells block from the front; tear puddles slow you | Rat |
| VIII | Hundred Legs (Mosugurin) | Minikhan | latch on and eat your battery; a fish lure pulls them off | Sheep |
| IX | Mantis Tribe (Aka) | Mantiskhan | hunt in pairs and pincer you from both sides | Dragon |
| X | The Masked King (Torudo) | all nine | his Shield of Nine turns blows until the Tiger runs; he uses every general's power | Tiger |

- **Full Flash**: keep holding Pulse ~0.7 s *past* a full charge (a white ring fills) and release. The light
  crosses the whole room, breaks the seal on any hidden talisman, and shows you to every villain it touches.
- **Talismans**: twelve zodiac stones, one shared **Chi** meter, each with its own duration and cooldown.
  You start with the Ox; the others are sealed in the dark and only a Full Flash reveals them.

| Key | Stone | Power |
|---|---|---|
| `1` | Ox | strength: stars pierce 3 foes, +1 blade damage |
| `2` | Rooster | levitation: hold Jump to rise, Sneak to sink |
| `3` | Snake | invisibility: light no longer exposes you |
| `4` | Rabbit | super speed |
| `5` | Sheep | astral projection: a spirit scouts and lights silently; your body stands still |
| `6` | Rat | animation: a temple guardian fights beside you |
| `7` | Dragon | combustion: fire burst and burning stars (fire is light: you are seen) |
| `8` | Pig | thermal vision: villains as heat; press again for an eye-beam |
| `9` | Dog | immortality for 4 s (longest cooldown) |
| `0` | Horse | healing over time, twice per room |
| `Z` / `C`, `X` | Monkey, Tiger, any stone | pick a stone, then use it. Monkey: shadow disguise. Tiger: balance (pacifies Shadowkhan, cracks a boss's shield) |

- Story screens, chapter cards and the map always have **SKIP** / **BACK** (Esc, or hold for 1 s). The
  opening story plays once and can be replayed from the map. **Settings → Reduced Flash** dims the white-outs.
- Design and interfaces: `docs/zodiac/ZODIAC_DESIGN.md`, `docs/CONTRACTS.md`. Art pipeline (Google Flow →
  `tools/zodiac/art/` → `assets/zodiac/`, log in `assets/zodiac/GENERATION_LOG.md`): `docs/COORD/LANE_T3.md`.
  Live tests: `test_zodiac_slice`, `test_zodiac_core_fixes`, `test_zodiac_jumps`, `test_zodiac_ch02` … `test_zodiac_ch10`
  (`godot --headless --path . res://tests/live/<name>.tscn`). Rooms are checked for reachability by
  `python tools/zodiac/core/check_rooms.py <chapter>`.
- *Zodiac Shadows is a personal, non-commercial fan project inspired by* Jackie Chan Adventures. *All rights
  to that series belong to their owners; no logos or likenesses from it are used in the game.*

---

## 3. Project Structure

```
vibe-game/
├── autoload/            # Core singletons (GameState, NoiseBus, GameConfig, SaveData, SceneRouter)
├── docs/                # Design specifications, architecture, and task guides
│   ├── ARCHITECTURE.md  # Engine technical architecture & performance budgets
│   ├── BALANCE_LOG.md   # Level completion times, stealth viability & scream utility
│   ├── BUGS.md          # Bug bash resolution registry
│   ├── LEVEL_DESIGN.md  # Level layouts, legend, and solution guides
│   ├── PERF_REPORT.md   # Integrated GPU benchmarking & degrade order metrics
│   └── TASKS.md         # Production tasks and phase progression
├── export/              # Export binaries (Windows & Linux)
├── levels/              # ASCII text level files (level_01.txt - level_08.txt)
├── resources/           # Typed configuration resources (.tres)
├── scenes/              # Game scenes (player, enemies, interactables, sonar, UI, world)
├── shaders/             # Custom GL Compatibility shaders (flat reveal, air waves, post FX)
└── tests/               # Headless automated verification test suites
```

---

## 4. Building & Running

### Running in Godot
1. Open Godot Engine 4.4+ or 4.7+.
2. Import the project using `project.godot`.
3. Press **F5** or click **Play** to run `res://scenes/main/main.tscn`.

### Headless Verification & Testing
Run all 17 automated test suites from the command line:
```powershell
godot --headless --path . -s res://tests/run_tests.gd
```

Chapter II live tests (each exits 0 on pass):
```powershell
godot --headless --path . res://tests/live/test_villains.tscn
godot --headless --path . res://tests/live/test_chapter2.tscn
```

Run static headless syntax & scene check:
```powershell
godot --headless --path . --quit-after 120
```

### Exporting Standalone Binaries
Using the presets defined in `export_presets.cfg`:
```powershell
# Windows 64-bit standalone
mkdir -p export
godot --headless --export-release "Windows Desktop" export/SignalLost.exe

# Linux 64-bit standalone
godot --headless --export-release "Linux/X11" export/SignalLost.x86_64
```

---

## 5. Credits & Licenses

- **Engine:** Godot Engine 4 (MIT License)
- **Typography:** Rajdhani Font Family by Indian Type Foundry (SIL Open Font License 1.1)
- **Audio:** 100% procedurally synthesized in-engine via `SfxLibrary` (zero external audio dependencies)
- **Design & Code:** Developed according to the *Signal Lost* Technical & Production Specification.
