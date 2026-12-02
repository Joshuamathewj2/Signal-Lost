class_name ZodiacArt
extends RefCounted

## ZodiacArt: art lookup + procedural placeholders for Zodiac Shadows.
## Every UI piece asks tex("<name>") first: a PNG dropped in assets/zodiac/ (Google Flow
## art, naming in assets/zodiac/GENERATION_LOG.md) replaces the drawn placeholder with
## no code change. Until then the draw_* helpers paint placeholder_* versions: an
## octagonal talisman with the stone's colour, and an Oni mask in the mask's colour.

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const ART_DIR: String = "res://assets/zodiac/"
const STONE_FACE: Color = Color(0.80, 0.76, 0.68, 1.0)
const STONE_RIM: Color = Color(0.45, 0.40, 0.34, 1.0)
const INK: Color = Color(0.02, 0.02, 0.03, 1.0)

static var _cache: Dictionary = {}


## assets/zodiac/<name>.png (also searched one folder down, e.g. ch01/), or null.
static func tex(name: String) -> Texture2D:
	if _cache.has(name):
		return _cache[name]
	var found: Texture2D = null
	for path in [ART_DIR + name + ".png", ART_DIR + "ui/" + name + ".png", ART_DIR + "stones/" + name + ".png", ART_DIR + "masks/" + name + ".png"]:
		if ResourceLoader.exists(path):
			found = load(path) as Texture2D
			break
	_cache[name] = found
	return found


static func octagon(c: Vector2, r: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in range(8):
		var a: float = TAU * (float(i) + 0.5) / 8.0
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts


## A talisman icon: Flow art "stone_<id>_icon" when present, else the placeholder.
static func draw_stone(ci: CanvasItem, c: Vector2, r: float, id: String, owned: bool, alpha: float = 1.0) -> void:
	var t: Texture2D = tex("stone_%s_icon" % id) if owned else tex("stone_%s_locked" % id)
	if t != null:
		ci.draw_texture_rect(t, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1, 1, 1, alpha))
		return
	var spec: Dictionary = Zodiac.stone(id) if Zodiac != null else {}
	var col: Color = Zodiac.stone_color(spec) if Zodiac != null else Color.WHITE
	var outer: PackedVector2Array = octagon(c, r)
	var inner: PackedVector2Array = octagon(c, r * 0.80)
	if not owned:
		ci.draw_colored_polygon(outer, Color(0.07, 0.07, 0.09, 0.9 * alpha))
		ci.draw_polyline(_closed(outer), Color(0.35, 0.35, 0.4, 0.6 * alpha), 1.5)
		_center_text(ci, c, "?", Color(0.45, 0.45, 0.5, 0.8 * alpha), int(r * 1.1))
		return
	ci.draw_colored_polygon(outer, Color(STONE_RIM, alpha))
	ci.draw_colored_polygon(inner, Color(STONE_FACE, alpha))
	ci.draw_polyline(_closed(outer), Color(col, 0.9 * alpha), maxf(1.5, r * 0.08))
	# Placeholder glyph: the stone's initial in its card colour (Flow art replaces it).
	var name: String = str(spec.get("name", id)).to_upper()
	_center_text(ci, c, name.substr(0, 1), Color(col.darkened(0.1), alpha), int(r * 1.15))


## An Oni mask (placeholder for "mask_<id>"): horned face, slanted eyes, fanged grin.
static func draw_mask(ci: CanvasItem, c: Vector2, s: float, mask_id: String, col: Color, lit: bool = true, alpha: float = 1.0) -> void:
	var t: Texture2D = tex("mask_%s" % mask_id)
	if t != null:
		# Locked masks stay recognisable: dimmed and cooled, not blacked out.
		var tint: Color = Color(1, 1, 1, alpha) if lit else Color(0.42, 0.42, 0.5, alpha * 0.85)
		ci.draw_texture_rect(t, Rect2(c - Vector2(s, s), Vector2(s, s) * 2.0), false, tint)
		return
	var face: Color = Color(col, alpha) if lit else Color(0.12, 0.12, 0.14, alpha)
	var dark: Color = Color(col.darkened(0.55), alpha) if lit else Color(0.05, 0.05, 0.06, alpha)
	# Horns
	for side in [-1.0, 1.0]:
		var horn := PackedVector2Array([
			c + Vector2(side * s * 0.42, -s * 0.55), c + Vector2(side * s * 0.78, -s * 1.08),
			c + Vector2(side * s * 0.62, -s * 0.48)])
		ci.draw_colored_polygon(horn, Color(0.85, 0.72, 0.35, alpha) if lit else dark)
	# Face: rounded brow, wide cheeks, pointed jaw
	var pts := PackedVector2Array()
	for i in range(17):
		var a: float = PI + PI * float(i) / 16.0
		pts.append(c + Vector2(cos(a) * s * 0.66, sin(a) * s * 0.62 - s * 0.05))
	pts.append(c + Vector2(s * 0.70, s * 0.25))
	pts.append(c + Vector2(s * 0.38, s * 0.78))
	pts.append(c + Vector2(0.0, s * 0.92))
	pts.append(c + Vector2(-s * 0.38, s * 0.78))
	pts.append(c + Vector2(-s * 0.70, s * 0.25))
	ci.draw_colored_polygon(pts, face)
	ci.draw_polyline(_closed(pts), dark, maxf(1.0, s * 0.04))
	# Brow ridge + eyes
	for side in [-1.0, 1.0]:
		var eye := PackedVector2Array([
			c + Vector2(side * s * 0.12, -s * 0.10), c + Vector2(side * s * 0.46, -s * 0.24),
			c + Vector2(side * s * 0.40, -s * 0.02)])
		ci.draw_colored_polygon(eye, Color(1, 1, 0.9, alpha) if lit else dark)
		ci.draw_circle(c + Vector2(side * s * 0.32, -s * 0.11), s * 0.05, Color(0.9, 0.0, 0.0, alpha) if lit else dark)
		ci.draw_line(c + Vector2(side * s * 0.08, -s * 0.22), c + Vector2(side * s * 0.52, -s * 0.36), dark, maxf(1.0, s * 0.06))
	# Mouth + fangs
	var mouth := PackedVector2Array([
		c + Vector2(-s * 0.42, s * 0.30), c + Vector2(s * 0.42, s * 0.30),
		c + Vector2(s * 0.24, s * 0.56), c + Vector2(-s * 0.24, s * 0.56)])
	ci.draw_colored_polygon(mouth, Color(0.08, 0.0, 0.0, alpha))
	for i in range(5):
		var x: float = -s * 0.32 + s * 0.16 * float(i)
		ci.draw_colored_polygon(PackedVector2Array([
			c + Vector2(x - s * 0.05, s * 0.30), c + Vector2(x + s * 0.05, s * 0.30), c + Vector2(x, s * 0.42)]),
			Color(1, 1, 0.92, alpha) if lit else dark)


static func _closed(pts: PackedVector2Array) -> PackedVector2Array:
	var out: PackedVector2Array = pts.duplicate()
	out.append(pts[0])
	return out


static func _center_text(ci: CanvasItem, c: Vector2, text: String, col: Color, size: int) -> void:
	var sz: Vector2 = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size)
	ci.draw_string(FONT, c + Vector2(-sz.x * 0.5, sz.y * 0.32), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


static func center_text(ci: CanvasItem, c: Vector2, text: String, col: Color, size: int) -> void:
	_center_text(ci, c, text, col, size)
