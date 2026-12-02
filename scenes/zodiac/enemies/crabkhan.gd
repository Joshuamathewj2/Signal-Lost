class_name Crabkhan
extends EnemyBase

## CRABKHAN (Zodiac Shadows Chapter VII, Kuro's mask): shell-backed claw brutes.
##   SHELL    every blow from the front is turned - light or heavy, blade or star. Get
##            behind it (the hero passes through villains; dash through).
##   OX       a heavy blow while the Ox talisman runs cracks the shell: a stagger and
##            CRACK_TIME s with no shell at all.
##   TEARS    weeping (the Warden-style brain's "cry" attack) leaves a tear puddle
##            (scenes/zodiac/props/tear_puddle.gd) that slows the hero.

signal shell_cracked

const CRACK_TIME: float = 2.5
const TEAR_EVERY: float = 7.0

var cracked_left: float = 0.0
var _tear_t: float = 3.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	if cracked_left > 0.0:
		cracked_left -= delta
	_tear_t -= delta
	if _tear_t <= 0.0 and awareness != null and float(awareness.get("value")) > 0.5:
		_tear_t = float(enemy_data.get("tear_every", TEAR_EVERY))
		weep()


## Drops a tear puddle at its feet. Public for tests.
func weep() -> Node2D:
	if not is_inside_tree():
		return null
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("play_anim"):
		vis.call("play_anim", &"cry")
	var puddle: Node2D = (load("res://scenes/zodiac/props/tear_puddle.gd") as GDScript).new() as Node2D
	puddle.set("lifetime", float(enemy_data.get("tear_life", 9.0)))
	puddle.global_position = Vector2(global_position.x + float(facing) * 30.0, EnemyBase.feet_y(self))
	get_parent().add_child(puddle)
	return puddle


func intercept_hit(hitbox_area: Area2D) -> bool:
	if is_dead or cracked_left > 0.0:
		return super.intercept_hit(hitbox_area)
	var frontal: bool = (hitbox_area.global_position.x - global_position.x) * float(facing) >= -6.0
	if not frontal:
		return super.intercept_hit(hitbox_area)
	var heavy: bool = hitbox_area.has_meta(&"is_heavy") and bool(hitbox_area.get_meta(&"is_heavy"))
	if heavy and Zodiac != null and Zodiac.effect("ox"):
		crack()
		return super.intercept_hit(hitbox_area)
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("flash"):
		vis.call("flash")
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 0.8)
	return true


func crack() -> void:
	cracked_left = CRACK_TIME
	stagger(1.2)
	_show_tell("✶", 0.6)
	shell_cracked.emit()
