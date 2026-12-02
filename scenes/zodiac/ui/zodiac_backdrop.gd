class_name ZodiacBackdrop
extends Control

## ZodiacBackdrop: the night-temple backdrop behind every Zodiac Shadows screen (story,
## chapter cards, campaign map). Flow art "bg_zodiac" (assets/zodiac/ui/) replaces the
## painted placeholder; the cheap animated layers (drifting smoke, lantern flicker and
## the "signal lost" static) run on top of either. tint shades the scene per chapter.
## reduced_flash (setting) calms the static.

const SMOKE_COUNT: int = 9

var tint: Color = Color(0.78, 0.08, 0.1)
var moon: bool = true
var temples: bool = true
var static_amount: float = 1.0

var _t: float = 0.0
var _smoke: Array[Vector3] = []
var _glitch_y: float = -1.0
var _glitch_left: float = 0.0
var _reduced: bool = false

static var _scan_tex: ImageTexture = null


static func _scanlines() -> ImageTexture:
	if _scan_tex == null:
		var img := Image.create(1, 2048, false, Image.FORMAT_RGBA8)
		img.fill(Color(0, 0, 0, 0))
		for y in range(0, 2048, 4):
			img.set_pixel(0, y, Color(0, 0, 0, 0.12))
		_scan_tex = ImageTexture.create_from_image(img)
	return _scan_tex


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_reduced = SaveData != null and bool(SaveData.get_setting("reduced_flash", false))
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in range(SMOKE_COUNT):
		_smoke.append(Vector3(rng.randf(), rng.randf_range(0.55, 0.95), rng.randf_range(0.6, 1.4)))


func _process(delta: float) -> void:
	_t += delta
	if _glitch_left > 0.0:
		_glitch_left -= delta
	elif randf() < delta * (0.12 if _reduced else 0.45) * static_amount:
		_glitch_y = randf()
		_glitch_left = 0.12
	queue_redraw()


func _draw() -> void:
	var s: Vector2 = size
	var art: Texture2D = ZodiacArt.tex("bg_zodiac")
	if art != null:
		var scale: float = maxf(s.x / art.get_width(), s.y / art.get_height())
		var ts: Vector2 = Vector2(art.get_width(), art.get_height()) * scale
		draw_texture_rect(art, Rect2((s - ts) * 0.5 + Vector2(sin(_t * 0.05) * 8.0, 0.0), ts), false)
	else:
		_paint_placeholder(s)
	_draw_overlays(s)


## Smoke, signal-lost static, scanlines and letterbox bands (shared with TitleBackdrop).
func _draw_overlays(s: Vector2) -> void:
	# Drifting smoke (both art and placeholder).
	for v in _smoke:
		var x: float = fmod(v.x * s.x + _t * 14.0 * v.z, s.x + 400.0) - 200.0
		var y: float = v.y * s.y + sin(_t * 0.3 + v.x * 9.0) * 12.0
		for k in range(3):
			draw_circle(Vector2(x + k * 60.0 * v.z, y - k * 10.0), (70.0 + 30.0 * k) * v.z, Color(0.55, 0.55, 0.6, 0.025))
	# Signal-lost static: a torn scan band now and then.
	if _glitch_left > 0.0 and _glitch_y >= 0.0:
		var gy: float = _glitch_y * s.y
		var a: float = 0.06 if _reduced else 0.16
		for i in range(6):
			var off: float = randf_range(-30.0, 30.0)
			draw_rect(Rect2(off, gy + float(i) * 3.0, s.x, 1.5), Color(1, 1, 1, a))
		draw_rect(Rect2(0, gy - 2.0, s.x, 2.0), Color(tint, a * 2.0))
	# Fine scanlines: a 1-px-wide strip stretched across, so ONE quad per frame (a tiled
	# texture without repeat expands into a quad per tile).
	draw_texture_rect_region(_scanlines(), Rect2(Vector2.ZERO, s), Rect2(0, 0, 1, minf(s.y, 2048.0)))
	draw_rect(Rect2(0, 0, s.x, 70.0), Color(0, 0, 0, 0.35))
	draw_rect(Rect2(0, s.y - 70.0, s.x, 70.0), Color(0, 0, 0, 0.35))


## placeholder_bg_zodiac: gradient night, blood moon with a dragon ring, temple roofs,
## two lanterns.
func _paint_placeholder(s: Vector2) -> void:
	var bands: int = 24
	for i in range(bands):
		var k: float = float(i) / float(bands)
		var col: Color = Color(0.015, 0.012, 0.02).lerp(Color(tint.r * 0.22, tint.g * 0.1, tint.b * 0.12), k * k)
		draw_rect(Rect2(0, s.y * k, s.x, s.y / float(bands) + 1.0), col)
	if moon:
		var mc := Vector2(s.x * 0.72, s.y * 0.30)
		var mr: float = s.y * 0.17
		draw_circle(mc, mr * 1.6, Color(tint, 0.05))
		draw_circle(mc, mr, Color(0.86, 0.80, 0.70, 0.85))
		draw_circle(mc + Vector2(mr * 0.25, -mr * 0.1), mr * 0.9, Color(0.78, 0.70, 0.60, 0.25))
		# Dragon coiled round the moon (ink strokes).
		var pts := PackedVector2Array()
		for i in range(64):
			var a: float = TAU * float(i) / 63.0 * 1.15 + _t * 0.02
			var rr: float = mr * (1.08 + 0.08 * sin(a * 5.0))
			pts.append(mc + Vector2(cos(a), sin(a)) * rr)
		draw_polyline(pts, Color(0.05, 0.03, 0.04, 0.85), maxf(3.0, mr * 0.07))
	if temples:
		var base_y: float = s.y * 0.78
		var ink := Color(0.01, 0.01, 0.015, 1.0)
		draw_rect(Rect2(0, base_y, s.x, s.y - base_y), ink)
		for t in [[0.12, 0.9], [0.3, 0.6], [0.86, 1.1]]:
			_pagoda(Vector2(s.x * float(t[0]), base_y), s.y * 0.11 * float(t[1]), ink)
		for lx in [0.22, 0.64]:
			var lp := Vector2(s.x * lx, base_y - s.y * 0.06)
			var fl: float = 0.75 + 0.25 * sin(_t * 7.0 + lx * 20.0)
			draw_circle(lp, 40.0, Color(1.0, 0.45, 0.15, 0.06 * fl))
			draw_circle(lp, 9.0, Color(1.0, 0.55, 0.2, 0.55 * fl))


func _pagoda(base: Vector2, h: float, ink: Color) -> void:
	var w: float = h * 1.4
	var y: float = base.y
	for tier in range(3):
		var tw: float = w * (1.0 - 0.22 * float(tier))
		draw_rect(Rect2(base.x - tw * 0.32, y - h * 0.32, tw * 0.64, h * 0.32), ink)
		draw_colored_polygon(PackedVector2Array([
			Vector2(base.x - tw * 0.62, y - h * 0.30), Vector2(base.x + tw * 0.62, y - h * 0.30),
			Vector2(base.x + tw * 0.34, y - h * 0.46), Vector2(base.x - tw * 0.34, y - h * 0.46)]), ink)
		y -= h * 0.46
	draw_line(Vector2(base.x, y), Vector2(base.x, y - h * 0.3), ink, 2.0)
