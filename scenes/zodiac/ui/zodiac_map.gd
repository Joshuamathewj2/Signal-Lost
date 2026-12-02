class_name ZodiacMap
extends Control

## ZodiacMap: the Zodiac Shadows campaign map (main menu → ZODIAC SHADOWS).
## Ten mask nodes along a winding road (locked / open / cleared / sealed = not built
## yet), the SIGNAL meter, the 12-slot talisman panel (silhouettes until found) and
## the selected chapter's card. The opening story plays the first time the map opens
## (Zodiac.story_seen); REPLAY STORY plays it again. Arrows / mouse pick a chapter,
## Enter starts it (its intro card shows once), Esc / BACK returns to the menu.

signal closed

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const THEME: Theme = preload("res://resources/theme/ui_theme.tres")
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
## Node positions as fractions of the screen (a road from bottom-left up to Torudo).
const ROAD: Array = [
	Vector2(0.09, 0.62), Vector2(0.19, 0.48), Vector2(0.29, 0.60), Vector2(0.39, 0.46), Vector2(0.49, 0.58),
	Vector2(0.59, 0.44), Vector2(0.69, 0.56), Vector2(0.78, 0.42), Vector2(0.86, 0.55), Vector2(0.93, 0.33),
]

var selected: int = 1
var _nodes: Array[Button] = []
var _back: Button = null
var _story: Button = null
var _t: float = 0.0
var _busy: bool = false


func _ready() -> void:
	add_to_group(&"modal_overlay")
	add_to_group(&"zodiac_map")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	var bd := ZodiacBackdrop.new()
	bd.moon = false  # the road of masks crosses the sky; the moon would hide it
	bd.show_behind_parent = true  # our own _draw goes on top
	add_child(bd)
	var chapters: Array = Zodiac.chapters() if Zodiac != null else []
	for i in range(chapters.size()):
		var id: int = int((chapters[i] as Dictionary).get("id", i + 1))
		var b := _MaskNode.new()
		b.chapter_id = id
		b.map = self
		b.pressed.connect(func() -> void: start_chapter(id))
		b.focus_entered.connect(func() -> void: selected = id)
		b.mouse_entered.connect(func() -> void: selected = id)
		add_child(b)
		_nodes.append(b)
	_back = _button("BACK", Vector2(40, 40), func() -> void: close())
	_story = _button("REPLAY STORY", Vector2(220, 40), func() -> void: play_story())
	for i in range(_nodes.size()):
		_nodes[i].focus_neighbor_left = _nodes[i].get_path_to(_nodes[(i - 1 + _nodes.size()) % _nodes.size()])
		_nodes[i].focus_neighbor_right = _nodes[i].get_path_to(_nodes[(i + 1) % _nodes.size()])
	resized.connect(_layout)
	_layout()
	# Focus the furthest open chapter.
	for b in _nodes:
		if Zodiac != null and Zodiac.is_chapter_unlocked(b.chapter_id) and not Zodiac.is_chapter_cleared(b.chapter_id):
			selected = b.chapter_id
			break
	_focus_selected.call_deferred()
	if Zodiac != null and not Zodiac.story_seen:
		play_story.call_deferred()
	elif Zodiac != null and Zodiac.ending_due():
		play_ending.call_deferred()


