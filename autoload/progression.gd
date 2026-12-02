extends Node

## Progression (v3 "Resonance")
## The one persistent meta layer: Echo Fragments (◈), unlocked weapons, bought
## upgrades, one-shot caches, lifetime stats and awards. Stored in
## user://save.cfg through SaveData's ConfigFile (sections "progression",
## "awards"). Definitions live in data/upgrades.json and data/awards.json.
## Every other system calls this duck-typed (`if Progression != null`), so the
## game still runs if a definition file is missing.

signal echoes_changed(total: int)
signal weapon_unlocked(weapon_id: String)
signal weapon_equipped(weapon_id: String)
signal upgrade_bought(upgrade_id: String)
signal award_unlocked(award_id: String, award: Dictionary)
signal stat_changed(stat: String, value: int)
signal armory_requested(from_shrine: bool)
signal power_unlocked(power_id: String)

const SAVE_PATH: String = "user://save.cfg"
## Test runs (any res://tests/ scene or script on the command line) persist here
## instead, so live/unit tests can never grant the player's real awards.
const TEST_SAVE_PATH: String = "user://save_tests.cfg"
const UPGRADES_PATH: String = "res://data/upgrades.json"
const AWARDS_PATH: String = "res://data/awards.json"

## Order = Q cycle order.
const WEAPON_IDS: PackedStringArray = ["katana", "naginata", "kunai", "kusarigama", "odachi", "war_fan"]
const DEFAULT_WEAPONS: PackedStringArray = ["katana", "naginata", "kunai"]
const WEAPON_UNLOCK_COST: int = 60
## v4 hidden powers (docs/v4/V4_OVERDRIVE.md §4), found in Power Reliquaries.
## Order = key order 1-4.
const POWER_IDS: PackedStringArray = ["shield", "armour", "colossus", "blaster"]

var echoes: int = 0
var weapons: Array[String] = []
var equipped: String = "katana"
var upgrades: Array[String] = []
var caches: Array[String] = []
var powers: Array[String] = []
var stats: Dictionary = {}
var awards: Dictionary = {}          ## award_id -> unix time

var upgrade_defs: Dictionary = {}    ## id -> {name, cost, desc, requires_weapon, excludes}
var award_defs: Dictionary = {}      ## id -> {name, desc, stat?, target?, secret?}

var _cfg: ConfigFile = ConfigFile.new()
var save_path: String = SAVE_PATH


func _ready() -> void:
	if is_test_run():
		save_path = TEST_SAVE_PATH
	upgrade_defs = _load_defs(UPGRADES_PATH, "upgrades")
	award_defs = _load_defs(AWARDS_PATH, "awards")
	load_state()


static func is_test_run() -> bool:
	for a in OS.get_cmdline_args():
		if a.contains("res://tests/") or a.begins_with("tests/"):
			return true
	return false


