class_name Minikhan
extends EnemyBase

## MINIKHAN (Zodiac Shadows Chapter VIII, Mosugurin's mask): tiny shadows that eat light.
##   LATCH    touching the hero, it clings on and feeds: the pulse battery drains
##            DRAIN_PER_S per Minikhan (no regen meanwhile). One blow knocks it off
##            (1-2 HP). Several latched = a dark hero.
##   FISH     its weakness: a fish lure (scenes/zodiac/props/fish_lure.gd) pulls every
##            Minikhan in range off the hero for the bait's duration - they swarm it.
##   Hidden heroes (Snake / Monkey / Tiger) are not latched onto.

signal latched
signal unlatched

const DRAIN_PER_S: float = 14.0
const LATCH_RANGE: float = 26.0

var latched_to: Node2D = null
var lured_to: Vector2 = Vector2.INF
var _lure_left: float = 0.0
var _offset: float = 0.0
var _latch_cd: float = 0.0


func _ready() -> void:
	super._ready()
	add_to_group(&"minikhan")


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


func _physics_process(delta: float) -> void:
	if is_dead:
		_unlatch()
		super._physics_process(delta)
		return
	_latch_cd = maxf(0.0, _latch_cd - delta)
	if _lure_left > 0.0:
		_lure_left -= delta
		_unlatch()
		# Run for the fish (straight at it; it is close by design).
		var dx: float = lured_to.x - global_position.x
		velocity.x = signf(dx) * 160.0 if absf(dx) > 8.0 else 0.0
		if fighter != null:
			fighter.intent.clear()
		face(1 if dx >= 0.0 else -1)
		move_and_slide()
		return
	if latched_to != null:
		if not is_instance_valid(latched_to) or not bool(latched_to.get("is_alive")) or (Zodiac != null and Zodiac.hero_hidden()):
			_unlatch()
		else:
			global_position = latched_to.global_position + Vector2(_offset, -6.0)
			velocity = Vector2.ZERO
			var bat: Node = latched_to.get_node_or_null("Battery")
			if bat != null:
				bat.set("energy", maxf(0.0, float(bat.get("energy")) - DRAIN_PER_S * delta))
				bat.set("regen_delay_timer", 0.6)
			return
	super._physics_process(delta)
	var hero: Node2D = _hero()
	if _latch_cd <= 0.0 and hero != null and hero.global_position.distance_to(global_position) < LATCH_RANGE \
			and not (Zodiac != null and Zodiac.hero_hidden()):
		latch(hero)


## Public for tests.
func latch(hero: Node2D) -> void:
	latched_to = hero
	_offset = randf_range(-10.0, 10.0)
	global_position = hero.global_position + Vector2(_offset, -6.0)
	if fighter != null:
		fighter.auto_step = false
	if state_machine != null:
		state_machine.process_mode = Node.PROCESS_MODE_DISABLED
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("play_anim"):
		vis.call("play_anim", &"latch")
	latched.emit()


func _unlatch() -> void:
	if latched_to == null:
		return
	latched_to = null
	_latch_cd = 1.2
	if fighter != null:
		fighter.auto_step = true
	if state_machine != null and not is_dead:
		state_machine.process_mode = Node.PROCESS_MODE_INHERIT
	unlatched.emit()


## A fish lure: drop everything and go for the bait.
func lure(pos: Vector2, duration: float) -> void:
	if is_dead:
		return
	lured_to = pos
	_lure_left = duration
	_unlatch()
	if fighter != null:
		fighter.auto_step = false
	_show_tell("♥", 0.8)
	get_tree().create_timer(duration, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and not is_dead and latched_to == null and fighter != null:
			fighter.auto_step = true)