func _button(text: String, pos: Vector2, cb: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = Vector2(160 if text == "BACK" else 220, 48)
	b.pressed.connect(cb)
	add_child(b)
	return b


func _layout() -> void:
	for i in range(_nodes.size()):
		var f: Vector2 = ROAD[mini(i, ROAD.size() - 1)]
		var r: float = 58.0 if i < 9 else 80.0
		_nodes[i].size = Vector2(r, r) * 2.0
		_nodes[i].position = Vector2(size.x * f.x, size.y * f.y) - Vector2(r, r)


func _focus_selected() -> void:
	for b in _nodes:
		if b.chapter_id == selected:
			b.grab_focus()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _unhandled_input(event: InputEvent) -> void:
	if _busy:
		return
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		close()
		get_viewport().set_input_as_handled()


func close() -> void:
	closed.emit()
	queue_free()


func play_story() -> void:
	if _busy:
		return
	_busy = true
	var sp := StoryPlayer.new()
	add_child(sp)
	sp.finished.connect(func(_skipped: bool) -> void:
		_busy = false
		if Zodiac != null:
			Zodiac.mark_story_seen()
		_focus_selected.call_deferred())


## The ending story (campaign.json "ending"), once, after Torudo falls.
func play_ending() -> void:
	if _busy:
		return
	_busy = true
	var sp := StoryPlayer.new()
	sp.panels = Zodiac.campaign.get("ending", [])
	add_child(sp)
	sp.finished.connect(func(_skipped: bool) -> void:
		_busy = false
		Zodiac.mark_ending_seen()
		_focus_selected.call_deferred())


## Chapter status: "cleared", "open", "locked", "sealed" (not built yet).
func status(id: int) -> String:
	if Zodiac == null:
		return "locked"
	if Zodiac.is_chapter_cleared(id):
		return "cleared"
	if not Zodiac.is_chapter_unlocked(id):
		return "locked"
	if not Zodiac.is_chapter_built(id):
		return "sealed"
	return "open"


func start_chapter(id: int) -> void:
	if _busy:
		return
	var st: String = status(id)
	if st == "locked" or st == "sealed" or (Zodiac != null and not Zodiac.is_chapter_built(id)):
		if AudioManager != null:
			AudioManager.play_sfx(&"pulse_fail")
		return
	_busy = true
	var go: Callable = func() -> void:
		var started: bool = SceneRouter != null and SceneRouter.has_method("load_zodiac") and bool(SceneRouter.call("load_zodiac", id))
		if not started:
			_busy = false
			_focus_selected.call_deferred()
	# The chapter card is also the loading screen: full intro the first time,
	# a short mask card (auto-closing, skippable) after that.
	var card := ZodiacCard.new()
	card.mode = "intro"
	card.chapter_id = id
	if Zodiac != null and Zodiac.intros_seen.has(id):
		card.auto_close = 1.5
	add_child(card)
	card.finished.connect(func() -> void:
		if Zodiac != null:
			Zodiac.mark_intro_seen(id)
		go.call())


func _draw() -> void:
	var s: Vector2 = size
	# Road
	var pts := PackedVector2Array()
	for f in ROAD:
		pts.append(Vector2(s.x * f.x, s.y * f.y))
	for i in range(pts.size() - 1):
		var open: bool = Zodiac != null and Zodiac.is_chapter_cleared(i + 1)
		var col: Color = Color(1, 1, 1, 0.55) if open else Color(1, 1, 1, 0.14)
		_dashed(pts[i], pts[i + 1], col)
	# Title + signal meter
	ZodiacArt.center_text(self, Vector2(s.x * 0.5, 70.0), "Z O D I A C   S H A D O W S", Color(1, 1, 1, 0.9), 40)
	var sig: int = Zodiac.signal_percent() if Zodiac != null else 0
	var w: float = 460.0
	var y: float = 108.0
	draw_string(FONT, Vector2(s.x * 0.5 - w * 0.5, y - 6.0), "SIGNAL", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))
	draw_string(FONT, Vector2(s.x * 0.5 - w * 0.5, y - 6.0), "%d%%" % sig, HORIZONTAL_ALIGNMENT_RIGHT, w, 16, Color(1, 1, 1, 0.8))
	draw_rect(Rect2(s.x * 0.5 - w * 0.5, y, w, 10.0), Color(1, 1, 1, 0.25), false, 1.0)
	var flick: float = 0.85 + 0.15 * sin(_t * 23.0) if sig < 100 else 1.0
	draw_rect(Rect2(s.x * 0.5 - w * 0.5 + 1.0, y + 1.0, (w - 2.0) * float(sig) / 100.0, 8.0), Color(RED, flick))
	for k in range(1, 10):
		draw_line(Vector2(s.x * 0.5 - w * 0.5 + w * 0.1 * k, y), Vector2(s.x * 0.5 - w * 0.5 + w * 0.1 * k, y + 10.0), Color(0, 0, 0, 0.6), 1.0)
	# Selected chapter card
	var info: Dictionary = Zodiac.chapter_info(selected) if Zodiac != null else {}
	var st: String = status(selected)
	var cy: float = s.y * 0.73
	var roman: Array = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
	ZodiacArt.center_text(self, Vector2(s.x * 0.5, cy), "CHAPTER %s · %s" % [roman[clampi(selected, 0, 10)], str(info.get("name", ""))], Color.from_string(str(info.get("color", "#ffffff")), Color.WHITE), 30)
	var sub: String = {"open": "ENTER - begin", "cleared": "CLEARED - ENTER to replay", "locked": "LOCKED - break the mask before it", "sealed": "SEALED - this chapter is still being forged"}.get(st, "")
	if st != "locked":
		ZodiacArt.center_text(self, Vector2(s.x * 0.5, cy + 30.0), "%s  ·  %s" % [str(info.get("bearer", "")), str(info.get("shadowkhan", ""))], Color(1, 1, 1, 0.6), 20)
	ZodiacArt.center_text(self, Vector2(s.x * 0.5, cy + 58.0), sub, Color(1, 1, 1, 0.45), 18)
	# Talisman panel
	var ids: Array = Zodiac.stone_order if Zodiac != null else []
	var r: float = 24.0
	var gap: float = 66.0
	var x0: float = s.x * 0.5 - gap * float(ids.size() - 1) * 0.5
	var ty: float = s.y - 96.0
	var owned_n: int = 0
	for i in range(ids.size()):
		var id: String = str(ids[i])
		var owned: bool = Zodiac != null and Zodiac.has_stone(id)
		if owned:
			owned_n += 1
		var c := Vector2(x0 + gap * float(i), ty)
		ZodiacArt.draw_stone(self, c, r, id, owned)
		var label: String = str(Zodiac.stone(id).get("name", "")) if owned else "???"
		ZodiacArt.center_text(self, c + Vector2(0, r + 16.0), label, Color(1, 1, 1, 0.55 if owned else 0.2), 13)
	draw_string(FONT, Vector2(x0 - r, ty - r - 14.0), "TALISMANS  %d / %d" % [owned_n, ids.size()], HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(1, 1, 1, 0.6))


