class_name LungVent
extends Node2D

## LungVent ("the Lung")
## A floor vent that breathes along a lane of `length` tiles in direction `dir`.
## Cycle (period s, shifted by offset):
##   inhale 3.0 s - noise within 280 px is damped x0.15 (group noise_dampers)
##                  and stored; a soft pull toward the mouth
##   warn   0.6 s - red rings
##   exhale 1.2 s - the lane gusts: hero knockback 520 + 1 dmg, villains 40
##                  poise + knockback; any stored noise is released (r 420)
##   rest          - the remainder of the period

signal phase_changed(phase: StringName)

const INHALE: float = 3.0
const WARN: float = 0.6
const EXHALE: float = 1.2
const DAMP_RADIUS: float = 280.0
const DAMP_FACTOR: float = 0.15
const PULL_SPEED: float = 55.0
const GUST_KNOCKBACK: float = 520.0
const GUST_DAMAGE: int = 1
const GUST_POISE: float = 40.0
const RELEASE_RADIUS: float = 420.0
const LANE_H: float = 96.0

## +1 blows right, -1 blows left. The node sits on the floor at the vent mouth.
@export var dir: int = 1
@export var length_tiles: int = 12
@export var period: float = 6.0
@export var offset: float = 0.0

var clock: float = 0.0
var phase: StringName = &"rest"
var stored_noise: float = 0.0
var _hit_this_exhale: Dictionary = {}


func _ready() -> void:
	add_to_group(&"lung_vents")
	add_to_group(&"noise_dampers")
	material = Ch3Style.unshaded()
	z_index = -1
	phase = phase_at(clock, period, offset)


## Cycle phase at time t: &"inhale", &"warn", &"exhale" or &"rest".
static func phase_at(t: float, per: float, off: float) -> StringName:
	var p: float = fposmod(t + off, maxf(per, INHALE + WARN + EXHALE))
	if p < INHALE:
		return &"inhale"
	if p < INHALE + WARN:
		return &"warn"
	if p < INHALE + WARN + EXHALE:
		return &"exhale"
	return &"rest"


## Seconds into the current phase (for the ring animation).
func phase_progress() -> float:
	var p: float = fposmod(clock + offset, maxf(period, INHALE + WARN + EXHALE))
	match phase:
		&"inhale":
			return p / INHALE
		&"warn":
			return (p - INHALE) / WARN
		&"exhale":
			return (p - INHALE - WARN) / EXHALE
		_:
			return 0.0


func lane_length() -> float:
	return float(length_tiles) * Ch3Style.TILE


## Lane rect in global space: from the mouth along dir, LANE_H tall above the floor.
func lane_rect() -> Rect2:
	var w: float = lane_length()
	var x0: float = global_position.x if dir >= 0 else global_position.x - w
	return Rect2(x0, global_position.y - LANE_H, w, LANE_H)


## NoiseBus damper hook: the multiplier for an event (1.0 = untouched).
func dampen(event: NoiseEvent) -> float:
	if event == null or event.source == self or phase != &"inhale":
		return 1.0
	if event.position.distance_to(global_position) > DAMP_RADIUS and not lane_rect().has_point(event.position):
		return 1.0
	stored_noise = maxf(stored_noise, event.loudness)
	return DAMP_FACTOR


func tick(delta: float) -> void:
	clock += delta
	var np: StringName = phase_at(clock, period, offset)
	if np != phase:
		phase = np
		_on_phase_entered(np)
		phase_changed.emit(np)


func _on_phase_entered(np: StringName) -> void:
	match np:
		&"exhale":
			_hit_this_exhale.clear()
			if stored_noise > 0.0 and NoiseBus != null and is_inside_tree():
				var tip := global_position + Vector2(float(dir) * lane_length(), -LANE_H * 0.5)
				var ev := NoiseEvent.make(tip, RELEASE_RADIUS, maxf(stored_noise, 1.2), NoiseEvent.NoiseType.IMPACT, self)
				ev.tag = &"exhale"
				NoiseBus.emit_noise(ev)
			stored_noise = 0.0
			if AudioManager != null:
				AudioManager.play_sfx(&"sentry_whine", global_position, 0.5)


func _physics_process(delta: float) -> void:
	tick(delta)
	if is_inside_tree():
		_apply_forces(delta)
	queue_redraw()


