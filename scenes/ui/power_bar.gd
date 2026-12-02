class_name PowerBar
extends Control

## PowerBar (v4): top-left HUD strip (under the echo counter) for the hidden powers. A thin
## RESONANCE meter over four key slots [1]-[4]. Unfound powers show "?",
## recharging ones fill back up in red, an active one is outlined white.
## Added by PowerController onto the HUD layer once any power is found.
## Tri-color only: white line-work, red fills, black ground.

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")
const SLOT: Vector2 = Vector2(58.0, 30.0)
const GAP: float = 6.0
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const SHORT: Dictionary = {"shield": "SHIELD", "armour": "ARMOUR", "colossus": "GIANT", "blaster": "BLAST"}

var powers: PowerController = null
var _denied_id: String = ""
var _denied_text: String = ""
var _denied_left: float = 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_TOP_LEFT)
	position = Vector2(24.0, 84.0)
	size = Vector2(4.0 * (SLOT.x + GAP), 70.0)
	if powers != null:
		powers.power_denied.connect(func(id: String, reason: String) -> void:
			_denied_id = id
			_denied_text = reason
			_denied_left = 1.2)


func _process(delta: float) -> void:
	if _denied_left > 0.0:
		_denied_left -= delta
	queue_redraw()


func _draw() -> void:
	if powers == null or not is_instance_valid(powers):
		return
	var w: float = 4.0 * SLOT.x + 3.0 * GAP
	var k: float = clampf(powers.resonance / PowerController.MAX_RESONANCE, 0.0, 1.0)
	draw_string(FONT, Vector2(0.0, 10.0), "RESONANCE", HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Color(1, 1, 1, 0.7))
	draw_rect(Rect2(0.0, 16.0, w, 5.0), Color(1, 1, 1, 0.25), false, 1.0)
	draw_rect(Rect2(1.0, 17.0, (w - 2.0) * k, 3.0), RED)
	var x: float = 0.0
	for id in PowerController.SPECS:
		var spec: Dictionary = PowerController.SPECS[id]
		var r := Rect2(x, 28.0, SLOT.x, SLOT.y)
		var found: bool = powers.has_power(id)
		var cd: float = powers.cooldown_left(id)
		var total: float = float(spec["cooldown"]) + float(spec["time"])
		if found and cd > 0.0 and not powers.is_active(id):
			var frac: float = 1.0 - clampf(cd / total, 0.0, 1.0)
			draw_rect(Rect2(r.position.x, r.end.y - r.size.y * frac, r.size.x, r.size.y * frac), Color(RED, 0.35))
		var affordable: bool = powers.resonance >= float(spec["cost"])
		var edge: Color = Color.WHITE if powers.is_active(id) else Color(1, 1, 1, 0.75 if found and affordable else 0.3)
		draw_rect(r, edge, false, 2.0 if powers.is_active(id) else 1.0)
		draw_string(FONT, r.position + Vector2(4.0, 12.0), str(spec["key"]), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, RED)
		var label: String = str(SHORT[id]) if found else "?"
		draw_string(FONT, r.position + Vector2(0.0, 25.0), label, HORIZONTAL_ALIGNMENT_CENTER, SLOT.x, 12, edge)
		if _denied_left > 0.0 and _denied_id == id:
			draw_string(FONT, Vector2(0.0, r.end.y + 16.0), _denied_text, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, RED)
		x += SLOT.x + GAP
