class_name WeaponNaginata
extends RefCounted

## WeaponNaginata
## Naginata spear-blade: 52 px reach thrusts, group piercing (up to 2 targets).
## Frame data lives in data/weapons.json ("naginata"); this keeps the old API.

const REACH_HORIZONTAL: float = 52.0
const REACH_VERTICAL: float = 36.0
const MAX_PIERCE_TARGETS: int = 2

static func get_attack_data(combo_index: int) -> AttackData:
	return WeaponData.combo_attack("naginata", combo_index)


static func get_heavy_attack_data() -> AttackData:
	return WeaponData.heavy_attack("naginata")