func _dashed(a: Vector2, b: Vector2, col: Color) -> void:
	var d: float = a.distance_to(b)
	var n: int = int(d / 14.0)
	for i in range(0, n, 2):
		draw_line(a.lerp(b, float(i) / float(n)), a.lerp(b, float(i + 1) / float(n)), col, 2.0)


## One mask on the road.
class _MaskNode extends Button:
	var chapter_id: int = 1
	var map: ZodiacMap = null
	var _t: float = 0.0

	func _ready() -> void:
		flat = true
		focus_mode = Control.FOCUS_ALL
		add_theme_stylebox_override(&"focus", StyleBoxEmpty.new())
		add_theme_stylebox_override(&"normal", StyleBoxEmpty.new())
		add_theme_stylebox_override(&"hover", StyleBoxEmpty.new())
		add_theme_stylebox_override(&"pressed", StyleBoxEmpty.new())

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var info: Dictionary = Zodiac.chapter_info(chapter_id) if Zodiac != null else {}
		var st: String = map.status(chapter_id) if map != null else "locked"
		var c: Vector2 = size * 0.5
		var r: float = size.x * 0.5
		var col: Color = Color.from_string(str(info.get("color", "#ffffff")), Color.WHITE)
		var sel: bool = map != null and map.selected == chapter_id
		if sel:
			draw_circle(c, r, Color(col, 0.10 + 0.05 * sin(_t * 4.0)))
			draw_arc(c, r - 2.0, 0.0, TAU, 40, Color(1, 1, 1, 0.8), 1.5)
		var lit: bool = st == "open" or st == "cleared"
		ZodiacArt.draw_mask(self, c, r * 0.82, str(info.get("mask", "")), col if st != "cleared" else col.darkened(0.45), lit)
		match st:
			"cleared":
				draw_line(c + Vector2(-2, -r * 0.6), c + Vector2(4, r * 0.55), Color(1, 1, 1, 0.9), 2.5)
				ZodiacArt.center_text(self, c + Vector2(0, r * 0.9), "BROKEN", Color(1, 1, 1, 0.6), 13)
			"locked":
				draw_rect(Rect2(c + Vector2(-9, -2), Vector2(18, 14)), Color(0.6, 0.6, 0.65, 0.8))
				draw_arc(c + Vector2(0, -3), 7.0, PI, TAU, 12, Color(0.6, 0.6, 0.65, 0.8), 2.5)
			"sealed":
				ZodiacArt.center_text(self, c + Vector2(0, r * 0.9), "SEALED", Color(1, 1, 1, 0.35), 13)
			_:
				ZodiacArt.center_text(self, c + Vector2(0, r * 0.9), str(info.get("bearer", "")), Color(col, 0.9), 14)
