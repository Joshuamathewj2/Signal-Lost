class_name Ch3Bell
extends Area2D

## Ch3Bell
## A cathedral bell on a chain. Rings when any hero attack hits it (the hero
## HitboxComponent masks layer 5 and calls on_hit) or when a Normal / Scream
## wavefront reaches it (Whispers are too soft). A ring is a lure (noise r 340,
## DECOY / "lure") plus a free Normal reveal centred on the bell. Bells in the
## same `group` feed a Ch3BellGate. A bell's own reveal never rings other bells.

signal rung(bell: Ch3Bell)

const LURE_RADIUS: float = 340.0
const LURE_LOUDNESS: float = 1.8
const RING_COOLDOWN: float = 0.6
const CHAIN_LEN: float = 44.0
const BELL_H: float = 26.0
const BELL_W: float = 24.0

@export var group: String = ""

var swing: float = 0.0
var swing_v: float = 0.0
var flash: float = 0.0
var ring_count: int = 0
var _cooldown: float = 0.0


func _ready() -> void:
	add_to_group(&"ch3_bells")
	add_to_group(&"wave_reactive")
	add_to_group(&"interactable")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(5, true)
	monitoring = false
	monitorable = true
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(BELL_W + 12.0, BELL_H + 12.0)
	cs.shape = shape
	add_child(cs)


## Hero melee (HitboxComponent._on_area_entered).
func on_hit(_hitbox: Area2D) -> void:
	ring(-signf(_hitbox.global_position.x - global_position.x) if _hitbox != null else 1.0)


func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if Ch3Style.tier_of(profile) < 1:
		swing_v += signf(global_position.x - origin.x) * 0.8
		return
	if is_bell_origin(get_tree(), origin):
		return
	ring(signf(global_position.x - origin.x))


## A wavefront centred on a bell is that bell's own reveal: it must not chain.
static func is_bell_origin(tree: SceneTree, origin: Vector2) -> bool:
	if tree == null:
		return false
	for b in tree.get_nodes_in_group(&"ch3_bells"):
		if b is Node2D and (b as Node2D).global_position.distance_to(origin) < 4.0:
			return true
	return false


func ring(push_dir: float = 1.0) -> void:
	if _cooldown > 0.0:
		return
	_cooldown = RING_COOLDOWN
	ring_count += 1
	flash = 1.0
	swing_v += (push_dir if push_dir != 0.0 else 1.0) * 5.0
	if NoiseBus != null and is_inside_tree():
		var ev := NoiseEvent.make(global_position, LURE_RADIUS, LURE_LOUDNESS, NoiseEvent.NoiseType.DECOY, self)
		ev.tag = &"lure"
		NoiseBus.emit_noise(ev)
	if is_inside_tree():
		var sonar: Node = get_tree().get_first_node_in_group(&"sonar_system")
		if sonar != null and sonar.has_method("spawn") and GameConfig != null:
			sonar.call("spawn", GameConfig.pulse_for_tier(1), global_position)
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.12)
	if AudioManager != null:
		AudioManager.play_sfx(&"lantern_clink", global_position, 0.45)
	rung.emit(self)
	queue_redraw()


func _physics_process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	flash = maxf(0.0, flash - delta * 1.4)
	var acc: float = -22.0 * swing - 1.8 * swing_v
	swing_v += acc * delta
	swing += swing_v * delta
	swing = clampf(swing, -0.7, 0.7)
	queue_redraw()


func _draw() -> void:
	# The node sits at the bell's centre; the chain runs up to its anchor, and
	# the drawing swings around that anchor (idle sway keeps it alive).
	var top := Vector2(0, -BELL_H * 0.5)
	var anchor := top - Vector2(0, CHAIN_LEN)
	var ang: float = swing + sin(Time.get_ticks_msec() / 1000.0 * 0.9 + position.x) * 0.02
	draw_set_transform_matrix(Transform2D(ang, anchor) * Transform2D(0.0, -anchor))
	draw_line(anchor + Vector2(-6, 0), anchor + Vector2(6, 0), Ch3Style.white(0.4), 1.0)
	var link_y: float = top.y
	var i: int = 0
	while link_y > top.y - CHAIN_LEN:
		var r := Rect2(-2.5 if i % 2 == 0 else -1.0, link_y - 6.0, 5.0 if i % 2 == 0 else 2.0, 6.0)
		draw_rect(r, Ch3Style.white(0.45), false, 1.0)
		link_y -= 6.0
		i += 1
	# Bell body: crown, shoulders, flared lip.
	var w: float = BELL_W * 0.5
	var pts := PackedVector2Array([
		top + Vector2(-3, 0), top + Vector2(3, 0),
		Vector2(w * 0.55, -BELL_H * 0.32), Vector2(w * 0.7, BELL_H * 0.15),
		Vector2(w + 3.0, BELL_H * 0.5), Vector2(-w - 3.0, BELL_H * 0.5),
		Vector2(-w * 0.7, BELL_H * 0.15), Vector2(-w * 0.55, -BELL_H * 0.32),
	])
	draw_colored_polygon(pts, Ch3Style.BLACK)
	var outline: PackedVector2Array = pts.duplicate()
	outline.append(pts[0])
	draw_polyline(outline, Ch3Style.white(0.9), 1.5)
	# Waist band + clapper.
	draw_line(Vector2(-w * 0.66, 0.0), Vector2(w * 0.66, 0.0), Ch3Style.white(0.5), 1.0)
	var clap := Vector2(sin(-swing * 1.5) * 4.0, BELL_H * 0.5 + 2.0)
	draw_line(Vector2(0, -2), clap, Ch3Style.white(0.6), 1.0)
	draw_circle(clap, 2.5, Ch3Style.white(0.8))
	# Red rim flash on ring + expanding ring.
	var lip_a := Vector2(-w - 3.0, BELL_H * 0.5)
	var lip_b := Vector2(w + 3.0, BELL_H * 0.5)
	draw_line(lip_a, lip_b, Ch3Style.red(0.35 + flash * 0.65), 2.0 + flash * 2.0)
	if flash > 0.0:
		draw_arc(Vector2.ZERO, 20.0 + (1.0 - flash) * 46.0, 0.0, TAU, 32, Ch3Style.red(flash * 0.7), 1.5)
