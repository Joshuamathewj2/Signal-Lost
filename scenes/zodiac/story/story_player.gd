class_name StoryPlayer
extends Control

## StoryPlayer: the Zodiac Shadows opening story (data/zodiac/campaign.json "story").
## Ink-wash panels on the night backdrop, each line typed out.
##   Enter / Space / click   finish the line, then next panel
##   SKIP button, Esc        skip the whole story
##   hold anywhere 1 s       skip (touch)
## Emits finished once (skipped or not); the caller marks it seen.

signal finished(skipped: bool)

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const THEME: Theme = preload("res://resources/theme/ui_theme.tres")
const CPS: float = 42.0
const HOLD_SKIP: float = 1.0

var panels: Array = []

var _index: int = 0
var _shown: float = 0.0
var _hold: float = 0.0
var _done: bool = false
var _t: float = 0.0
var _backdrop: ZodiacBackdrop = null
var _art: Control = null
var _text: Label = null
var _title: Label = null
var _hint: Label = null
var _skip: Button = null


func _ready() -> void:
	add_to_group(&"modal_overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	if panels.is_empty() and Zodiac != null:
		panels = Zodiac.campaign.get("story", [])
	_backdrop = ZodiacBackdrop.new()
	add_child(_backdrop)
	_art = _PanelArt.new()
	_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_art)
	_title = _label(64, Color(0.878, 0, 0))
	_title.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_title.position = Vector2(-600, 120)
	_title.size = Vector2(1200, 80)
	add_child(_title)
	_text = _label(34, Color(0.92, 0.9, 0.86))
	_text.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_text.position = Vector2(-760, -300)
	_text.size = Vector2(1520, 180)
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_text)
	_hint = _label(18, Color(1, 1, 1, 0.4))
	_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_hint.position = Vector2(-600, -90)
	_hint.size = Vector2(1200, 30)
	_hint.text = "ENTER  next      ESC  skip      hold to skip"
	add_child(_hint)
	_skip = Button.new()
	_skip.text = "SKIP  ▸▸"
	_skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_skip.position = Vector2(-220, 40)
	_skip.size = Vector2(180, 52)
	_skip.focus_mode = Control.FOCUS_NONE
	_skip.pressed.connect(skip)
	add_child(_skip)
	_show(0)


func _label(size_px: int, col: Color) -> Label:
	var l := Label.new()
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size_px)
	l.add_theme_color_override(&"font_color", col)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _show(i: int) -> void:
	_index = i
	_shown = 0.0
	var p: Dictionary = panels[i] if i < panels.size() else {}
	_title.text = str(p.get("title", ""))
	_text.text = str(p.get("text", ""))
	_text.visible_characters = 0
	_art.set("art", str(p.get("art", "")))
	_art.set("age", 0.0)


func _process(delta: float) -> void:
	_t += delta
	if _done:
		return
	_shown += delta * CPS
	_text.visible_characters = int(_shown)
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) or Input.is_action_pressed(&"ui_accept"):
		_hold += delta
		if _hold >= HOLD_SKIP:
			_finish(true)
	else:
		_hold = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if _done:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		_finish(true)
	elif event.is_action_pressed(&"ui_accept") or (event is InputEventMouseButton and (event as InputEventMouseButton).pressed):
		advance()
	else:
		return
	get_viewport().set_input_as_handled()


## Finish typing, or go to the next panel. Public for tests.
func advance() -> void:
	if _text.visible_characters >= 0 and _text.visible_characters < _text.text.length():
		_shown = float(_text.text.length())
		_text.visible_characters = -1
		return
	if _index + 1 < panels.size():
		_show(_index + 1)
	else:
		_finish(false)


## Skips the whole story (SKIP button, Esc, hold). Public (tests).
func skip() -> void:
	_finish(true)


func _finish(skipped: bool) -> void:
	if _done:
		return
	_done = true
	finished.emit(skipped)
	queue_free()


## Placeholder story art (Flow panels "story_<art>" in assets/zodiac/ui/ replace it).
class _PanelArt extends Control:
	var art: String = ""
	var age: float = 0.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		age += delta
		queue_redraw()

	func _draw() -> void:
		var s: Vector2 = size
		var a: float = clampf(age / 0.8, 0.0, 1.0)
		var c: Vector2 = Vector2(s.x * 0.5, s.y * 0.40)
		var tex: Texture2D = ZodiacArt.tex("story_" + art)
		if tex != null:
			var h: float = s.y * 0.52
			var w: float = h * float(tex.get_width()) / float(tex.get_height())
			draw_texture_rect(tex, Rect2(c - Vector2(w, h) * 0.5, Vector2(w, h)), false, Color(1, 1, 1, a))
			return
		match art:
			"torudo":
				ZodiacArt.draw_mask(self, c, s.y * 0.2 * (0.95 + 0.05 * a), "torudo", Color(0.85, 0.22, 0.08), true, a)
			"masks":
				var cols: Array = []
				for ch in (Zodiac.chapters() if Zodiac != null else []):
					cols.append([str((ch as Dictionary).get("mask", "")), Color.from_string(str((ch as Dictionary).get("color", "#ffffff")), Color.WHITE)])
				for i in range(mini(9, cols.size())):
					var x: float = s.x * (0.5 + (float(i) - 4.0) * 0.095)
					var lift: float = clampf(age * 3.0 - float(i) * 0.25, 0.0, 1.0)
					ZodiacArt.draw_mask(self, Vector2(x, c.y + 30.0 * (1.0 - lift)), 62.0, cols[i][0], cols[i][1], true, lift)
			"talismans":
				var ids: Array = Zodiac.stone_order if Zodiac != null else []
				for i in range(ids.size()):
					var ang: float = TAU * float(i) / float(ids.size()) - PI * 0.5 + age * 0.08
					var lift2: float = clampf(age * 3.0 - float(i) * 0.15, 0.0, 1.0)
					ZodiacArt.draw_stone(self, c + Vector2(cos(ang), sin(ang)) * s.y * 0.22, 34.0, str(ids[i]), true, lift2)
			"static":
				for i in range(40):
					var y: float = fmod(float(i) * 37.0 + age * 300.0, s.y * 0.7) + s.y * 0.1
					draw_rect(Rect2(randf() * 80.0, y, s.x, 2.0), Color(1, 1, 1, 0.05 * a))
				ZodiacArt.center_text(self, c, "NO SIGNAL", Color(0.878, 0, 0, 0.8 * a * (0.6 + 0.4 * sin(age * 20.0))), 72)
			"hero":
				var r: float = fmod(age * 220.0, s.y * 0.5)
				draw_arc(c + Vector2(0, 40), r, 0.0, TAU, 64, Color(1, 1, 1, 0.5 * (1.0 - r / (s.y * 0.5)) * a), 2.0)
				draw_circle(c + Vector2(0, -10), 14.0, Color(1, 1, 1, a))
				draw_line(c + Vector2(0, 4), c + Vector2(0, 70), Color(1, 1, 1, a), 10.0)
				ZodiacArt.draw_stone(self, c + Vector2(70, 20), 22.0, "ox", true, a)
			"title":
				ZodiacArt.center_text(self, c, "SIGNAL LOST", Color(1, 1, 1, a), 110)
				ZodiacArt.center_text(self, c + Vector2(0, 80), "Z O D I A C   S H A D O W S", Color(0.878, 0, 0, a), 34)
