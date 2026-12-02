extends Area2D

## Tear puddle (Zodiac Shadows Chapter VII, Kuro / Crabkhan): a pool of black tears that
## slows the hero while they stand in it. Placed by room JSON ({"type": "tear_puddle",
## "pos": [x, y], "width": tiles}) or wept by a Crabkhan (lifetime > 0 = it dries up).
## The slow damps horizontal speed every physics frame (SLOW_FACTOR), after the hero's
## own movement has run, so any stone or weapon still works - just slower.

const SLOW_FACTOR: float = 0.86

var room_id: String = ""
var data: Dictionary = {}
var width_px: float = 56.0
var lifetime: float = 0.0       ## 0 = permanent
var _age: float = 0.0
var _hero_in: Node2D = null


func _ready() -> void:
	add_to_group(&"tear_puddles")
	process_physics_priority = 20
	if data.has("width"):
		width_px = float(data["width"]) * 32.0
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width_px, 18.0)
	cs.shape = shape
	cs.position = Vector2(0, -9)
	add_child(cs)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 1
	body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group(&"player"):
			_hero_in = b)
	body_exited.connect(func(b: Node2D) -> void:
		if b == _hero_in:
			_hero_in = null)


func hero_inside() -> bool:
	return _hero_in != null and is_instance_valid(_hero_in)


func _physics_process(delta: float) -> void:
	_age += delta
	if lifetime > 0.0 and _age >= lifetime:
		queue_free()
		return
	if hero_inside():
		var v: Vector2 = _hero_in.get("velocity")
		v.x *= SLOW_FACTOR
		_hero_in.set("velocity", v)
	queue_redraw()


func _draw() -> void:
	var fade: float = 1.0 if lifetime <= 0.0 else clampf((lifetime - _age) / 1.5, 0.0, 1.0)
	var w: float = width_px * 0.5
	var shimmer: float = 0.5 + 0.5 * sin(_age * 3.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-w, 0), Vector2(-w * 0.8, -4), Vector2(w * 0.8, -4), Vector2(w, 0),
			Vector2(w * 0.7, 3), Vector2(-w * 0.7, 3)]), Color(0.05, 0.02, 0.04, 0.85 * fade))
	draw_line(Vector2(-w * 0.6, -3), Vector2(w * 0.5, -3), Color(0.8, 0.15, 0.15, (0.25 + 0.2 * shimmer) * fade), 1.0)
