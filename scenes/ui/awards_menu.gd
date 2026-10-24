class_name AwardsMenu
extends Control

## AwardsMenu
## Lists every v3 award (data/awards.json): earned ones in white with a red
## seal and the date, locked ones dimmed with their hint, secret ones hidden.
## Also shows lifetime stats. Built in code; Esc / BACK closes.

signal closed

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const THEME: Theme = preload("res://resources/theme/ui_theme.tres")
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const GREY: Color = Color(0.5, 0.5, 0.5, 1.0)

var _back: Button = null


func _ready() -> void:
	add_to_group(&"modal_overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_back.grab_focus()


func _label(text: String, size: int, color: Color = Color.WHITE) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.95)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 140)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 70)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 16)
	margin.add_child(root)

	var defs: Dictionary = Progression.award_defs if Progression != null else {}
	var earned: int = 0
	for id in defs:
		if Progression.has_award(id):
			earned += 1
	root.add_child(_label("AWARDS", 22, RED))
	root.add_child(_label("%d / %d EARNED" % [earned, defs.size()], 52))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override(&"h_separation", 48)
	grid.add_theme_constant_override(&"v_separation", 14)
	scroll.add_child(grid)

	for id in defs:
		var d: Dictionary = defs[id]
		var has: bool = Progression.has_award(id)
		var secret: bool = bool(d.get("secret", false)) and not has
		var card := HBoxContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_constant_override(&"separation", 14)
		var seal := AwardSeal.new()
		seal.earned = has
		seal.custom_minimum_size = Vector2(40, 40)
		card.add_child(seal)
		var txt := VBoxContainer.new()
		txt.add_theme_constant_override(&"separation", 0)
		txt.add_child(_label("???" if secret else str(d.get("name", id)).to_upper(), 24, Color.WHITE if has else GREY))
		var desc: String = "A secret." if secret else str(d.get("desc", ""))
		if has:
			desc += "   ·   " + Time.get_date_string_from_unix_time(int(Progression.awards[id]))
		var dl := _label(desc, 17, Color(0.75, 0.75, 0.75) if has else Color(0.42, 0.42, 0.42))
		txt.add_child(dl)
		card.add_child(txt)
		grid.add_child(card)

	if Progression != null:
		var s: String = "KILLS %d   ·   PERFECT PARRIES %d   ·   EXECUTIONS %d   ·   ASSASSINATIONS %d   ·   MISLEADS %d   ·   ECHOES EARNED %d" % [
			Progression.get_stat("kills"), Progression.get_stat("perfect_parries"), Progression.get_stat("executions"),
			Progression.get_stat("assassinations"), Progression.get_stat("misleads"), Progression.get_stat("echoes_earned")]
		root.add_child(_label(s, 18, GREY))

	_back = Button.new()
	_back.text = "BACK  [ESC]"
	_back.theme_type_variation = &"MenuButton"
	_back.custom_minimum_size = Vector2(260, 48)
	_back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_back.pressed.connect(close)
	root.add_child(_back)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	closed.emit()
	queue_free()


## Red hexagonal seal (earned) or a dim outline (locked).
class AwardSeal extends Control:
	var earned: bool = false

	func _draw() -> void:
		var c := size * 0.5
		var pts := PackedVector2Array()
		for i in 7:
			var a: float = TAU * float(i) / 6.0 - PI * 0.5
			pts.append(c + Vector2(cos(a), sin(a)) * 17.0)
		if earned:
			draw_colored_polygon(pts.slice(0, 6), Color(0.878, 0, 0))
			draw_polyline(pts, Color.WHITE, 1.5)
			draw_circle(c, 4.0, Color.WHITE)
		else:
			draw_polyline(pts, Color(1, 1, 1, 0.25), 1.0)
