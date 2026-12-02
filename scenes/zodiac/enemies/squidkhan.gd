class_name Squidkhan
extends EnemyBase

## SQUIDKHAN (Zodiac Shadows Chapter VI, Orenji's mask): tentacles that grab from the dark.
## The Iron Monk brain (tentacle spin, thrown lash) plus:
##   GRAB      every GRAB_COOLDOWN s, if the hero is within reach in front: a REACH_TIME
##             wind-up (tell "!"), then the tentacles close - the hero is HELD (no
##             movement, 1 damage every SQUEEZE_TICK s) for up to HOLD_TIME s.
##   RECOIL    light makes it let go: any pulse wavefront within LIGHT_RANGE[tier]
##             (Whisper close, Normal near, Scream far) - a held hero can still pulse.
##             It recoils (stagger) and the grab ends.
##   Hidden heroes (Snake / Monkey / Tiger) and an immortal one (Dog) cannot be grabbed.

signal grabbed_hero
signal released_hero(by_light: bool)

const LIGHT_RANGE: Array = [120.0, 220.0, 320.0]   ## by pulse tier
const RECOIL_TIME: float = 1.3

var grab_range: float = 110.0
var grab_cooldown: float = 5.0
var reach_time: float = 0.5
var hold_time: float = 1.6
var squeeze_tick: float = 0.7
var squeeze_damage: int = 1

var holding: Node2D = null
var _reaching: float = -1.0
var _hold_left: float = 0.0
var _tick: float = 0.0
var _grab_cd: float = 2.0


func _ready() -> void:
	super._ready()
	add_to_group(&"wave_reactive")
	var g: Dictionary = enemy_data.get("grab", {}) if enemy_data is Dictionary else {}
	grab_range = float(g.get("range", grab_range))
	grab_cooldown = float(g.get("cooldown", grab_cooldown))
	reach_time = float(g.get("reach_time", reach_time))
	hold_time = float(g.get("hold_time", hold_time))
	squeeze_tick = float(g.get("tick", squeeze_tick))
	squeeze_damage = int(g.get("damage", squeeze_damage))


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


func _grabbable(hero: Node2D) -> bool:
	if hero == null or not bool(hero.get("is_alive")):
		return false
	if Zodiac != null and (Zodiac.hero_hidden() or Zodiac.effect("dog")):
		return false
	var d: Vector2 = hero.global_position - global_position
	return absf(d.x) <= grab_range and absf(d.y) < 56.0


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	_grab_cd = maxf(0.0, _grab_cd - delta)
	var hero: Node2D = _hero()
	if holding != null:
		_hold(delta)
		return
	if _reaching >= 0.0:
		_reaching += delta
		if _reaching >= reach_time:
			_reaching = -1.0
			if _grabbable(hero):
				grab(hero)
		return
	if _grab_cd <= 0.0 and awareness != null and float(awareness.get("value")) > 0.5 and _grabbable(hero) \
			and String(state_machine.current.name) not in ["Stagger", "Attack"]:
		_reaching = 0.0
		_grab_cd = grab_cooldown
		face(1 if hero.global_position.x >= global_position.x else -1)
		_play(&"reach")
		_show_tell("!", reach_time)


func _play(anim: StringName) -> void:
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("play_anim"):
		vis.call("play_anim", anim)


## Public for tests.
func grab(hero: Node2D) -> void:
	holding = hero
	_hold_left = hold_time
	_tick = squeeze_tick * 0.5
	_set_hero_held(hero, true)
	if state_machine != null:
		state_machine.process_mode = Node.PROCESS_MODE_DISABLED
	_play(&"squeeze")
	grabbed_hero.emit()
	Ch3Style.banner(self, "GRABBED - LIGHT MAKES IT LET GO")


func _hold(delta: float) -> void:
	if not is_instance_valid(holding) or not bool(holding.get("is_alive")):
		release(false)
		return
	# Keep the hero pinned just in front of the tentacles.
	holding.global_position = holding.global_position.lerp(global_position + Vector2(float(facing) * 34.0, 0.0), 0.25)
	holding.set("velocity", Vector2.ZERO)
	_hold_left -= delta
	_tick -= delta
	if _tick <= 0.0:
		_tick = squeeze_tick
		var hc: HealthComponent = holding.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			hc.is_invulnerable = false
			hc.take_damage(squeeze_damage, Vector2.ZERO, &"squeeze")
	if _hold_left <= 0.0:
		release(false)


func release(by_light: bool) -> void:
	if holding != null and is_instance_valid(holding):
		_set_hero_held(holding, false)
		holding.set("velocity", Vector2(float(facing) * 260.0, -160.0))
	holding = null
	_reaching = -1.0
	if state_machine != null and not is_dead:
		state_machine.process_mode = Node.PROCESS_MODE_INHERIT
	released_hero.emit(by_light)


func _set_hero_held(hero: Node2D, held: bool) -> void:
	var motor: Node = hero.get("motor") as Node
	if motor != null:
		motor.set("input_enabled", not held)


## SonarSystem wavefront: light makes the tentacles recoil.
func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if is_dead or profile == null:
		return
	var tier: int = {&"whisper": 0, &"normal": 1, &"scream": 2}.get(profile.id, -1)
	if tier < 0 or origin.distance_to(global_position) > float(LIGHT_RANGE[tier]):
		return
	recoil()


func recoil() -> void:
	var was_holding: bool = holding != null
	_reaching = -1.0
	if was_holding:
		release(true)
	stagger(RECOIL_TIME)
	_play(&"recoil")
	_show_tell("✶", 0.6)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	if holding != null:
		release(false)
	super._on_died(cause)


func _exit_tree() -> void:
	if holding != null and is_instance_valid(holding):
		_set_hero_held(holding, false)
	super._exit_tree()
