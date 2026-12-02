class_name ZodiacCard
extends Control

## ZodiacCard: the chapter intro card (before a chapter) and outro card (after its
## bearer falls), Zodiac Shadows. Mask art, bearer name, 1-2 lines; the outro adds
## the signal % now restored and the talismans this chapter holds.
## SKIP / CONTINUE button, Enter, Esc, or a 1 s hold all close it. Emits finished.

signal finished

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const THEME: Theme = preload("res://resources/theme/ui_theme.tres")
const HOLD_SKIP: float = 1.0

var mode: String = "intro"          ## "intro" | "outro"
var chapter_id: int = 1
var run_stats: Dictionary = {}
## > 0: closes by itself after this many seconds (the loading card of a chapter
## whose intro was already seen).
var auto_close: float = 0.0

var _t: float = 0.0
var _hold: float = 0.0
var _done: bool = false
var _info: Dictionary = {}
var _btn: Button = null


func _ready() -> void:
	add_to_group(&"modal_overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	_info = Zodiac.chapter_info(chapter_id) if Zodiac != null else {}
	var bd := ZodiacBackdrop.new()
	bd.tint = Color.from_string(str(_info.get("color", "#c4142b")), Color(0.78, 0.08, 0.1))
	bd.moon = false
	bd.show_behind_parent = true  # our own _draw goes on top
	add_child(bd)
	_btn = Button.new()
	_btn.text = ("LOADING" if auto_close > 0.0 else "BEGIN  ▸") if mode == "intro" else "CONTINUE  ▸"
	_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_btn.position = Vector2(-120, -150)
	_btn.size = Vector2(240, 56)
	_btn.pressed.connect(close)
	add_child(_btn)
	var skip := Button.new()
	skip.text = "SKIP  ▸▸"
	skip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	skip.position = Vector2(-220, 40)
	skip.size = Vector2(180, 52)
	skip.focus_mode = Control.FOCUS_NONE
	skip.pressed.connect(close)
	add_child(skip)
	_btn.grab_focus.call_deferred()


func _process(delta: float) -> void:
	_t += delta
	if auto_close > 0.0 and _t >= auto_close:
		close()
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		_hold += delta
		if _hold >= HOLD_SKIP:
			close()
	else:
		_hold = 0.0
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	if _done:
		return
	_done = true
	finished.emit()
	queue_free()


func _draw() -> void:
	var s: Vector2 = size
	var col: Color = Color.from_string(str(_info.get("color", "#c4142b")), Color.RED)
	var a: float = clampf(_t / 0.6, 0.0, 1.0)
	var c := Vector2(s.x * 0.5, s.y * 0.36)
	var roman: Array = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
	var head: String = "CHAPTER %s" % roman[clampi(chapter_id, 0, 10)]
	if mode == "intro":
		ZodiacArt.draw_mask(self, c, s.y * 0.15 * (0.9 + 0.1 * a), str(_info.get("mask", "")), col, true, a)
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.58), head, Color(1, 1, 1, 0.6 * a), 26)
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.64), str(_info.get("name", "")), Color(col, a), 56)
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.69), "BEARER: %s     SHADOWKHAN: %s" % [_info.get("bearer", ""), _info.get("shadowkhan", "")], Color(1, 1, 1, 0.55 * a), 20)
		var y: float = s.y * 0.75
		for line in str(_info.get("intro", "")).split("\n"):
			ZodiacArt.center_text(self, Vector2(s.x * 0.5, y), line, Color(0.92, 0.9, 0.86, a), 26)
			y += 34.0
	else:
		# The mask splits down the middle.
		var gap: float = 30.0 * a
		ZodiacArt.draw_mask(self, c + Vector2(-gap, gap * 0.4), s.y * 0.13, str(_info.get("mask", "")), col.darkened(0.4), true, 1.0 - 0.5 * a)
		draw_line(c + Vector2(0, -s.y * 0.16), c + Vector2(0, s.y * 0.14), Color(1, 1, 1, a), 2.0)
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.56), "%s — %s BROKEN" % [head, str(_info.get("bearer", ""))], Color(col, a), 44)
		var sig: int = Zodiac.signal_percent() if Zodiac != null else 0
		var shown: int = int(float(sig) * clampf((_t - 0.4) / 1.6, 0.0, 1.0))
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.63), "SIGNAL RESTORED  %d%%" % shown, Color(1, 1, 1, a), 30)
		var w: float = 520.0
		draw_rect(Rect2(s.x * 0.5 - w * 0.5, s.y * 0.655, w, 8.0), Color(1, 1, 1, 0.25), false, 1.0)
		draw_rect(Rect2(s.x * 0.5 - w * 0.5 + 1.0, s.y * 0.655 + 1.0, (w - 2.0) * float(shown) / 100.0, 6.0), Color(col, 0.9))
		var stones: Array = _info.get("stones", [])
		var x0: float = s.x * 0.5 - float(stones.size() - 1) * 40.0
		for i in range(stones.size()):
			var id: String = str(stones[i])
			var owned: bool = Zodiac != null and Zodiac.has_stone(id)
			ZodiacArt.draw_stone(self, Vector2(x0 + 80.0 * float(i), s.y * 0.72), 26.0, id, owned, a)
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.78), str(_info.get("outro", "")), Color(0.92, 0.9, 0.86, a), 24)
		if not run_stats.is_empty():
			var t: float = float(run_stats.get("time", 0.0))
			ZodiacArt.center_text(self, Vector2(s.x * 0.5, s.y * 0.82), "%02d:%02d   ·   %d deaths   ·   %d full flashes" % [int(t) / 60, int(t) % 60, int(run_stats.get("deaths", 0)), int(run_stats.get("flashes", 0))], Color(1, 1, 1, 0.45 * a), 18)
	if _hold > 0.05:
		draw_arc(get_local_mouse_position(), 22.0, -PI * 0.5, -PI * 0.5 + TAU * _hold / HOLD_SKIP, 24, Color(1, 1, 1, 0.8), 3.0)
