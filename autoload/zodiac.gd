extends Node

## Zodiac (Zodiac Shadows campaign, docs/zodiac/ZODIAC_DESIGN.md)
## The campaign's one persistent layer and its runtime switchboard:
##   - definitions: data/zodiac/stones.json (12 talismans), data/zodiac/campaign.json
##     (10 chapters, opening story, difficulty);
##   - save: section [zodiac] of user://save.cfg (version, stones, cleared chapters,
##     story / intro "seen" flags), written with Progression's re-load-then-write
##     pattern so SaveData's and Progression's sections survive;
##   - runtime: `active` while a Zodiac chapter runs, and the talisman effects the
##     rest of the game asks about through tiny duck-typed hooks (hero_hidden,
##     on_shuriken, melee_bonus). Outside a Zodiac run every hook is a no-op, so
##     the Campaign and Chapters II / III play exactly as before.

signal stone_added(stone_id: String)
signal chapter_cleared(chapter_id: int)
signal effects_changed

const SAVE_PATH: String = "user://save.cfg"
const TEST_SAVE_PATH: String = "user://save_tests.cfg"
const STONES_PATH: String = "res://data/zodiac/stones.json"
const CAMPAIGN_PATH: String = "res://data/zodiac/campaign.json"
const SAVE_VERSION: int = 1

var stone_defs: Dictionary = {}       ## id -> spec (stones.json "stones")
var stone_order: Array[String] = []
var stone_cfg: Dictionary = {}        ## chi_max, chi_regen_per_s, chi_regen_delay
var campaign: Dictionary = {}

## Persistent
var stones: Array[String] = []
var cleared: Array[int] = []
var story_seen: bool = false
var intros_seen: Array[int] = []

## Runtime
var active: bool = false
var chapter: int = 0
## stone id -> true while its power runs (set by TalismanController).
var effects: Dictionary = {}

var save_path: String = SAVE_PATH


func _ready() -> void:
	if _is_test_run():
		save_path = TEST_SAVE_PATH
	_load_defs()
	load_state()


static func _is_test_run() -> bool:
	for a in OS.get_cmdline_args():
		if a.contains("res://tests/") or a.begins_with("tests/"):
			return true
	return false


func _load_defs() -> void:
	var s: Variant = _read_json(STONES_PATH)
	if s is Dictionary:
		stone_cfg = s
		stone_defs = (s as Dictionary).get("stones", {})
		stone_order.clear()
		for id in (s as Dictionary).get("order", []):
			stone_order.append(str(id))
	var c: Variant = _read_json(CAMPAIGN_PATH)
	if c is Dictionary:
		campaign = c


static func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		return null
	return JSON.parse_string(FileAccess.get_file_as_string(path))


# --- Persistence ---------------------------------------------------------------

func load_state() -> void:
	var f := ConfigFile.new()
	f.load(save_path)
	stones.clear()
	for id in f.get_value("zodiac", "stones", campaign.get("start_stones", ["ox"])):
		if not stones.has(str(id)):
			stones.append(str(id))
	cleared.clear()
	for c in f.get_value("zodiac", "cleared", []):
		cleared.append(int(c))
	story_seen = bool(f.get_value("zodiac", "story_seen", false))
	intros_seen.clear()
	for c in f.get_value("zodiac", "intros_seen", []):
		intros_seen.append(int(c))


func save_state() -> void:
	var f := ConfigFile.new()
	f.load(save_path)
	f.set_value("zodiac", "version", SAVE_VERSION)
	f.set_value("zodiac", "stones", stones)
	f.set_value("zodiac", "cleared", cleared)
	f.set_value("zodiac", "story_seen", story_seen)
	f.set_value("zodiac", "intros_seen", intros_seen)
	f.save(save_path)
	# SaveData / Progression keep their own copies in memory: refresh them so their
	# next write does not drop the [zodiac] section.
	if save_path == SAVE_PATH:
		if SaveData != null and SaveData.has_method("load_data"):
			SaveData.call("load_data")


## Wipes Zodiac progress only (tests, "new campaign").
func reset_progress() -> void:
	stones.clear()
	for id in campaign.get("start_stones", ["ox"]):
		stones.append(str(id))
	cleared.clear()
	story_seen = false
	intros_seen.clear()
	save_state()


