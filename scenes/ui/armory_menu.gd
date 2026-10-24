class_name ArmoryMenu
extends Control

## ArmoryMenu
## The v3 Resonance shop: equip / buy weapons and buy behaviour upgrades with
## Echo Fragments. Opened from the main menu, or in-world by an Echo Shrine
## (Progression.armory_requested -> HUD). Built in code; pauses the tree while
## open in-game. Esc / CLOSE leaves.

signal closed

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const THEME: Theme = preload("res://resources/theme/ui_theme.tres")
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const GREY: Color = Color(0.62, 0.62, 0.62, 1.0)

var from_shrine: bool = false
var pause_tree: bool = false

var _balance: Label = null
var _weapons_col: VBoxContainer = null
var _upgrades_col: VBoxContainer = null
var _close_btn: Button = null
var _detail: Label = null
var _was_paused: bool = false


func _ready() -> void:
	add_to_group(&"modal_overlay")
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	theme = THEME
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build()
	_refresh()
	if pause_tree and is_inside_tree():
		_was_paused = get_tree().paused
		get_tree().paused = true


func _label(text: String, size: int, color: Color = Color.WHITE, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.color = Color(0, 0, 0, 0.94)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(bg)
	var frame := RedFrame.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(frame)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 120)
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 70)
	add_child(margin)
	var root := VBoxContainer.new()
	root.add_theme_constant_override(&"separation", 18)
	margin.add_child(root)

	var head := HBoxContainer.new()
	root.add_child(head)
	var titles := VBoxContainer.new()
	titles.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(titles)
	titles.add_child(_label("ECHO SHRINE" if from_shrine else "ARMORY", 22, RED))
	titles.add_child(_label("RESONANCE", 56))
	var bal_box := HBoxContainer.new()
	bal_box.alignment = BoxContainer.ALIGNMENT_END
	head.add_child(bal_box)
	var icon := EchoIcon.new()
	icon.custom_minimum_size = Vector2(28, 56)
	bal_box.add_child(icon)
	_balance = _label("0", 44)
	bal_box.add_child(_balance)
	bal_box.add_child(_label("  ECHOES", 22, GREY))

	var cols := HBoxContainer.new()
	cols.add_theme_constant_override(&"separation", 60)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(cols)

	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override(&"separation", 8)
	cols.add_child(left)
	left.add_child(_label("ARSENAL", 26, RED))
	_weapons_col = VBoxContainer.new()
	_weapons_col.add_theme_constant_override(&"separation", 6)
	left.add_child(_weapons_col)

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override(&"separation", 8)
	cols.add_child(right)
	right.add_child(_label("UPGRADES  ·  behaviour, never numbers", 26, RED))
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	_upgrades_col = VBoxContainer.new()
	_upgrades_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_upgrades_col.add_theme_constant_override(&"separation", 6)
	scroll.add_child(_upgrades_col)

	_detail = _label("", 22, GREY)
	_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail.custom_minimum_size = Vector2(0, 60)
	root.add_child(_detail)

	_close_btn = Button.new()
	_close_btn.text = "CLOSE  [ESC]"
	_close_btn.theme_type_variation = &"MenuButton"
	_close_btn.custom_minimum_size = Vector2(260, 48)
	_close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_close_btn.process_mode = Node.PROCESS_MODE_ALWAYS
	_close_btn.pressed.connect(close)
	root.add_child(_close_btn)


func _row_button(text: String, enabled: bool, detail: String) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.theme_type_variation = &"MenuButton"
	b.custom_minimum_size = Vector2(0, 44)
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_ALL
	b.process_mode = Node.PROCESS_MODE_ALWAYS
	b.focus_entered.connect(func() -> void: _detail.text = detail)
	b.mouse_entered.connect(func() -> void: _detail.text = detail)
	return b


