class_name BossCuratorVisual
extends Node2D

## BossCuratorVisual
## THE CURATOR, procedural tri-colour line-art (no sprite sheet): a 3-tile-tall
## robed silhouette with an organ-pipe spine, a tuning-fork halo, a hand bell
## and one red eye. Self-lit (unshaded) so it reads in pitch black.
## Origin = the feet; everything is drawn upward (y < 0) and mirrored by facing.
## Shared by the real boss and its echo decoys (identical on purpose).
##   telegraph(t)   outline turns red for t s (every attack's wind-up)
##   eye_flare(t)   the eye blazes and throws a ring (Silent Lunge tell)
##   set_dead_air() phase II: only the eye shows, the outline flashes red per step
##   show_glyphs()  Borrowed Rhythm sequence over the head (◇ ◆ »)
##   shatter()      white burst (echoes)

const WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)  # #E00000
const BLACK: Color = Color(0.0, 0.0, 0.0, 1.0)
const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const HEIGHT: float = 96.0
const EYE: Vector2 = Vector2(4.0, -75.0)
const STEP_FLASH_TIME: float = 0.3

## idle | walk | toll_raise | toll_slam | chord | dash | stagger | defeat
var pose: StringName = &"idle"
var facing: int = -1
var dead_air: bool = false

var _t: float = 0.0
var _tell_left: float = 0.0
var _flash_left: float = 0.0
var _flare_left: float = 0.0
var _flare_total: float = 0.0
var _step_left: float = 0.0
var _shatter_t: float = -1.0
var _glyphs: Label = null
var _glyph_tween: Tween = null


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 3
	_glyphs = Label.new()
	_glyphs.visible = false
	_glyphs.position = Vector2(-60.0, -HEIGHT - 44.0)
	_glyphs.size = Vector2(120.0, 24.0)
	_glyphs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_glyphs.add_theme_font_override(&"font", FONT)
	_glyphs.add_theme_font_size_override(&"font_size", 18)
	_glyphs.add_theme_color_override(&"font_color", RED)
	_glyphs.use_parent_material = true
	add_child(_glyphs)


func set_facing(dir: int) -> void:
	if dir != 0:
		facing = 1 if dir > 0 else -1


func set_pose(p: StringName) -> void:
	pose = p


func telegraph(duration: float) -> void:
	_tell_left = maxf(_tell_left, duration)


func flash(duration: float = 0.08) -> void:
	_flash_left = duration


func eye_flare(duration: float) -> void:
	_flare_left = duration
	_flare_total = maxf(duration, 0.01)


func set_dead_air(on: bool) -> void:
	dead_air = on


## Phase II footstep: the whole outline flashes red for a moment.
func step_flash() -> void:
	_step_left = STEP_FLASH_TIME


func is_telegraphing() -> bool:
	return _tell_left > 0.0


func show_glyphs(text: String, duration: float) -> void:
	_glyphs.text = text
	_glyphs.visible = true
	_glyphs.modulate.a = 1.0
	if _glyph_tween != null and _glyph_tween.is_valid():
		_glyph_tween.kill()
	_glyph_tween = create_tween()
	_glyph_tween.tween_interval(maxf(duration - 0.15, 0.05))
	_glyph_tween.tween_property(_glyphs, "modulate:a", 0.0, 0.15)
	_glyph_tween.tween_callback(func() -> void: _glyphs.visible = false)


func shatter() -> void:
	_shatter_t = 0.0


func _process(delta: float) -> void:
	_t += delta
	_tell_left = maxf(_tell_left - delta, 0.0)
	_flash_left = maxf(_flash_left - delta, 0.0)
	_flare_left = maxf(_flare_left - delta, 0.0)
	_step_left = maxf(_step_left - delta, 0.0)
	if _shatter_t >= 0.0:
		_shatter_t += delta
	queue_redraw()


func _x(v: Vector2) -> Vector2:
	return Vector2(v.x * float(facing), v.y)


func _line(a: Vector2, b: Vector2, col: Color, w: float = 1.5) -> void:
	draw_line(_x(a), _x(b), col, w, true)


func _poly(points: PackedVector2Array, fill: Color, outline: Color, w: float = 1.5) -> void:
	var pts := PackedVector2Array()
	for p in points:
		pts.append(_x(p))
	draw_colored_polygon(pts, fill)
	if outline.a > 0.0:
		var closed := pts.duplicate()
		closed.append(pts[0])
		draw_polyline(closed, outline, w, true)


