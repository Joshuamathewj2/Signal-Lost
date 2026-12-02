class_name HeroTurntable
extends Control

## HeroTurntable (v4 title screen): the hero turning a slow 360 degrees on a
## sonar pedestal, left of the menu. Art: data/manifests/hero_turnaround.json,
## eight views 45 degrees apart (front -> right profile -> back -> left
## profile). Between two views the next one cross-fades in while the figure's
## width breathes with |cos|, so the turn reads continuous instead of an 8-step
## flip-book. Under it: a red pedestal ellipse whose tick marks rotate with the
## hero, and a sonar ring that pings outward once per turn quarter.
## Hidden while the menu's own buttons are hidden (Armory / Awards / Settings).

const UNIT: String = "hero_turnaround"
const ANIM: StringName = &"turn"
const VIEWS: int = 8
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)

## Degrees per second (one full turn in 360 / speed seconds).
@export var speed: float = 40.0
## Hero height as a fraction of this control's height.
@export var fill: float = 0.62

var angle: float = 0.0
var _a: ManifestSprite = null
var _b: ManifestSprite = null
var _stage: Node2D = null
var _ping: float = 0.0
var _frame_h: float = 896.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage = Node2D.new()
	add_child(_stage)
	_a = _make_view()
	_b = _make_view()
	var m: Dictionary = ManifestLoader.load_manifest(UNIT)
	var frames: Array = ((m.get("animations", {}) as Dictionary).get(String(ANIM), {}) as Dictionary).get("frames", [])
	for f in frames:
		_frame_h = maxf(_frame_h, float((f as Dictionary).get("h", 0)))
	_layout()
	resized.connect(_layout)


func _make_view() -> ManifestSprite:
	var s := ManifestSprite.new()
	s.procedural_enabled = false
	_stage.add_child(s)
	s.unit = UNIT
	s.play_anim(ANIM)
	s.pause()
	return s


func _layout() -> void:
	if _stage == null:
		return
	_stage.position = Vector2(size.x * 0.5, size.y * 0.84)
	var k: float = size.y * fill / maxf(_frame_h, 1.0)
	for s in [_a, _b]:
		s.set_display_scale(k)


func _process(delta: float) -> void:
	var menu_box: CanvasItem = get_parent().get_node_or_null("CenterContainer") as CanvasItem if get_parent() != null else null
	visible = menu_box == null or menu_box.visible
	if not visible:
		return
	angle = fposmod(angle + speed * delta, 360.0)
	var step: float = 360.0 / float(VIEWS)
	var i: int = int(floor(angle / step)) % VIEWS
	var t: float = fmod(angle, step) / step
	# Ease the hand-off so each view holds a moment, then turns.
	var blend: float = smoothstep(0.8, 1.0, t)
	_a.frame = i
	_b.frame = (i + 1) % VIEWS
	_a.modulate.a = 1.0 - blend
	_b.modulate.a = blend
	# Width breathes as the body turns edge-on and back.
	var w: float = 0.9 + 0.1 * absf(cos(deg_to_rad(angle * 2.0)))
	_stage.scale = Vector2(w, 1.0)
	_ping += delta
	if _ping > 360.0 / speed / 4.0:
		_ping = 0.0
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = Vector2(size.x * 0.5, size.y * 0.84)
	var rx: float = size.y * 0.22
	var ry: float = rx * 0.22
	# Pedestal: ellipse rim + rotating tick marks (front half drawn brighter).
	_ellipse(c, rx, ry, Color(RED, 0.85), 2.0)
	_ellipse(c, rx * 0.72, ry * 0.72, Color(1, 1, 1, 0.25), 1.0)
	for k in 24:
		var a: float = deg_to_rad(angle + float(k) * 15.0)
		var p: Vector2 = c + Vector2(cos(a) * rx, sin(a) * ry)
		var front: bool = sin(a) > 0.0
		var len: float = 6.0 if k % 6 == 0 else 3.0
		draw_line(p, p + Vector2(0.0, len), Color(1, 1, 1, 0.8 if front else 0.2), 1.0)
	# Sonar ping travelling out from the pedestal four times per turn.
	var period: float = 360.0 / speed / 4.0
	var q: float = clampf(_ping / period, 0.0, 1.0)
	_ellipse(c, rx * (1.0 + q * 1.6), ry * (1.0 + q * 1.6), Color(1, 1, 1, 0.35 * (1.0 - q)), 1.0)
	# Thin floor line.
	draw_line(c + Vector2(-rx * 1.9, 0.0), c + Vector2(rx * 1.9, 0.0), Color(1, 1, 1, 0.08), 1.0)


func _ellipse(c: Vector2, rx: float, ry: float, col: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for k in 65:
		var a: float = TAU * float(k) / 64.0
		pts.append(c + Vector2(cos(a) * rx, sin(a) * ry))
	draw_polyline(pts, col, w, true)
