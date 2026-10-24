class_name Ch3Style
extends RefCounted

## Ch3Style
## Shared tri-color palette, materials and tile helpers for the Chapter III
## props (scenes/props/ch3). Everything is procedural line-art in #000000 /
## #FFFFFF / #E00000; anything that must read in darkness is unshaded.

const TILE: float = 32.0
const WHITE: Color = Color(1.0, 1.0, 1.0, 1.0)
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)   # #E00000
const BLACK: Color = Color(0.0, 0.0, 0.0, 1.0)

static var _unshaded: CanvasItemMaterial = null
static var _reveal_shader: Shader = preload("res://shaders/flat_reveal.gdshader")


## Shared unshaded material: the item ignores lighting (always visible).
static func unshaded() -> CanvasItemMaterial:
	if _unshaded == null:
		_unshaded = CanvasItemMaterial.new()
		_unshaded.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return _unshaded


## A material that only shows where sonar light falls (like level geometry).
static func reveal_only() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _reveal_shader
	return m


static func white(a: float) -> Color:
	return Color(1.0, 1.0, 1.0, a)


static func red(a: float) -> Color:
	return Color(RED.r, RED.g, RED.b, a)


## Pulse tier of a profile: whisper 0, normal 1, scream 2 (decoy counts as normal).
static func tier_of(profile: PulseProfile) -> int:
	if profile == null:
		return 1
	match profile.id:
		&"whisper":
			return 0
		&"scream":
			return 2
		_:
			return 1


## Tile [x, y] -> the pixel point on the floor at the bottom centre of that tile.
static func tile_floor(t: Array) -> Vector2:
	return Vector2((float(t[0]) + 0.5) * TILE, (float(t[1]) + 1.0) * TILE)


## Tile [x, y] -> the pixel centre of that tile.
static func tile_center(t: Array) -> Vector2:
	return Vector2((float(t[0]) + 0.5) * TILE, (float(t[1]) + 0.5) * TILE)


## Tile rect [x, y, w, h] -> pixel Rect2.
static func tile_rect(r: Array) -> Rect2:
	return Rect2(float(r[0]) * TILE, float(r[1]) * TILE, float(r[2]) * TILE, float(r[3]) * TILE)


## Draws a dashed line (on any CanvasItem, inside its _draw).
static func dashed(ci: CanvasItem, a: Vector2, b: Vector2, col: Color, width: float = 1.5, dash: float = 6.0, gap: float = 5.0, phase: float = 0.0) -> void:
	var length: float = a.distance_to(b)
	if length <= 0.0:
		return
	var dir: Vector2 = (b - a) / length
	var d: float = -fposmod(phase, dash + gap)
	while d < length:
		var s: float = maxf(d, 0.0)
		var e: float = minf(d + dash, length)
		if e > s:
			ci.draw_line(a + dir * s, a + dir * e, col, width)
		d += dash + gap


## Text in the fallback font, centred on x.
static func label(ci: CanvasItem, pos: Vector2, text: String, col: Color, size: int = 12) -> void:
	var font: Font = ThemeDB.fallback_font
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	ci.draw_string(font, pos - Vector2(w * 0.5, 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)


## The hero, or null.
static func hero(node: Node) -> Node2D:
	if node == null or not node.is_inside_tree():
		return null
	return node.get_tree().get_first_node_in_group(&"player") as Node2D


## Toast-style banner through the HUD (duck-typed).
static func banner(node: Node, text: String) -> void:
	if node == null or not node.is_inside_tree():
		return
	var hud: Node = node.get_tree().get_first_node_in_group(&"hud")
	if hud != null and hud.has_method("show_tutorial_prompt"):
		hud.call("show_tutorial_prompt", text)
