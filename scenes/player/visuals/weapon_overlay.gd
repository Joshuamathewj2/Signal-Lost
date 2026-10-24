class_name WeaponOverlay
extends Node2D

## WeaponOverlay
## Draws the active non-katana weapon on top of the hero sprite (the sprite
## sheet only has a katana), so every weapon reads at a glance:
## Naginata pole-blade, twin Kunai, Kusarigama sickle + hanging chain, the long
## Odachi across the back, and the Iron War Fan with a red edge.
## Tri-color, unshaded so it reads in the dark. Two stances: carried / striking.

const WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const DIM: Color = Color(1.0, 1.0, 1.0, 0.55)

var weapon_type: int = 0
var facing: int = 1
var striking: bool = false
var _t: float = 0.0


func _ready() -> void:
	z_index = 7
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat


func configure(type: int, dir: int, pose: StringName) -> void:
	weapon_type = type
	facing = dir if dir != 0 else facing
	var p: String = str(pose)
	striking = p.begins_with("attack") or p in ["heavy", "counter_strike", "rising_slash", "dash_slash", "plunge"]
	visible = weapon_type != 0
	queue_redraw()


func _process(delta: float) -> void:
	if weapon_type == 3: # chain sways
		_t += delta
		queue_redraw()


## Mirror a point for the facing direction.
func _p(x: float, y: float) -> Vector2:
	return Vector2(x * float(facing), y)


func _draw() -> void:
	match weapon_type:
		1: _draw_naginata()
		2: _draw_kunai()
		3: _draw_kusarigama()
		4: _draw_odachi()
		5: _draw_fan()


func _draw_naginata() -> void:
	var a: Vector2 = _p(-14, -6) if not striking else _p(-6, -16)
	var b: Vector2 = _p(22, -30) if not striking else _p(40, -18)
	draw_line(a, b, DIM, 2.0)
	var dir: Vector2 = (b - a).normalized()
	var n: Vector2 = Vector2(-dir.y, dir.x)
	draw_colored_polygon(PackedVector2Array([b, b + dir * 13.0 + n * 2.0, b + dir * 16.0, b - n * 3.0]), WHITE)
	draw_line(b - n * 3.0, b + n * 3.0, RED, 2.0)


func _draw_kunai() -> void:
	for i in 2:
		var base: Vector2 = _p(6 + i * 4, -14 + i * 4) if not striking else _p(12 + i * 6, -16 + i * 6)
		var tip: Vector2 = base + _p(9, -2)
		draw_colored_polygon(PackedVector2Array([tip, base + Vector2(0, -2.5), base + Vector2(0, 2.5)]), WHITE)
		draw_arc(base - _p(3, 0), 1.8, 0.0, TAU, 8, RED, 1.0)


func _draw_kusarigama() -> void:
	var hand: Vector2 = _p(7, -15) if not striking else _p(16, -18)
	# Sickle blade
	var blade_c: Vector2 = hand + Vector2(0, -7)
	var a0: float = -PI * 0.9 if facing > 0 else -PI * 0.1
	draw_line(hand, blade_c, DIM, 1.5)
	draw_arc(blade_c, 6.0, a0, a0 + PI * 0.8 * float(facing), 10, WHITE, 2.0)
	# Chain hanging from the pommel to the weight
	var sway: float = sin(_t * 3.0) * 4.0
	var w: Vector2 = hand + _p(-8, 14) + Vector2(sway, 0)
	var mid: Vector2 = (hand + w) * 0.5 + Vector2(sway * 0.5, 4)
	draw_polyline(PackedVector2Array([hand, mid, w]), DIM, 1.0)
	draw_circle(w, 2.5, RED)


func _draw_odachi() -> void:
	var a: Vector2 = _p(-12, -4) if not striking else _p(2, -18)
	var b: Vector2 = _p(14, -40) if not striking else _p(50, -10)
	var dir: Vector2 = (b - a).normalized()
	var n: Vector2 = Vector2(-dir.y, dir.x)
	var guard: Vector2 = a + dir * 8.0
	draw_line(a, guard, DIM, 2.5)
	draw_line(guard - n * 4.0, guard + n * 4.0, RED, 2.0)
	draw_colored_polygon(PackedVector2Array([guard + n * 1.6, b, guard - n * 1.6]), WHITE)


func _draw_fan() -> void:
	var c: Vector2 = _p(9, -14) if not striking else _p(14, -16)
	var spread: float = 1.0 if striking else 0.55
	var mid_ang: float = -PI * 0.5 + (0.6 if facing > 0 else -0.6)
	var a0: float = mid_ang - spread
	var a1: float = mid_ang + spread
	var r: float = 13.0 if striking else 10.0
	var pts := PackedVector2Array([c])
	for i in 9:
		var ang: float = lerpf(a0, a1, float(i) / 8.0)
		pts.append(c + Vector2(cos(ang), sin(ang)) * r)
	draw_colored_polygon(pts, Color(1, 1, 1, 0.85))
	for i in 5:
		var ang2: float = lerpf(a0, a1, float(i) / 4.0)
		draw_line(c, c + Vector2(cos(ang2), sin(ang2)) * r, Color(0, 0, 0, 0.6), 1.0)
	draw_arc(c, r, a0, a1, 12, RED, 1.5)
