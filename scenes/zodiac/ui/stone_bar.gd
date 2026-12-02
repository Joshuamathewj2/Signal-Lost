class_name StoneBar
extends Control

## StoneBar (Zodiac Shadows HUD): top-left, where the v4 power strip sits in the other
## modes. A CHI meter over one octagon per owned talisman: key label, a dark sweep
## while recharging, a bright ring that drains while the power runs, a frame round
## the stone picked with Z / C. The picked stone's name and power read underneath.
## Added to the HUD by TalismanController; freed with it.

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const R: float = 17.0
const GAP: float = 8.0
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)

var controller: TalismanController = null
var _denied_id: String = ""
var _denied_text: String = ""
var _denied_left: float = 0.0


func _ready() -> void:
	name = "StoneBar"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(24.0, 84.0)
	size = Vector2(12.0 * (R * 2.0 + GAP), 110.0)
	if controller != null:
		controller.stone_denied.connect(func(id: String, reason: String) -> void:
			_denied_id = id
			_denied_text = reason
			_denied_left = 1.4)


func _process(delta: float) -> void:
	if _denied_left > 0.0:
		_denied_left -= delta
	queue_redraw()


func _draw() -> void:
	if controller == null or not is_instance_valid(controller):
		return
	var owned: Array[String] = controller.owned()
	var n: int = maxi(owned.size(), 1)
	var w: float = float(n) * (R * 2.0 + GAP) - GAP
	w = maxf(w, 160.0)
	var k: float = clampf(controller.chi / maxf(controller.chi_max, 1.0), 0.0, 1.0)
	draw_string(FONT, Vector2(0.0, 10.0), "CHI", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.7))
	draw_string(FONT, Vector2(28.0, 10.0), "%d" % int(controller.chi), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.45))
	draw_rect(Rect2(0.0, 16.0, w, 5.0), Color(1, 1, 1, 0.25), false, 1.0)
	draw_rect(Rect2(1.0, 17.0, (w - 2.0) * k, 3.0), Color(0.95, 0.85, 0.55, 0.9))
	var x: float = R
	for id in owned:
		var c := Vector2(x, 28.0 + R + 4.0)
		var spec: Dictionary = controller.spec(id)
		var col: Color = Zodiac.stone_color(spec) if Zodiac != null else Color.WHITE
		var affordable: bool = controller.chi >= float(spec.get("chi", 30))
		var cd: float = controller.cooldown_left(id)
		var running: bool = controller.is_active(id)
		ZodiacArt.draw_stone(self, c, R, id, true, 1.0 if affordable or running else 0.45)
		if cd > 0.0 and not running:
			var frac: float = clampf(cd / maxf(float(spec.get("cooldown", 10.0)), 0.01), 0.0, 1.0)
			_sweep(c, R, frac, Color(0, 0, 0, 0.62))
			draw_string(FONT, c + Vector2(-R, 5.0), "%d" % int(ceil(cd)), HORIZONTAL_ALIGNMENT_CENTER, R * 2.0, 13, Color(1, 1, 1, 0.85))
		if running:
			var left: float = float(controller.active_left.get(id, 0.0)) / maxf(float(spec.get("duration", 1.0)), 0.01)
			draw_arc(c, R + 4.0, -PI * 0.5, -PI * 0.5 + TAU * left, 32, col, 3.0)
		if id == controller.selected:
			draw_polyline(ZodiacArt._closed(ZodiacArt.octagon(c, R + 7.5)), Color(1, 1, 1, 0.85), 1.2)
		var key: String = str(spec.get("key", ""))
		if not key.is_empty():
			draw_string(FONT, c + Vector2(-R - 2.0, -R + 2.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)
		x += R * 2.0 + GAP
	if not controller.selected.is_empty():
		var s: Dictionary = controller.spec(controller.selected)
		var line: String = "%s · %s   [X]" % [str(s.get("name", "")), str(s.get("power", ""))]
		draw_string(FONT, Vector2(0.0, 28.0 + R * 2.0 + 22.0), line, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color(1, 1, 1, 0.75))
	if owned.size() > 1:
		draw_string(FONT, Vector2(0.0, 28.0 + R * 2.0 + 38.0), "Z / C  pick", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.35))
	if _denied_left > 0.0:
		draw_string(FONT, Vector2(0.0, 28.0 + R * 2.0 + 54.0), _denied_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, RED)


## A dark pie covering `frac` of the stone (cooldown).
func _sweep(c: Vector2, r: float, frac: float, col: Color) -> void:
	if frac <= 0.0:
		return
	var pts := PackedVector2Array([c])
	var steps: int = maxi(3, int(24.0 * frac))
	for i in range(steps + 1):
		var a: float = -PI * 0.5 + TAU * frac * float(i) / float(steps)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	draw_colored_polygon(pts, col)
