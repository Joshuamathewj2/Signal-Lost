class_name WeaponData
extends RefCounted

## WeaponData
## Reads data/weapons.json (the v3 arsenal) once and hands out AttackData for
## combo steps and heavies, plus per-weapon traits (parry window, assassin
## cone, display name). Weapon ids match Progression.WEAPON_IDS.

const PATH: String = "res://data/weapons.json"

static var _weapons: Dictionary = {}


static func _db() -> Dictionary:
	if _weapons.is_empty() and FileAccess.file_exists(PATH):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		if parsed is Dictionary:
			_weapons = (parsed as Dictionary).get("weapons", {})
	return _weapons


static func info(weapon_id: String) -> Dictionary:
	return _db().get(weapon_id, _db().get("katana", {}))


static func display_name(weapon_id: String) -> String:
	return str(info(weapon_id).get("name", weapon_id.capitalize()))


static func combo_length(weapon_id: String) -> int:
	return maxi(1, (info(weapon_id).get("combo", []) as Array).size())


## Parry deflect window in seconds (War Fan is wider).
static func parry_window(weapon_id: String) -> float:
	return float(info(weapon_id).get("parry_frames", 6)) / 60.0


## Step is 0-based; clamps past the end of the chain.
static func combo_attack(weapon_id: String, step: int) -> AttackData:
	var chain: Array = info(weapon_id).get("combo", [])
	if chain.is_empty():
		return AttackData.new()
	return make_attack(chain[clampi(step, 0, chain.size() - 1)])


static func heavy_attack(weapon_id: String) -> AttackData:
	return make_attack(info(weapon_id).get("heavy", {}))


## The scripted effect of a weapon's heavy ("" = plain hitbox heavy).
static func heavy_special(weapon_id: String) -> String:
	return str((info(weapon_id).get("heavy", {}) as Dictionary).get("special", ""))


static func make_attack(d: Dictionary) -> AttackData:
	var a := AttackData.new()
	a.attack_name = StringName(str(d.get("attack_name", "slash")))
	a.reach = float(d.get("reach", 38.0))
	a.damage = int(d.get("damage", 1))
	a.poise_damage = float(d.get("poise_damage", 15.0))
	a.knockback_force = float(d.get("knockback_force", 150.0))
	a.hitstop_duration = float(d.get("hitstop_duration", 0.06))
	a.noise_radius = float(d.get("noise_radius", 180.0))
	a.noise_loudness = float(d.get("noise_loudness", 1.5))
	a.startup_frames = int(d.get("startup_frames", 6))
	a.active_frames = int(d.get("active_frames", 3))
	a.recovery_frames = int(d.get("recovery_frames", 12))
	if bool(d.get("both_sides", false)):
		a.slash_arc_style = &"both_sides"
	return a