func _draw() -> void:
	if _shatter_t >= 0.0:
		_draw_shatter()
		return
	var line_col: Color = WHITE
	if _tell_left > 0.0:
		line_col = RED
	var alpha: float = 1.0
	if dead_air:
		# Only the eye is drawn, plus a red outline flash on every footstep.
		alpha = 0.0
		if _step_left > 0.0:
			alpha = _step_left / STEP_FLASH_TIME
			line_col = RED
		if _tell_left > 0.0:
			alpha = maxf(alpha, 0.55)
	line_col.a = alpha
	var fill: Color = WHITE if _flash_left > 0.0 else BLACK
	fill.a = 1.0 if alpha > 0.0 else 0.0

	var sway: float = sin(_t * 1.6) * 1.2
	var crouch: float = 6.0 if pose == &"stagger" or pose == &"toll_slam" else 0.0
	var lean: float = 8.0 if pose == &"dash" else 0.0
	var top: float = -HEIGHT + crouch

	if alpha > 0.0:
		# Organ-pipe spine: five pipes rising behind the shoulders.
		var pipe_h: Array[float] = [30.0, 40.0, 50.0, 40.0, 30.0]
		for i in 5:
			var px: float = -14.0 + float(i) * 4.0 - lean * 0.3
			var py_top: float = top + 22.0 - pipe_h[i] * 0.55
			_line(Vector2(px, top + 34.0), Vector2(px, py_top), line_col, 1.25)
			_line(Vector2(px - 1.5, py_top), Vector2(px + 1.5, py_top), line_col, 1.25)
			_line(Vector2(px - 1.0, py_top + 6.0), Vector2(px + 1.0, py_top + 8.0), line_col, 1.0)

		# Robe: tall tapering silhouette, black-filled so it occludes the background.
		var robe := PackedVector2Array([
			Vector2(-20.0 + sway, 0.0), Vector2(-16.0, -20.0), Vector2(-15.0 + lean, top + 30.0),
			Vector2(-9.0 + lean, top + 18.0), Vector2(0.0 + lean, top + 12.0), Vector2(9.0 + lean, top + 18.0),
			Vector2(14.0 + lean, top + 30.0), Vector2(16.0, -20.0), Vector2(22.0 + sway, 0.0)])
		_poly(robe, fill, line_col)
		# Hood.
		var hood := PackedVector2Array([
			Vector2(-8.0 + lean, top + 24.0), Vector2(-7.0 + lean, top + 8.0), Vector2(0.0 + lean, top + 2.0),
			Vector2(8.0 + lean, top + 9.0), Vector2(8.0 + lean, top + 24.0)])
		_poly(hood, fill, line_col)
		# Hem folds.
		for fx in [-10.0, -2.0, 7.0]:
			_line(Vector2(fx, -4.0), Vector2(fx * 0.6 + lean * 0.5, -36.0), line_col, 1.0)

		# Tuning-fork halo above the hood.
		var hy: float = top - 2.0
		_line(Vector2(lean, top + 2.0), Vector2(lean, hy), line_col, 1.25)
		draw_arc(_x(Vector2(lean, hy - 4.0)), 5.0, 0.0, PI, 10, line_col, 1.25, true)
		_line(Vector2(lean - 5.0, hy - 4.0), Vector2(lean - 5.0, hy - 18.0), line_col, 1.25)
		_line(Vector2(lean + 5.0, hy - 4.0), Vector2(lean + 5.0, hy - 18.0), line_col, 1.25)
		if _tell_left > 0.0:
			var hum: float = 2.0 + 2.0 * sin(_t * 40.0)
			_line(Vector2(lean - 8.0 - hum, hy - 14.0), Vector2(lean - 8.0 - hum, hy - 8.0), line_col, 1.0)
			_line(Vector2(lean + 8.0 + hum, hy - 14.0), Vector2(lean + 8.0 + hum, hy - 8.0), line_col, 1.0)

		# Arm + hand bell.
		var shoulder := Vector2(10.0 + lean, top + 32.0)
		var bell := Vector2(22.0, -38.0)
		match pose:
			&"toll_raise":
				bell = Vector2(18.0, top - 4.0)
			&"toll_slam":
				bell = Vector2(26.0, -8.0)
			&"chord":
				bell = Vector2(30.0, -54.0 + 10.0 * sin(_t * 30.0))
			&"dash":
				bell = Vector2(-18.0, -44.0)
		_line(shoulder, bell + Vector2(0.0, -8.0), line_col, 1.5)
		var bell_poly := PackedVector2Array([
			bell + Vector2(-3.0, -8.0), bell + Vector2(3.0, -8.0), bell + Vector2(6.0, 2.0), bell + Vector2(-6.0, 2.0)])
		_poly(bell_poly, fill, line_col, 1.25)

	# The one red eye (always visible: the only thing you see in Dead Air).
	var eye: Vector2 = _x(EYE + Vector2(lean, crouch))
	var eye_r: float = 2.6
	if _flare_left > 0.0:
		var k: float = 1.0 - _flare_left / _flare_total
		eye_r = 3.6 + 1.5 * sin(_t * 30.0)
		draw_arc(eye, 6.0 + 26.0 * k, 0.0, TAU, 28, Color(RED.r, RED.g, RED.b, 1.0 - k), 1.5, true)
	draw_circle(eye, eye_r, RED)
	if pose == &"defeat":
		draw_circle(eye, eye_r * 0.5, BLACK)


func _draw_shatter() -> void:
	var k: float = clampf(_shatter_t / 0.35, 0.0, 1.0)
	var col := Color(1.0, 1.0, 1.0, 1.0 - k)
	var c := Vector2(0.0, -HEIGHT * 0.5)
	for i in 12:
		var a: float = TAU * float(i) / 12.0 + 0.3
		var r0: float = 8.0 + 40.0 * k
		draw_line(c + Vector2(cos(a), sin(a)) * r0, c + Vector2(cos(a), sin(a)) * (r0 + 10.0), col, 1.5, true)
	draw_arc(c, 10.0 + 50.0 * k, 0.0, TAU, 32, col, 1.0, true)
