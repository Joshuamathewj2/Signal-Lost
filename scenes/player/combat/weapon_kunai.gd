class_name WeaponKunai
extends RefCounted

## WeaponKunai
## Twin Kunai, the v3 silent assassin: rapid 4-hit flurry (20 px reach) with a
## near-silent noise profile; the heavy throws a kunai. Frame data lives in
## data/weapons.json ("kunai"); this keeps the old API.

const REACH_HORIZONTAL: float = 20.0

static func get_attack_data(combo_index: int) -> AttackData:
	return WeaponData.combo_attack("kunai", combo_index)


static func get_heavy_attack_data() -> AttackData:
	return WeaponData.heavy_attack("kunai")
