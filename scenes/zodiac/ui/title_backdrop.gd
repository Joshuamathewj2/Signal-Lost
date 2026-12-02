class_name TitleBackdrop
extends ZodiacBackdrop

## TitleBackdrop: the refreshed SIGNAL LOST title background (Zodiac Shadows art pass).
## The Google Flow painting "bg_zodiac" (night temples, dragon across the moon, mist,
## lanterns) drifting slowly, dimmed so the menu reads, with ZodiacBackdrop's smoke and
## "signal lost" static on top. Without the art file it draws nothing at all, so the
## menu falls back to its original plain background. Full-rect, mouse-ignore, no input.

const DIM: float = 0.35          ## black over the painting, for menu legibility
const DRIFT_PX: float = 14.0


func _ready() -> void:
	super._ready()
	show_behind_parent = false
	moon = false
	temples = false
	static_amount = 0.6


func _draw() -> void:
	var art: Texture2D = ZodiacArt.tex("bg_zodiac")
	if art == null:
		return
	var s: Vector2 = size
	var k: float = maxf(s.x / art.get_width(), s.y / art.get_height()) * 1.03
	var ts: Vector2 = Vector2(art.get_width(), art.get_height()) * k
	var drift: Vector2 = Vector2(sin(_t * 0.04) * DRIFT_PX, cos(_t * 0.03) * DRIFT_PX * 0.5)
	draw_texture_rect(art, Rect2((s - ts) * 0.5 + drift, ts), false)
	draw_rect(Rect2(Vector2.ZERO, s), Color(0, 0, 0, DIM))
	_draw_overlays(s)
