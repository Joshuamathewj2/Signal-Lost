class_name Samuraikhan
extends EnemyBase

## SAMURAIKHAN (Zodiac Shadows Chapter V, Ikazuki's mask): armoured shadow samurai.
## The Warden brain (frontal shield guard, thrust, skewer, shield bash) in lacquered
## armour that light cracks: a Scream within SCREAM_RANGE, or a Normal pulse within
## NORMAL_RANGE, staggers it and drops its guard for CRACK_TIME s - hit the gap.

signal armour_cracked

const SCREAM_RANGE: float = 260.0
const NORMAL_RANGE: float = 170.0
const CRACK_TIME: float = 3.0
const STAGGER_TIME: float = 1.0

var cracked_left: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"wave_reactive")


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if cracked_left > 0.0:
		cracked_left -= delta


## Light cracks the armour. Public for tests.
func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if is_dead or profile == null:
		return
	var reach: float = SCREAM_RANGE if profile.id == &"scream" else (NORMAL_RANGE if profile.id == &"normal" else 0.0)
	if reach <= 0.0 or origin.distance_to(global_position) > reach:
		return
	crack()


func crack() -> void:
	cracked_left = CRACK_TIME
	stagger(STAGGER_TIME)
	_show_tell("✶", 0.6)
	armour_cracked.emit()


## Cracked armour does not guard.
func _shield_raised() -> bool:
	if cracked_left > 0.0:
		return false
	return super._shield_raised()
