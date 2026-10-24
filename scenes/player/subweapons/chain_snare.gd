class_name ChainSnare
extends Area2D

## ChainSnare
## Kusarigama heavy: the weighted chain flies 560 px/s for up to 220 px.
##  - hits an enemy -> REEL: drags it to the hero, 1 dmg (+1 Iron Reel), 25 poise, short stun
##  - hits a wall/floor -> ECHO SNARE: sticks and rings `rings` times, one lure every 1.2 s
##  - hits nothing -> retracts
## The chain is drawn from the hero's hand to the sickle while in flight.

const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const SPEED: float = 560.0
const MAX_RANGE: float = 220.0
const RING_INTERVAL: float = 1.2
const REEL_SPEED: float = 420.0

enum Mode { FLYING, SNARED, RETRACT }

var hero: Node2D = null
var direction: Vector2 = Vector2.RIGHT
var rings: int = 3
var iron_reel: bool = false
var mode: Mode = Mode.FLYING

var _travelled: float = 0.0
var _ring_timer: float = 0.4
var _rings_left: int = 0
var _ring_flash: float = 0.0
var _retract_t: float = 0.0
var _start: Vector2 = Vector2.ZERO


func _ready() -> void:
	z_index = 20
	collision_layer = 32       # Layer 6: projectile
	collision_mask = 1 | 8     # world + enemy
	var cs := CollisionShape2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 6.0
	cs.shape = circle
	add_child(cs)
	monitoring = true
	body_entered.connect(_on_body_entered)
	area_entered.connect(_on_area_entered)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	_start = global_position
	_rings_left = rings


func _physics_process(delta: float) -> void:
	match mode:
		Mode.FLYING:
			var step: float = SPEED * delta
			global_position += direction * step
			_travelled += step
			if _travelled >= MAX_RANGE:
				mode = Mode.RETRACT
		Mode.SNARED:
			_ring_timer -= delta
			_ring_flash = maxf(0.0, _ring_flash - delta)
			if _ring_timer <= 0.0:
				_ring()
		Mode.RETRACT:
			_retract_t += delta
			if _retract_t >= 0.18 or not is_instance_valid(hero):
				queue_free()
	queue_redraw()


func _on_body_entered(body: Node) -> void:
	if mode != Mode.FLYING or body == hero:
		return
	if body.is_in_group(&"enemies"):
		_reel(body)
	else:
		_snare()


func _on_area_entered(area: Area2D) -> void:
	if mode != Mode.FLYING:
		return
	if area is HurtboxComponent and area.get_parent() != null and area.get_parent().is_in_group(&"enemies"):
		_reel(area.get_parent())


func _reel(enemy: Node) -> void:
	mode = Mode.RETRACT
	set_deferred(&"monitoring", false)
	# A reeled enemy is hooked: it cannot evade-dash out of this hit.
	if "evade_cooldown" in enemy:
		enemy.set("evade_cooldown", 1.0)
	if "_dodge_ready_at" in enemy:
		enemy.set("_dodge_ready_at", float(Time.get_ticks_msec()) / 1000.0 + 1.5)
	var hc: Node = enemy.get_node_or_null("HealthComponent")
	if hc != null and hc.has_method("take_damage"):
		hc.call("take_damage", 2 if iron_reel else 1, Vector2.ZERO, &"chain")
	var pc: Node = enemy.get_node_or_null("PoiseComponent")
	if pc != null and pc.has_method("damage_poise"):
		pc.call("damage_poise", 25.0)
	var stun: float = 1.2 if iron_reel else 0.6
	if enemy.has_method("stagger"):
		enemy.call("stagger", stun)
	elif enemy.has_method("stun"):
		enemy.call("stun", stun)
	if enemy is Node2D and is_instance_valid(hero):
		var dx: float = signf(hero.global_position.x - (enemy as Node2D).global_position.x)
		if enemy.has_method("apply_impulse"):
			enemy.call("apply_impulse", Vector2(dx * REEL_SPEED, -140.0), 0.6)
	if is_inside_tree():
		ParticlesFactory.spawn_hit_spark(get_parent(), global_position)
		HitStop.freeze(get_tree(), 0.05)


func _snare() -> void:
	mode = Mode.SNARED
	set_deferred(&"monitoring", false)
	_ring_timer = 0.35
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 1.6)


func _ring() -> void:
	_rings_left -= 1
	_ring_timer = RING_INTERVAL
	_ring_flash = 0.5
	WeaponSpecials.emit_lure(hero if is_instance_valid(hero) else self, global_position, 300.0, 2.0)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 2.0)
	if _rings_left <= 0:
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.5)
		t.tween_callback(queue_free)


func _draw() -> void:
	var tip := Vector2.ZERO
	if mode != Mode.SNARED and is_instance_valid(hero):
		# Chain from the hero's hand, sagging slightly.
		var hand: Vector2 = to_local(hero.global_position + Vector2(direction.x * 10.0, -14.0))
		var k: float = 1.0 - clampf(_retract_t / 0.18, 0.0, 1.0)
		var end: Vector2 = hand.lerp(tip, k)
		var mid: Vector2 = (hand + end) * 0.5 + Vector2(0.0, 6.0)
		draw_polyline(PackedVector2Array([hand, mid, end]), Color(WHITE, 0.7), 1.0)
		var links: int = int(hand.distance_to(end) / 8.0)
		for i in links:
			var t: float = float(i) / float(maxi(links, 1))
			draw_circle(hand.lerp(end, t) + Vector2(0.0, 6.0 * sin(t * PI)), 1.2, Color(WHITE, 0.8))
		tip = end
	# Sickle: a curved blade with a red edge.
	var f: float = signf(direction.x) if direction.x != 0.0 else 1.0
	draw_arc(tip + Vector2(-3.0 * f, 0.0), 7.0, -PI * 0.5 if f > 0 else PI * 0.5, PI * 0.3 if f > 0 else PI * 1.7, 10, WHITE, 2.0)
	draw_line(tip + Vector2(-3.0 * f, -7.0), tip + Vector2(-3.0 * f, 4.0), RED, 1.5)
	if mode == Mode.SNARED:
		var k2: float = _ring_flash / 0.5
		draw_arc(tip, 8.0 + 26.0 * (1.0 - k2), 0.0, TAU, 24, Color(RED, k2), 2.0)
		draw_circle(tip, 2.0, RED)
