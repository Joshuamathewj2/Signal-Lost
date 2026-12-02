class_name TalismanSeal
extends Area2D

## TalismanSeal: a talisman sealed in the dark (Zodiac Shadows, docs/zodiac/ZODIAC_DESIGN.md §5).
## SEALED    invisible and untouchable; only a faint shimmer every few seconds hints at
##           it (much brighter through the Pig talisman's thermal vision).
## UNSEALED  a Full Flash anywhere in the room (ZodiacHost calls unseal() on group
##           `talisman_seals`) breaks the seal: the stone rises and glows.
## TAKEN     touching it adds the stone for good (Zodiac.add_stone) with a one-line
##           banner. A stone already owned leaves an empty plinth.
## Data: room JSON prop {"type": "talisman_seal", "pos": [x, y], "stone": "rooster"}.

signal unsealed(stone_id: String)
signal collected(stone_id: String)

enum SealState { SEALED, UNSEALED, TAKEN }

@export var room_id: String = ""
@export var stone_id: String = "rooster"

var state: SealState = SealState.SEALED
var _t: float = 0.0
var _rise: float = 0.0
var _was_shimmering: bool = false


func _ready() -> void:
	add_to_group(&"talisman_seals")
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 4
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(34, 56)
	cs.shape = shape
	cs.position = Vector2(0, -28)
	add_child(cs)
	monitoring = false
	if Zodiac != null and Zodiac.has_stone(stone_id):
		state = SealState.TAKEN
	body_entered.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group(&"player"):
			collect()
	)


## Full Flash reached the room. True if this seal opened now.
func unseal() -> bool:
	if state != SealState.SEALED:
		return false
	state = SealState.UNSEALED
	set_deferred(&"monitoring", true)
	unsealed.emit(stone_id)
	var spec: Dictionary = Zodiac.stone(stone_id) if Zodiac != null else {}
	Ch3Style.banner(self, "A TALISMAN STIRS IN THE LIGHT - THE %s STONE" % str(spec.get("name", stone_id)).to_upper())
	if AudioManager != null:
		AudioManager.play_sfx(&"terminal_restore", global_position)
	return true


func collect() -> void:
	if state != SealState.UNSEALED:
		return
	state = SealState.TAKEN
	queue_redraw()
	set_deferred(&"monitoring", false)
	var spec: Dictionary = Zodiac.stone(stone_id) if Zodiac != null else {}
	if Zodiac != null:
		Zodiac.add_stone(stone_id)
	var key: String = str(spec.get("key", ""))
	var how: String = "[%s]" % key if not key.is_empty() else "[Z / C then X]"
	Ch3Style.banner(self, "%s TALISMAN - %s  %s" % [str(spec.get("name", stone_id)), str(spec.get("power", "")), how])
	if AudioManager != null:
		AudioManager.play_sfx(&"key_pickup", global_position)
	if is_inside_tree():
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.35)
		_burst()
	collected.emit(stone_id)


func _burst() -> void:
	var ring := _PickupRing.new()
	ring.color = Zodiac.stone_color(Zodiac.stone(stone_id)) if Zodiac != null else Color.WHITE
	ring.position = position + Vector2(0, -40)
	get_parent().add_child(ring)


func _process(delta: float) -> void:
	_t += delta
	if state == SealState.UNSEALED:
		_rise = move_toward(_rise, 1.0, delta * 1.5)
	# Redraw only while something moves: the shimmer window, thermal sight, a rising stone.
	var shimmering: bool = fmod(_t, 4.0) < 0.9 or _thermal()
	if state == SealState.UNSEALED or (state == SealState.SEALED and (shimmering or _was_shimmering)):
		queue_redraw()
	_was_shimmering = state == SealState.SEALED and shimmering


func _thermal() -> bool:
	return Zodiac != null and Zodiac.effect("pig")


func _draw() -> void:
	match state:
		SealState.SEALED:
			# A shimmer once every ~4 s: a hint that something waits for the light.
			var cyc: float = fmod(_t, 4.0)
			var a: float = maxf(0.0, 1.0 - absf(cyc - 0.4) / 0.4) * 0.35
			if _thermal():
				a = 0.45 + 0.25 * sin(_t * 3.0)
			if a > 0.01:
				var col: Color = Zodiac.stone_color(Zodiac.stone(stone_id)) if Zodiac != null else Color.WHITE
				draw_arc(Vector2(0, -26), 10.0 + 6.0 * cyc, 0.0, TAU, 20, Color(col, a), 1.0)
				draw_circle(Vector2(0, -26), 2.0, Color(1, 1, 1, a))
		SealState.UNSEALED:
			var y: float = -30.0 - 14.0 * _rise
			var glow: float = 0.5 + 0.5 * sin(_t * 3.2)
			var col2: Color = Zodiac.stone_color(Zodiac.stone(stone_id)) if Zodiac != null else Color.WHITE
			draw_circle(Vector2(0, y), 24.0 + glow * 4.0, Color(col2, 0.18))
			draw_line(Vector2(0, 0), Vector2(0, y + 14.0), Color(col2, 0.35), 2.0)
			ZodiacArt.draw_stone(self, Vector2(0, y), 13.0, stone_id, true)
		SealState.TAKEN:
			draw_line(Vector2(-12, 0), Vector2(12, 0), Color(1, 1, 1, 0.12), 2.0)


## Expanding ring when a stone is taken.
class _PickupRing extends Node2D:
	var color: Color = Color.WHITE
	var _t: float = 0.0

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
		z_index = 6

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.8:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = _t / 0.8
		draw_arc(Vector2.ZERO, 10.0 + 90.0 * k, 0.0, TAU, 40, Color(color, 1.0 - k), 3.0)
		draw_arc(Vector2.ZERO, 6.0 + 50.0 * k, 0.0, TAU, 32, Color(1, 1, 1, 0.8 * (1.0 - k)), 1.5)
