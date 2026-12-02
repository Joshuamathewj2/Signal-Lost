class_name AwarenessBar
extends Node2D

var enemy: Node2D = null
var current_val: float = 0.0
var is_revealed: bool = false
var fade_tween: Tween = null
var _sense_y: float = -46.0

func _ready() -> void:
	modulate.a = 0.0
	z_index = 50
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat

func setup(p_enemy: Node2D) -> void:
	enemy = p_enemy
	var data: Variant = enemy.get("enemy_data") if enemy != null else null
	if data is Dictionary:
		_sense_y = float((data as Dictionary).get("sense_y", -46.0))
	if enemy != null and "awareness" in enemy and enemy.awareness != null:
		if not enemy.awareness.awareness_changed.is_connected(_on_awareness_changed):
			enemy.awareness.awareness_changed.connect(_on_awareness_changed)
		current_val = enemy.awareness.value

func _on_awareness_changed(new_val: float, _old_val: float) -> void:
	current_val = new_val
	queue_redraw()

func _process(_delta: float) -> void:
	if enemy == null or not is_instance_valid(enemy):
		queue_free()
		return

	# Position above enemy antenna / head (tall Zodiac bosses set "sense_y" in their JSON)
	global_position = enemy.global_position + Vector2(0.0, _sense_y)

	var reveal: float = 0.0
	if PulseRegistry != null:
		reveal = PulseRegistry.reveal_at(enemy.global_position)

	var should_reveal: bool = reveal > 0.05
	if should_reveal != is_revealed:
		is_revealed = should_reveal
		if fade_tween != null and fade_tween.is_valid():
			fade_tween.kill()
		fade_tween = create_tween()
		var target_a: float = 1.0 if is_revealed else 0.0
		fade_tween.tween_property(self, "modulate:a", target_a, 0.15)

func _draw() -> void:
	if modulate.a <= 0.01:
		return

	# 24x3 px track #5A0000
	var track_rect := Rect2(-12.0, -1.5, 24.0, 3.0)
	draw_rect(track_rect, Color("#5A0000"), true)

	# Red fill width = 24 * awareness
	var fill_w: float = 24.0 * clampf(current_val, 0.0, 1.0)
	if fill_w > 0.0:
		var fill_rect := Rect2(-12.0, -1.5, fill_w, 3.0)
		draw_rect(fill_rect, Palette.color(&"danger"), true)
