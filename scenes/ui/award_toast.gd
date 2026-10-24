class_name AwardToast
extends CanvasLayer

## AwardToast
## Always-on overlay (added by the HUD) that slides in a red-ruled banner for
## every Progression.award_unlocked, weapon_unlocked and big echo gain. Queues
## banners so several unlocks in one frame show one after another.

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)

var _queue: Array[Array] = []   ## [kicker, title]
var _showing: bool = false
var _panel: Control = null
var _kicker: Label = null
var _title: Label = null


func _ready() -> void:
	layer = 60
	process_mode = Node.PROCESS_MODE_ALWAYS
	_panel = Control.new()
	_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_panel.position = Vector2(-460, 90)
	_panel.size = Vector2(420, 78)
	_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_panel.modulate.a = 0.0
	_panel.draw.connect(_draw_panel)
	add_child(_panel)
	_kicker = _make_label(16, RED, Vector2(20, 8))
	_title = _make_label(28, Color.WHITE, Vector2(20, 28))
	if Progression != null:
		Progression.award_unlocked.connect(func(_id: String, def: Dictionary) -> void:
			push("AWARD UNLOCKED", str(def.get("name", _id)).to_upper())
		)
		Progression.weapon_unlocked.connect(func(id: String) -> void:
			push("WEAPON FOUND", WeaponData.display_name(id).to_upper() + "  ·  [Q] TO SWAP")
		)
		Progression.upgrade_bought.connect(func(id: String) -> void:
			push("RESONANCE", str((Progression.upgrade_defs.get(id, {}) as Dictionary).get("name", id)).to_upper())
		)


func _make_label(size: int, color: Color, pos: Vector2) -> Label:
	var l := Label.new()
	l.position = pos
	l.add_theme_font_override(&"font", FONT)
	l.add_theme_font_size_override(&"font_size", size)
	l.add_theme_color_override(&"font_color", color)
	_panel.add_child(l)
	return l


func _draw_panel() -> void:
	_panel.draw_rect(Rect2(Vector2.ZERO, _panel.size), Color(0, 0, 0, 0.88))
	_panel.draw_rect(Rect2(Vector2.ZERO, Vector2(4, _panel.size.y)), RED)
	_panel.draw_line(Vector2(0, _panel.size.y), Vector2(_panel.size.x, _panel.size.y), Color(1, 1, 1, 0.3), 1.0)


func push(kicker: String, title: String) -> void:
	_queue.append([kicker, title])
	if not _showing:
		_next()


func _next() -> void:
	if _queue.is_empty():
		_showing = false
		return
	_showing = true
	var item: Array = _queue.pop_front()
	_kicker.text = item[0]
	_title.text = item[1]
	if AudioManager != null:
		AudioManager.play_sfx(&"terminal_restore")
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_panel.position.x = -400
	t.tween_property(_panel, "modulate:a", 1.0, 0.2)
	t.parallel().tween_property(_panel, "position:x", -460.0, 0.25).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	t.tween_interval(2.6)
	t.tween_property(_panel, "modulate:a", 0.0, 0.4)
	t.tween_callback(_next)
