class_name WeaponSwapManager
extends Node

## WeaponSwapManager
## Cycles the active weapon on 'weapon_swap' (Q / D-Pad Up) through the weapons
## Progression has unlocked (v3 arsenal: Katana, Naginata, Kunai, Kusarigama,
## Odachi, War Fan). Notifies CombatController and HUD of the active weapon.

signal weapon_swapped(weapon_type: WeaponType, weapon_name: StringName)

enum WeaponType {
	KATANA = 0,
	NAGINATA = 1,
	KUNAI = 2,
	KUSARIGAMA = 3,
	ODACHI = 4,
	WAR_FAN = 5
}

## Index = WeaponType.
const WEAPON_IDS: PackedStringArray = ["katana", "naginata", "kunai", "kusarigama", "odachi", "war_fan"]

@export var current_weapon: WeaponType = WeaponType.KATANA
var unlocked_weapons: Array[WeaponType] = [WeaponType.KATANA, WeaponType.NAGINATA, WeaponType.KUNAI]


func _ready() -> void:
	if Progression == null:
		return
	refresh_unlocked()
	var eq: int = WEAPON_IDS.find(str(Progression.equipped))
	if eq != -1 and unlocked_weapons.has(eq as WeaponType):
		current_weapon = eq as WeaponType
		weapon_swapped.emit.call_deferred(current_weapon, get_weapon_name(current_weapon))
	if not Progression.weapon_unlocked.is_connected(_on_weapon_unlocked):
		Progression.weapon_unlocked.connect(_on_weapon_unlocked)


func refresh_unlocked() -> void:
	if Progression == null:
		return
	unlocked_weapons.clear()
	for id in Progression.unlocked_weapons():
		var i: int = WEAPON_IDS.find(id)
		if i != -1:
			unlocked_weapons.append(i as WeaponType)
	if unlocked_weapons.is_empty():
		unlocked_weapons.append(WeaponType.KATANA)


func _on_weapon_unlocked(_id: String) -> void:
	refresh_unlocked()


func _unhandled_input(event: InputEvent) -> void:
	var parent_body: Node = get_parent()
	if parent_body != null and "is_alive" in parent_body and not bool(parent_body.get("is_alive")):
		return

	if event.is_action_pressed(&"weapon_swap"):
		cycle_weapon()


func cycle_weapon() -> WeaponType:
	var current_idx: int = unlocked_weapons.find(current_weapon)
	if current_idx == -1:
		current_idx = 0
	var next_idx: int = (current_idx + 1) % unlocked_weapons.size()
	current_weapon = unlocked_weapons[next_idx]
	weapon_swapped.emit(current_weapon, get_weapon_name(current_weapon))
	if Progression != null and is_inside_tree():
		Progression.equipped = get_weapon_id()
	return current_weapon


func set_weapon(type: WeaponType) -> void:
	if current_weapon != type and unlocked_weapons.has(type):
		current_weapon = type
		weapon_swapped.emit(current_weapon, get_weapon_name(current_weapon))


## Progression.equip() entry point: unlocks into the cycle if needed, then equips.
func set_weapon_id(weapon_id: String) -> void:
	var i: int = WEAPON_IDS.find(weapon_id)
	if i == -1:
		return
	if not unlocked_weapons.has(i as WeaponType):
		refresh_unlocked()
		if not unlocked_weapons.has(i as WeaponType):
			unlocked_weapons.append(i as WeaponType)
	set_weapon(i as WeaponType)


func get_weapon_id() -> String:
	return WEAPON_IDS[int(current_weapon)]


static func id_for(type: int) -> String:
	return WEAPON_IDS[clampi(type, 0, WEAPON_IDS.size() - 1)]


static func get_weapon_name(type: WeaponType) -> StringName:
	match type:
		WeaponType.KATANA:
			return &"Katana"
		WeaponType.NAGINATA:
			return &"Naginata"
		WeaponType.KUNAI:
			return &"Kunai"
		WeaponType.KUSARIGAMA:
			return &"Kusarigama"
		WeaponType.ODACHI:
			return &"Odachi"
		WeaponType.WAR_FAN:
			return &"War Fan"
	return &"Unknown"