# --- Stones --------------------------------------------------------------------

func has_stone(id: String) -> bool:
	return stones.has(id)


## Owned stones in bar order.
func owned_stones() -> Array[String]:
	var out: Array[String] = []
	for id in stone_order:
		if stones.has(id):
			out.append(id)
	return out


func add_stone(id: String) -> bool:
	if not stone_defs.has(id) or stones.has(id):
		return false
	stones.append(id)
	save_state()
	stone_added.emit(id)
	return true


func stone(id: String) -> Dictionary:
	return stone_defs.get(id, {})


static func stone_color(spec: Dictionary) -> Color:
	return Color.from_string(str(spec.get("color", "#ffffff")), Color.WHITE)


# --- Chapters ------------------------------------------------------------------

func chapters() -> Array:
	return campaign.get("chapters", [])


func chapter_info(id: int) -> Dictionary:
	for c in chapters():
		if int((c as Dictionary).get("id", 0)) == id:
			return c
	return {}


## The chapter's room file: campaign.json "json", else data/zodiac/chapters/chNN.json
## (a content lane ships a chapter by adding that one file).
func chapter_json(id: int) -> String:
	var path: String = str(chapter_info(id).get("json", ""))
	return path if not path.is_empty() else "res://data/zodiac/chapters/ch%02d.json" % id


func is_chapter_built(id: int) -> bool:
	return FileAccess.file_exists(chapter_json(id))


func is_chapter_cleared(id: int) -> bool:
	return cleared.has(id)


## Chapter 1 is always open; every other chapter opens when the one before falls.
func is_chapter_unlocked(id: int) -> bool:
	return id <= 1 or cleared.has(id - 1)


func complete_chapter(id: int) -> void:
	if not cleared.has(id):
		cleared.append(id)
		save_state()
	chapter_cleared.emit(id)


## 0..100: the highest "signal" of any cleared chapter.
func signal_percent() -> int:
	var best: int = 0
	for c in chapters():
		var d: Dictionary = c
		if cleared.has(int(d.get("id", 0))):
			best = maxi(best, int(d.get("signal", 0)))
	return best


func mark_story_seen() -> void:
	if not story_seen:
		story_seen = true
		save_state()


func mark_intro_seen(id: int) -> void:
	if not intros_seen.has(id):
		intros_seen.append(id)
		save_state()


func difficulty() -> float:
	return float(campaign.get("difficulty", 1.0))


# --- Runtime -------------------------------------------------------------------

func begin_run(chapter_id: int) -> void:
	active = true
	chapter = chapter_id
	effects.clear()


func end_run() -> void:
	active = false
	chapter = 0
	effects.clear()
	effects_changed.emit()


func set_effect(id: String, on: bool) -> void:
	if on:
		effects[id] = true
	else:
		effects.erase(id)
	effects_changed.emit()


func effect(id: String) -> bool:
	return active and effects.has(id)


# --- Hooks called by existing systems (no-ops outside a Zodiac run) -------------

## VisionComponent: light no longer gives the hero away (Snake / Monkey / Tiger).
func hero_hidden() -> bool:
	return active and (effects.has("snake") or effects.has("monkey") or effects.has("tiger"))


## Shuriken._ready: Ox stars pierce and hit harder, Dragon stars burn.
func on_shuriken(star: Node) -> void:
	if not active:
		return
	if effects.has("ox"):
		var ox: Dictionary = stone("ox")
		star.set("pierce", int(ox.get("pierce", 3)))
		star.set("damage", int(ox.get("star_damage", 2)))
		star.set("poise_damage", float(star.get("poise_damage")) * float(ox.get("poise_mult", 2.0)))
	if effects.has("dragon"):
		star.set("damage", maxi(int(star.get("damage")), int(stone("dragon").get("star_damage", 2))))
		star.set_meta(&"burning", true)
		(star as CanvasItem).modulate = Color(1.0, 0.45, 0.15)


## CombatController (via PowerController.bonus_damage): Ox adds blade damage.
func melee_bonus() -> int:
	return int(stone("ox").get("melee_bonus", 1)) if effect("ox") else 0
