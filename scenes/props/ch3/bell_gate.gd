class_name Ch3BellGate
extends StaticBody2D

## Ch3BellGate
## A red lattice wall that opens when every bell of its `group` rang within
## `window` seconds (one chord). It counts its own clock (pauses with the
## tree). Opening bumps the "bell_chords" stat and dissolves into white sparks.

signal opened

## Pixel size of the gate (the node sits at its top-left).
@export var size: Vector2 = Vector2(32, 96)
@export var group: String = ""
@export var bells_required: int = 3
@export var window: float = 6.0

var is_open: bool = false
var clock: float = 0.0
## bell instance id -> clock time of its last ring.
var ring_times: Dictionary = {}
var _dissolve: float = 0.0
var _sparks: Array[Vector4] = []   # x, y, vx, vy
var _col: CollisionShape2D = null


func _ready() -> void:
	add_to_group(&"ch3_bell_gates")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(1, true)
	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = size
	_col.shape = shape
	_col.position = size * 0.5
	add_child(_col)
	var occ := LightOccluder2D.new()
	var occ_poly := OccluderPolygon2D.new()
	occ_poly.polygon = PackedVector2Array([Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)])
	occ.occluder = occ_poly
	occ.name = "Occluder"
	add_child(occ)
	call_deferred(&"_connect_bells")


func _connect_bells() -> void:
	if not is_inside_tree():
		return
	for b in get_tree().get_nodes_in_group(&"ch3_bells"):
		if str(b.get("group")) == group and b.has_signal("rung"):
			if not b.is_connected("rung", _on_bell_rung):
				b.connect("rung", _on_bell_rung)


func _on_bell_rung(bell: Node) -> void:
	note_ring(bell.get_instance_id())


## Records a ring at the current clock and opens the gate on a full chord.
func note_ring(bell_id: int) -> void:
	if is_open:
		return
	ring_times[bell_id] = clock
	if chord_complete(ring_times.values(), clock, window, bells_required):
		open()


## True when at least `required` distinct bells rang within `win` s of now.
static func chord_complete(times: Array, now: float, win: float, required: int) -> bool:
	var n: int = 0
	for t in times:
		if now - float(t) <= win:
			n += 1
	return n >= required


func open() -> void:
	if is_open:
		return
	is_open = true
	_dissolve = 1.0
	if _col != null:
		_col.set_deferred(&"disabled", true)
	var occ: Node = get_node_or_null("Occluder")
	if occ != null:
		occ.queue_free()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(36):
		_sparks.append(Vector4(rng.randf() * size.x, rng.randf() * size.y, rng.randf_range(-60.0, 60.0), rng.randf_range(-120.0, -10.0)))
	if Progression != null:
		Progression.bump_stat("bell_chords")
	Ch3Style.banner(self, "THE CHORD HOLDS - THE GATE OPENS")
	if AudioManager != null:
		AudioManager.play_sfx(&"door_open", global_position + size * 0.5, 0.7)
	if is_inside_tree():
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.25)
	opened.emit()


## How many bells of the chord are still "sounding" (for the gate's lights).
func live_count() -> int:
	var n: int = 0
	for t in ring_times.values():
		if clock - float(t) <= window:
			n += 1
	return n


func _physics_process(delta: float) -> void:
	clock += delta
	if is_open and _dissolve > 0.0:
		_dissolve = maxf(0.0, _dissolve - delta * 0.8)
		for i in range(_sparks.size()):
			var s: Vector4 = _sparks[i]
			_sparks[i] = Vector4(s.x + s.z * delta, s.y + s.w * delta, s.z * 0.97, s.w + 40.0 * delta)
	queue_redraw()


func _draw() -> void:
	if is_open:
		for s in _sparks:
			draw_rect(Rect2(s.x - 1.0, s.y - 1.0, 2.0, 2.0), Ch3Style.white(_dissolve * 0.9))
		if _dissolve > 0.0:
			draw_rect(Rect2(Vector2.ZERO, size), Ch3Style.red(_dissolve * 0.3), false, 1.0)
		return
	# Lattice: frame + diagonal cross-hatch.
	var c: Color = Ch3Style.red(0.85)
	draw_rect(Rect2(Vector2.ZERO, size), Ch3Style.BLACK)
	draw_rect(Rect2(Vector2.ZERO, size), c, false, 2.0)
	var step: float = 12.0
	var d: float = -size.y
	while d < size.x + size.y:
		var a := Vector2(d, 0.0)
		var b := Vector2(d + size.y, size.y)
		_clip_line(a, b, Ch3Style.red(0.45))
		_clip_line(Vector2(d + size.y, 0.0), Vector2(d, size.y), Ch3Style.red(0.45))
		d += step
	# One light per bell: lit while that bell still sounds.
	var lit: int = live_count()
	for i in range(bells_required):
		var p := Vector2(size.x * 0.5, 10.0 + float(i) * 12.0)
		draw_circle(p, 3.0, Ch3Style.BLACK)
		draw_arc(p, 3.5, 0.0, TAU, 12, c, 1.0)
		if i < lit:
			draw_circle(p, 2.5, Ch3Style.white(0.95))


func _clip_line(a: Vector2, b: Vector2, col: Color) -> void:
	# Clip segment a-b to [0, size] (Liang-Barsky, enough for the lattice).
	var t0: float = 0.0
	var t1: float = 1.0
	var d: Vector2 = b - a
	var p: Array[float] = [-d.x, d.x, -d.y, d.y]
	var q: Array[float] = [a.x, size.x - a.x, a.y, size.y - a.y]
	for i in range(4):
		if p[i] == 0.0:
			if q[i] < 0.0:
				return
		else:
			var r: float = q[i] / p[i]
			if p[i] < 0.0:
				t0 = maxf(t0, r)
			else:
				t1 = minf(t1, r)
	if t0 < t1:
		draw_line(a + d * t0, a + d * t1, col, 1.0)