func _load_defs(path: String, key: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if parsed is Dictionary and (parsed as Dictionary).get(key) is Dictionary:
		return (parsed as Dictionary)[key]
	return {}


# --- Persistence ---------------------------------------------------------------

func load_state() -> void:
	_cfg = ConfigFile.new()
	_cfg.load(save_path)
	echoes = int(_cfg.get_value("progression", "echoes", 0))
	weapons.clear()
	for w in _cfg.get_value("progression", "weapons", Array(DEFAULT_WEAPONS)):
		weapons.append(str(w))
	for w in DEFAULT_WEAPONS:
		if not weapons.has(w):
			weapons.append(w)
	equipped = str(_cfg.get_value("progression", "equipped", "katana"))
	if not weapons.has(equipped):
		equipped = "katana"
	upgrades.clear()
	for u in _cfg.get_value("progression", "upgrades", []):
		upgrades.append(str(u))
	caches.clear()
	for c in _cfg.get_value("progression", "caches", []):
		caches.append(str(c))
	powers.clear()
	for pw in _cfg.get_value("progression", "powers", []):
		powers.append(str(pw))
	stats = (_cfg.get_value("progression", "stats", {}) as Dictionary).duplicate()
	awards.clear()
	if _cfg.has_section("awards"):
		for k in _cfg.get_section_keys("awards"):
			awards[k] = int(_cfg.get_value("awards", k, 0))


func save_state() -> void:
	# Re-load first so settings / level records written by SaveData survive.
	var f := ConfigFile.new()
	f.load(save_path)
	f.set_value("progression", "echoes", echoes)
	f.set_value("progression", "weapons", weapons)
	f.set_value("progression", "equipped", equipped)
	f.set_value("progression", "upgrades", upgrades)
	f.set_value("progression", "caches", caches)
	f.set_value("progression", "powers", powers)
	f.set_value("progression", "stats", stats)
	if f.has_section("awards"):
		f.erase_section("awards")
	for k in awards:
		f.set_value("awards", k, awards[k])
	f.save(save_path)
	# SaveData keeps its own ConfigFile in memory: refresh it so its next save
	# does not write stale progression back.
	if save_path == SAVE_PATH and SaveData != null and SaveData.has_method("load_data"):
		SaveData.call("load_data")


## Wipes v3 progression only (settings and level records stay). Used by tests.
func reset_progress() -> void:
	echoes = 0
	weapons.assign(Array(DEFAULT_WEAPONS))
	equipped = "katana"
	upgrades.clear()
	caches.clear()
	powers.clear()
	stats.clear()
	awards.clear()
	save_state()
	echoes_changed.emit(echoes)


# --- Echo Fragments ------------------------------------------------------------

func add_echoes(amount: int, reason: String = "") -> void:
	if amount == 0:
		return
	echoes = maxi(0, echoes + amount)
	if amount > 0:
		bump_stat("echoes_earned", amount)
	DebugFlags.log(&"progression", "echoes %+d (%s) -> %d" % [amount, reason, echoes])
	save_state()
	echoes_changed.emit(echoes)


func spend_echoes(amount: int) -> bool:
	if amount < 0 or echoes < amount:
		return false
	echoes -= amount
	save_state()
	echoes_changed.emit(echoes)
	return true


# --- Weapons -------------------------------------------------------------------

func has_weapon(weapon_id: String) -> bool:
	return weapons.has(weapon_id)


## Ordered list of unlocked weapon ids (Q cycle order).
func unlocked_weapons() -> Array[String]:
	var out: Array[String] = []
	for w in WEAPON_IDS:
		if weapons.has(w):
			out.append(w)
	return out


func unlock_weapon(weapon_id: String, auto_equip: bool = false) -> bool:
	if not WEAPON_IDS.has(weapon_id):
		return false
	var is_new: bool = not weapons.has(weapon_id)
	if is_new:
		weapons.append(weapon_id)
		save_state()
		weapon_unlocked.emit(weapon_id)
		_check_collection_awards()
	if auto_equip:
		equip(weapon_id)
	return is_new


func buy_weapon(weapon_id: String) -> bool:
	if has_weapon(weapon_id) or not spend_echoes(WEAPON_UNLOCK_COST):
		return false
	return unlock_weapon(weapon_id)


## Equips for future runs and, if a hero is alive, right now.
func equip(weapon_id: String) -> void:
	if not weapons.has(weapon_id):
		return
	equipped = weapon_id
	save_state()
	var p: Node = get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
	var swap: Node = p.get_node_or_null("WeaponSwapManager") if p != null else null
	if swap != null and swap.has_method("set_weapon_id"):
		swap.call("set_weapon_id", weapon_id)
	weapon_equipped.emit(weapon_id)


# --- Upgrades ------------------------------------------------------------------

# --- v4 hidden powers ------------------------------------------------------------

func has_power(power_id: String) -> bool:
	return powers.has(power_id)


## Unlocks a hidden power (Power Reliquary). Finding all four: "overdrive".
func unlock_power(power_id: String) -> bool:
	if not POWER_IDS.has(power_id) or powers.has(power_id):
		return false
	powers.append(power_id)
	save_state()
	power_unlocked.emit(power_id)
	if powers.size() >= POWER_IDS.size():
		unlock_award("overdrive")
	return true


func has_upgrade(upgrade_id: String) -> bool:
	return upgrades.has(upgrade_id)


func upgrade_cost(upgrade_id: String) -> int:
	return int((upgrade_defs.get(upgrade_id, {}) as Dictionary).get("cost", 9999))


## "" when buyable, else the reason ("owned", "needs ...", "excluded by ...", "not enough").
func upgrade_block_reason(upgrade_id: String) -> String:
	var d: Dictionary = upgrade_defs.get(upgrade_id, {})
	if d.is_empty():
		return "unknown"
	if has_upgrade(upgrade_id):
		return "owned"
	var req: String = str(d.get("requires_weapon", ""))
	if not req.is_empty() and not has_weapon(req):
		return "needs " + req.replace("_", " ")
	for ex in d.get("excludes", []):
		if has_upgrade(str(ex)):
			return "excluded by " + str((upgrade_defs.get(str(ex), {}) as Dictionary).get("name", ex))
	if echoes < int(d.get("cost", 9999)):
		return "not enough"
	return ""


func buy_upgrade(upgrade_id: String) -> bool:
	if not upgrade_block_reason(upgrade_id).is_empty():
		return false
	if not spend_echoes(upgrade_cost(upgrade_id)):
		return false
	upgrades.append(upgrade_id)
	save_state()
	upgrade_bought.emit(upgrade_id)
	_check_collection_awards()
	return true


## Extra max HP from upgrades (Iron Heart).
func bonus_max_hp() -> int:
	return 1 if has_upgrade("iron_heart") else 0


# --- Caches --------------------------------------------------------------------

func is_cache_taken(key: String) -> bool:
	return caches.has(key)


## Marks a one-shot pickup as taken. False if it was already taken.
func take_cache(key: String) -> bool:
	if caches.has(key):
		return false
	caches.append(key)
	save_state()
	return true


# --- Stats & awards ------------------------------------------------------------

func get_stat(stat: String) -> int:
	return int(stats.get(stat, 0))


func bump_stat(stat: String, n: int = 1) -> void:
	stats[stat] = get_stat(stat) + n
	stat_changed.emit(stat, int(stats[stat]))
	_check_stat_awards(stat)


func has_award(award_id: String) -> bool:
	return awards.has(award_id)


func unlock_award(award_id: String) -> bool:
	if awards.has(award_id) or not award_defs.has(award_id):
		return false
	awards[award_id] = int(Time.get_unix_time_from_system())
	save_state()
	award_unlocked.emit(award_id, award_defs[award_id])
	if award_id != "resonant" and awards.size() >= award_defs.size() - 1:
		unlock_award("resonant")
	return true


func _check_stat_awards(stat: String) -> void:
	for id in award_defs:
		var d: Dictionary = award_defs[id]
		if str(d.get("stat", "")) == stat and get_stat(stat) >= int(d.get("target", 1)):
			unlock_award(id)


func _check_collection_awards() -> void:
	if unlocked_weapons().size() >= WEAPON_IDS.size():
		unlock_award("arsenal")
	if upgrades.size() >= 5:
		unlock_award("attuned")


# --- Gameplay hooks (called by rooms, hosts, combat) ----------------------------

## A villain died in a chapter room. Elites (red halo) are worth more.
func on_enemy_killed(enemy: Node, weapon_id: String = "") -> void:
	var elite: bool = false
	if enemy != null and enemy.get("enemy_data") is Dictionary:
		elite = bool((enemy.get("enemy_data") as Dictionary).get("halo", false))
	add_echoes(4 if elite else 2, "kill")
	bump_stat("kills")
	if weapon_id.is_empty():
		var p: Node = get_tree().get_first_node_in_group(&"player") if is_inside_tree() else null
		var swap: Node = p.get_node_or_null("WeaponSwapManager") if p != null else null
		if swap != null and swap.has_method("get_weapon_id"):
			weapon_id = str(swap.call("get_weapon_id"))
	if not weapon_id.is_empty():
		bump_stat("kills_" + weapon_id)


func on_seal_broken() -> void:
	add_echoes(5, "seal")
	bump_stat("seals")


func on_boss_defeated(boss_id: String, damage_taken: int) -> void:
	add_echoes(30, "boss")
	bump_stat("bosses")
	unlock_award(boss_id + "_slain")
	if damage_taken == 0:
		unlock_award("perfect_stillness")


## stats: {chapter, time, deaths, seals, detections?, pulses_loud?}
func on_chapter_completed(stats_in: Dictionary) -> void:
	var ch: int = int(stats_in.get("chapter", 0))
	bump_stat("chapters_cleared")
	if ch == 2 and not has_weapon("odachi"):
		unlock_weapon("odachi")
	if ch == 3:
		unlock_award("cathedral_cleared")
		if float(stats_in.get("time", 99999.0)) <= 720.0:
			unlock_award("redline")
		if int(stats_in.get("deaths", 1)) == 0:
			unlock_award("deathless")
		if int(stats_in.get("pulses_loud", 999)) <= 10:
			unlock_award("echo_minimalist")


## A seal room was cleared without a single detection.
func on_room_cleared_unseen() -> void:
	unlock_award("the_unheard")


## Campaign medal ◈ (ghost 8 / quiet 5 / loud 3).
func on_level_medal(medal: StringName) -> void:
	match medal:
		&"ghost":
			add_echoes(8, "medal")
		&"quiet":
			add_echoes(5, "medal")
		_:
			add_echoes(3, "medal")


## Shrines and the main menu open the Armory through this signal.
func open_armory(from_shrine: bool = false) -> void:
	armory_requested.emit(from_shrine)