func _refresh() -> void:
	if Progression == null:
		return
	_balance.text = str(Progression.echoes)
	var focus_owner: String = ""
	var fo: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null
	if fo != null:
		focus_owner = fo.name
	for c in _weapons_col.get_children():
		c.queue_free()
	for c in _upgrades_col.get_children():
		c.queue_free()

	for id in Progression.WEAPON_IDS:
		var info: Dictionary = WeaponData.info(id)
		var wname: String = str(info.get("name", id)).to_upper()
		var detail: String = str(info.get("role", ""))
		var b: Button
		if Progression.has_weapon(id):
			var is_eq: bool = Progression.equipped == id
			b = _row_button(("■  " if is_eq else "□  ") + wname + ("   EQUIPPED" if is_eq else "   EQUIP"), not is_eq, detail)
			b.pressed.connect(func() -> void:
				Progression.equip(id)
				_refresh()
			)
		else:
			var cost: int = Progression.WEAPON_UNLOCK_COST
			b = _row_button("×  " + wname + "   UNLOCK  %d" % cost, Progression.echoes >= cost, detail + "  ·  Found in the Cathedral of Silence, or forged here.")
			b.pressed.connect(func() -> void:
				if Progression.buy_weapon(id):
					AudioManager.play_sfx(&"terminal_restore")
				_refresh()
			)
		b.name = "W_" + id
		_weapons_col.add_child(b)

	for uid in Progression.upgrade_defs:
		var d: Dictionary = Progression.upgrade_defs[uid]
		var reason: String = Progression.upgrade_block_reason(uid)
		var label: String = str(d.get("name", uid)).to_upper()
		var tail: String
		match reason:
			"owned":
				tail = "OWNED"
			"":
				tail = "%d" % int(d.get("cost", 0))
			"not enough":
				tail = "%d" % int(d.get("cost", 0))
			_:
				tail = reason.to_upper()
		var b2: Button = _row_button(("■  " if reason == "owned" else "◇  ") + label + "   " + tail, reason == "", str(d.get("desc", "")))
		b2.name = "U_" + uid
		b2.pressed.connect(func() -> void:
			if Progression.buy_upgrade(uid):
				AudioManager.play_sfx(&"terminal_restore")
			_refresh()
		)
		_upgrades_col.add_child(b2)

	await get_tree().process_frame
	var target: Node = find_child(focus_owner, true, false) if not focus_owner.is_empty() else null
	if target is Control and not (target as Control).is_queued_for_deletion() and (target as Control).focus_mode != Control.FOCUS_NONE and not (target is Button and (target as Button).disabled):
		(target as Control).grab_focus()
	else:
		_focus_first()


func _focus_first() -> void:
	for col in [_weapons_col, _upgrades_col]:
		for c in col.get_children():
			if c is Button and not (c as Button).disabled and not c.is_queued_for_deletion():
				(c as Button).grab_focus()
				return
	_close_btn.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"pause"):
		get_viewport().set_input_as_handled()
		close()


func close() -> void:
	if pause_tree and is_inside_tree():
		get_tree().paused = _was_paused
	closed.emit()
	queue_free()


## Thin red inner border: the shrine's frame.
class RedFrame extends Control:
	func _draw() -> void:
		var r := Rect2(Vector2(60, 40), size - Vector2(120, 80))
		draw_rect(r, Color(0.878, 0, 0, 0.6), false, 1.5)
		draw_line(r.position + Vector2(0, 90), r.position + Vector2(r.size.x, 90), Color(1, 1, 1, 0.12), 1.0)


## The Echo Fragment glyph: a red diamond with a white core.
class EchoIcon extends Control:
	func _draw() -> void:
		var c := size * 0.5
		var s: float = minf(size.x, size.y) * 0.42
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s), c + Vector2(s * 0.7, 0), c + Vector2(0, s), c + Vector2(-s * 0.7, 0)]), Color(0.878, 0, 0))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -s * 0.4), c + Vector2(s * 0.28, 0), c + Vector2(0, s * 0.4), c + Vector2(-s * 0.28, 0)]), Color.WHITE)
