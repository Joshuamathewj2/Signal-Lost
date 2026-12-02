# Zodiac Shadows — design notes (T1)

The mode is additive. Classic Campaign (9 sectors), Chapter II and Chapter III are untouched; the
"ZODIAC SHADOWS" menu entry opens the campaign map. Interfaces are in `docs/CONTRACTS.md`.

## §1 Story
The opening story is in `campaign.json` `story`. The hero is the existing nameless sonar fighter. Nine masks jam
signal and light, and each fallen bearer returns signal %: 10 → 90, then 100 after Torudo.
Tone: dark, lantern / ink-wash, *fighting shadows with a pulse of light*. Fan project inspired by *Jackie Chan
Adventures*; no show logos or real likenesses in game art or UI.

## §2 The "torch"
In this game the torch is the sonar pulse: Whisper (tap) / Normal (hold) / Scream (full). **Full Flash** is a fourth tier:
keep holding Pulse `FLASH_EXTRA = 0.7 s` past a full charge (a white ring fills on the hero), then release. A wave of
light crosses the whole room at 700 px/s. It unseals talismans and calls `_on_player_spotted` on every villain it
reaches, unless the hero is hidden (Snake / Monkey / Tiger). It costs the Scream's battery. `reduced_flash` dims the white-out.

## §3 Talismans
Twelve stones (`stones.json`) share one CHI meter (100, +6/s after 2 s). Each stone has its own duration and cooldown, and
the cooldown starts on use. The hero starts with Ox, gets Rooster + Snake in Ch I, and finds one more stone in each chapter after that, with Tiger last.
First pass of all twelve: Ox (pierce/damage), Rooster (hover), Snake (unseen), Rabbit (speed), Sheep (spirit
double + silent light, body frozen), Rat (guardian ally), Dragon (fire burst, exposes you), Pig (heat vision +
eye-beam on second press), Dog (invulnerable), Horse (heal over time, 2 per room), Monkey (small/fast, unseen
until you strike), Tiger (pacify non-bosses, boss double damage).

## §4 Archetype mapping
Shadowkhan ← speedster (3 HP, no echo-sprint). Shadowkhan elite ← blade. Rairakku + clones ← boss_listener art
on the EnemyBase brain. Planned (T2): Razorkhan ← blade, Batkhan ← phantom (dash/jump) + screech, Sumokhan ←
sumo, Samuraikhan ← executioner/warden, Squidkhan ← iron_monk reach, Crabkhan ← warden shield, Minikhan ←
scaled speedster (drains battery; fish lure), Mantiskhan ← archer/blade pairs.

## §5 Hidden stones
`talisman_seal` prop: invisible until a Full Flash reaches it (a faint shimmer every 4 s; strong under Pig), then
it rises and glows; touching it saves the stone. A stone you already own leaves an empty plinth.

## §6 Rairakku (Ch I boss)
30 HP. SHADOW SPLIT on first sight (3 clones), at 66 % (3) and 33 % (4). Only the real Oni's eyes glint where
light reaches them. echo_sprint punishes loud pulses. Tiger doubles damage. The clones dissolve when he falls.