func _apply_forces(delta: float) -> void:
	var lane: Rect2 = lane_rect()
	var hero: Node2D = Ch3Style.hero(self)
	if hero != null and lane.has_point(hero.global_position + Vector2(0, -4)):
		if phase == &"inhale" and hero is CharacterBody2D:
			(hero as CharacterBody2D).move_and_collide(Vector2(-float(dir) * PULL_SPEED * delta, 0.0))
		elif phase == &"exhale":
			if hero is CharacterBody2D:
				(hero as CharacterBody2D).move_and_collide(Vector2(float(dir) * GUST_KNOCKBACK * 0.5 * delta, 0.0))
			if not _hit_this_exhale.has(hero.get_instance_id()):
				_hit_this_exhale[hero.get_instance_id()] = true
				_gust_hero(hero)
	if phase != &"exhale":
		return
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if not (e is Node2D) or not is_instance_valid(e):
			continue
		var en: Node2D = e as Node2D
		if en.is_in_group(&"boss") or not lane.has_point(en.global_position + Vector2(0, -4)):
			continue
		if _hit_this_exhale.has(en.get_instance_id()):
			continue
		_hit_this_exhale[en.get_instance_id()] = true
		var pc: Node = en.get_node_or_null("PoiseComponent")
		if pc != null and pc.has_method("damage_poise"):
			pc.call("damage_poise", GUST_POISE)
		var kb := Vector2(float(dir) * GUST_KNOCKBACK, -140.0)
		if en.has_method("apply_impulse"):
			en.call("apply_impulse", kb, 0.4)
		elif "velocity" in en:
			en.set("velocity", kb)


func _gust_hero(hero: Node2D) -> void:
	var kb := Vector2(float(dir) * GUST_KNOCKBACK, -160.0)
	var hc: Node = hero.get_node_or_null("HealthComponent")
	if hc != null and hc.has_method("take_damage"):
		hc.call("take_damage", GUST_DAMAGE, kb, &"gust")
	if "velocity" in hero:
		hero.set("velocity", kb)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.2)


func _draw() -> void:
	var t: float = phase_progress()
	var mouth := Vector2(0, -LANE_H * 0.5)
	var d: float = float(dir)
	# Grille.
	for i in range(5):
		var y: float = -8.0 - float(i) * 18.0
		draw_line(Vector2(-6, y), Vector2(6, y), Ch3Style.white(0.4), 1.5)
	draw_rect(Rect2(-8, -LANE_H, 16, LANE_H), Ch3Style.white(0.25), false, 1.0)
	match phase:
		&"inhale":
			# Concentric half-rings contracting into the mouth.
			for k in range(3):
				var r: float = lerpf(80.0, 8.0, fmod(t * 1.5 + float(k) / 3.0, 1.0))
				_half_ring(mouth, r, d, Ch3Style.white(0.12 + 0.12 * (1.0 - r / 80.0)))
		&"warn":
			var blink: float = 0.4 + 0.5 * absf(sin(t * PI * 4.0))
			for k in range(3):
				_half_ring(mouth, 14.0 + float(k) * 16.0, d, Ch3Style.red(blink * (0.9 - float(k) * 0.25)))
		&"exhale":
			for k in range(4):
				var r2: float = lerpf(12.0, lane_length(), fmod(t + float(k) * 0.25, 1.0))
				_half_ring(mouth, r2, d, Ch3Style.red(0.35 * (1.0 - r2 / lane_length())))
			# Gust streaks along the lane.
			var rng := RandomNumberGenerator.new()
			rng.seed = int(clock * 20.0)
			for s in range(10):
				var sx: float = rng.randf() * lane_length()
				var sy: float = -rng.randf_range(8.0, LANE_H - 8.0)
				draw_line(Vector2(d * sx, sy), Vector2(d * (sx + 26.0), sy), Ch3Style.white(0.25), 1.0)
		_:
			pass
	# Lane end marker.
	var tip_x: float = d * lane_length()
	Ch3Style.dashed(self, Vector2(tip_x, 0), Vector2(tip_x, -LANE_H), Ch3Style.red(0.18), 1.0, 4.0, 6.0)


func _half_ring(c: Vector2, r: float, d: float, col: Color) -> void:
	var a0: float = -PI * 0.5 if d > 0.0 else PI * 0.5
	draw_arc(c, r, a0, a0 + PI, 20, col, 1.5)
