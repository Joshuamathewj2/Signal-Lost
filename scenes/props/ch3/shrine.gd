class_name Ch3Shrine
extends Area2D

## Ch3Shrine
## A torii outline with a red rope. Standing in it shows "[E] ARMORY"; E (the
## `interact` action, or the E key if that action is missing) opens the Armory
## through Progression.open_armory(true) and heals the hero to full, once per
## visit (a new room instance is a new visit).

signal used

const W: float = 72.0
const H: float = 84.0

var hero_inside: bool = false
var healed_this_visit: bool = false
var _glow: float = 0.0
var _e_was_down: bool = false


func _ready() -> void:
	add_to_group(&"ch3_shrines")
	add_to_group(&"interactable")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(5, true)
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(W + 16.0, H)
	cs.shape = shape
	cs.position = Vector2(0, -H * 0.5)
	add_child(cs)
	body_entered.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group(&"player"):
			hero_inside = true
	)
	body_exited.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group(&"player"):
			hero_inside = false
	)


func _interact_pressed() -> bool:
	if InputMap.has_action(&"interact"):
		return Input.is_action_just_pressed(&"interact")
	var down: bool = Input.is_physical_key_pressed(KEY_E)
	var pressed: bool = down and not _e_was_down
	_e_was_down = down
	return pressed


func _process(delta: float) -> void:
	_glow = move_toward(_glow, 1.0 if hero_inside else 0.0, delta * 3.0)
	var pressed: bool = _interact_pressed()
	if hero_inside and pressed and not get_tree().paused:
		use()
	queue_redraw()


## Heals (once per visit) and asks lane A's Armory UI to open.
func use() -> void:
	var hero: Node2D = Ch3Style.hero(self)
	if not healed_this_visit and hero != null:
		var hc: HealthComponent = hero.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null and hc.is_alive():
			healed_this_visit = true
			hc.heal(hc.max_health)
			Ch3Style.banner(self, "THE SHRINE RESTORES YOU")
	if AudioManager != null:
		AudioManager.play_sfx(&"terminal_restore", global_position)
	if Progression != null:
		Progression.open_armory(true)
	used.emit()


func _draw() -> void:
	var white: Color = Ch3Style.white(0.75 + _glow * 0.2)
	var hw: float = W * 0.5
	# Pillars.
	draw_line(Vector2(-hw + 10, 0), Vector2(-hw + 13, -H + 14), white, 2.0)
	draw_line(Vector2(hw - 10, 0), Vector2(hw - 13, -H + 14), white, 2.0)
	# Kasagi (curved top beam) and nuki (tie beam).
	var top := PackedVector2Array()
	for i in range(13):
		var t: float = float(i) / 12.0
		var x: float = lerpf(-hw - 6.0, hw + 6.0, t)
		top.append(Vector2(x, -H + 4.0 - 6.0 * pow(absf(t - 0.5) * 2.0, 2.0)))
	draw_polyline(top, white, 2.5)
	draw_line(Vector2(-hw + 2, -H + 12), Vector2(hw - 2, -H + 12), white, 1.5)
	draw_line(Vector2(-hw + 6, -H + 26), Vector2(hw - 6, -H + 26), white, 1.5)
	draw_line(Vector2(0, -H + 12), Vector2(0, -H + 26), white, 1.0)
	# Red rope (shimenawa) with hanging shide.
	var rope := PackedVector2Array()
	for i in range(11):
		var t2: float = float(i) / 10.0
		rope.append(Vector2(lerpf(-hw + 12.0, hw - 12.0, t2), -H + 34.0 + sin(t2 * PI) * 6.0))
	draw_polyline(rope, Ch3Style.red(0.9), 2.0)
	for k in [0.25, 0.5, 0.75]:
		var p := Vector2(lerpf(-hw + 12.0, hw - 12.0, k), -H + 34.0 + sin(k * PI) * 6.0)
		draw_polyline(PackedVector2Array([p, p + Vector2(3, 5), p + Vector2(-2, 9), p + Vector2(2, 13)]), Ch3Style.white(0.55), 1.0)
	# Base stones.
	draw_line(Vector2(-hw + 4, 0), Vector2(-hw + 18, 0), white, 3.0)
	draw_line(Vector2(hw - 18, 0), Vector2(hw - 4, 0), white, 3.0)
	if _glow > 0.01:
		Ch3Style.label(self, Vector2(0, -H - 12.0), "[E] ARMORY" + ("" if healed_this_visit else " + REST"), Ch3Style.white(_glow), 12)
