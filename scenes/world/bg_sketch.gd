class_name BgSketch
extends Node2D

## BgSketch
## One background silhouette drawn as line-work in a single _draw (no node per
## line). Optional slow motion that only touches the transform, so the lines
## are never re-tessellated:
## - drift: floating fragments bob around their spawn point and spin slowly
## - sway: hanging things swing around their origin (the anchor); with
##   noise_reactive they swing harder after a loud NoiseBus event.
## Palette rule (spec §4): white <= 18 % alpha, red <= 35 % alpha.

const MAX_WHITE_A: float = 0.18
const MAX_RED_A: float = 0.35

## [points: PackedVector2Array, color: Color, width: float]
var strokes: Array = []
## [points: PackedVector2Array, color: Color] filled (black backing only).
var fills: Array = []

var drift_amp: Vector2 = Vector2.ZERO
var drift_speed: float = 0.0
var spin_speed: float = 0.0
var sway_amp: float = 0.0
var sway_speed: float = 0.0
var noise_reactive: bool = false

var _t: float = 0.0
var _home: Vector2 = Vector2.ZERO
var _excite: float = 0.0


func _ready() -> void:
	material = BgSketch.unshaded()
	_home = position
	_t = fposmod(position.x * 0.013 + position.y * 0.007, TAU)
	var moving: bool = drift_amp != Vector2.ZERO or spin_speed != 0.0 or sway_amp != 0.0
	set_process(moving)
	if noise_reactive and NoiseBus != null:
		NoiseBus.noise_emitted.connect(_on_noise)


static var _mat: CanvasItemMaterial = null

static func unshaded() -> CanvasItemMaterial:
	if _mat == null:
		_mat = CanvasItemMaterial.new()
		_mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _mat


## Clamps a colour to the background palette budget.
static func safe(c: Color) -> Color:
	var is_red: bool = c.r > 0.5 and c.g < 0.2 and c.b < 0.2
	if is_red:
		return Color(0.878, 0.0, 0.0, minf(c.a, MAX_RED_A))
	var v: float = 0.0 if c.r + c.g + c.b < 0.3 else 1.0
	if v == 0.0:
		return Color(0, 0, 0, c.a)
	return Color(1, 1, 1, minf(c.a, MAX_WHITE_A))


func line(a: Vector2, b: Vector2, c: Color, w: float = 1.0) -> void:
	strokes.append([PackedVector2Array([a, b]), BgSketch.safe(c), w])


func poly(pts: PackedVector2Array, c: Color, w: float = 1.0, closed: bool = false) -> void:
	if pts.size() < 2:
		return
	var p: PackedVector2Array = pts
	if closed:
		p = pts.duplicate()
		p.append(pts[0])
	strokes.append([p, BgSketch.safe(c), w])


func rect(r: Rect2, c: Color, w: float = 1.0) -> void:
	poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), c, w, true)


func arc(center: Vector2, radius: float, a0: float, a1: float, c: Color, w: float = 1.0, segs: int = 24) -> void:
	var pts := PackedVector2Array()
	for i in range(segs + 1):
		var a: float = lerpf(a0, a1, float(i) / float(segs))
		pts.append(center + Vector2(cos(a), sin(a)) * radius)
	strokes.append([pts, BgSketch.safe(c), w])


## A black silhouette fill (hides what lies behind, e.g. a bell body).
func fill(pts: PackedVector2Array) -> void:
	fills.append([pts, Color(0, 0, 0, 1)])


func _on_noise(event: NoiseEvent) -> void:
	if event == null or event.loudness < 1.2:
		return
	var cam: Camera2D = get_viewport().get_camera_2d() if is_inside_tree() else null
	var k: float = 1.0
	if cam != null:
		k = clampf(1.0 - cam.get_screen_center_position().distance_to(event.position) / 900.0, 0.0, 1.0)
	_excite = minf(3.0, _excite + event.loudness * k * 0.8)


func _process(delta: float) -> void:
	_t += delta
	_excite = maxf(0.0, _excite - delta * 0.6)
	if drift_amp != Vector2.ZERO:
		position = _home + Vector2(sin(_t * drift_speed) * drift_amp.x, sin(_t * drift_speed * 0.7 + 1.3) * drift_amp.y)
	if spin_speed != 0.0:
		rotation += spin_speed * delta
	if sway_amp != 0.0:
		rotation = sin(_t * sway_speed) * sway_amp * (1.0 + _excite)


func _draw() -> void:
	for f in fills:
		draw_colored_polygon(f[0], f[1])
	for s in strokes:
		draw_polyline(s[0], s[1], s[2])
