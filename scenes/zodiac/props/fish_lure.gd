extends Area2D

## Fish lure (Zodiac Shadows Chapter VIII, Mosugurin / Minikhan): the light-eaters'
## one weakness. Touch it and it becomes bait for BAIT_TIME s: every Minikhan within
## RANGE lets go of the hero and swarms the fish (and Mosugurin, the bearer, stops to
## eat - see boss_mosugurin.gd). It refills after REFILL_TIME s, so a room can use it
## again. Room JSON: {"type": "fish_lure", "pos": [x, y]}.

signal baited(pos: Vector2)

const BAIT_TIME: float = 7.0
const REFILL_TIME: float = 15.0
const RANGE: float = 520.0

var room_id: String = ""
var data: Dictionary = {}
var ready_to_use: bool = true
var _t: float = 0.0
var _refill: float = 0.0


func _ready() -> void:
	add_to_group(&"fish_lures")
	collision_layer = 0
	collision_mask = 0
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(28, 28)
	cs.shape = shape
	cs.position = Vector2(0, -14)
	add_child(cs)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 3
	body_entered.connect(func(b: Node2D) -> void:
		if b.is_in_group(&"player"):
			bait())


## Public for tests.
func bait() -> bool:
	if not ready_to_use or not is_inside_tree():
		return false
	ready_to_use = false
	_refill = REFILL_TIME
	var n: int = 0
	for m in get_tree().get_nodes_in_group(&"minikhan"):
		var mk: Node2D = m as Node2D
		if mk == null or bool(mk.get("is_dead")):
			continue
		# A latched one rides on the hero: measure from where the hero is.
		var host_body: Node2D = mk.get("latched_to") as Node2D
		var at: Vector2 = host_body.global_position if host_body != null and is_instance_valid(host_body) else mk.global_position
		if at.distance_to(global_position) <= RANGE:
			mk.call("lure", global_position, BAIT_TIME)
			n += 1
	for b in get_tree().get_nodes_in_group(&"zodiac_boss"):
		if b.has_method("on_fish_lure") and (b as Node2D).global_position.distance_to(global_position) <= RANGE * 1.5:
			b.call("on_fish_lure", global_position, BAIT_TIME)
	baited.emit(global_position)
	Ch3Style.banner(self, "FISH! THE LIGHT-EATERS FORGET YOU" if n > 0 else "A FISH LURE - SAVE IT FOR THE LIGHT-EATERS")
	if AudioManager != null:
		AudioManager.play_sfx(&"key_pickup", global_position, 1.4)
	return true


func _process(delta: float) -> void:
	_t += delta
	if not ready_to_use:
		_refill -= delta
		if _refill <= 0.0:
			ready_to_use = true
	queue_redraw()


func _draw() -> void:
	var a: float = 1.0 if ready_to_use else 0.25
	var bob: float = sin(_t * 3.0) * 2.0
	var tex: Texture2D = ZodiacArt.tex("fish_lure")
	if tex != null:
		draw_texture_rect(tex, Rect2(-14, -30 + bob, 28, 28), false, Color(1, 1, 1, a))
		return
	# placeholder_fish_lure: a little silver fish with an orange fin.
	var c := Vector2(0, -16 + bob)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(0, -6), c + Vector2(10, 0), c + Vector2(0, 6)]), Color(0.85, 0.88, 0.95, a))
	draw_colored_polygon(PackedVector2Array([c + Vector2(-10, 0), c + Vector2(-16, -6), c + Vector2(-16, 6)]), Color(1.0, 0.55, 0.15, a))
	draw_circle(c + Vector2(5, -1), 1.5, Color(0, 0, 0, a))
	if ready_to_use:
		draw_arc(c, 16.0 + sin(_t * 4.0) * 2.0, 0.0, TAU, 20, Color(1.0, 0.9, 0.5, 0.35), 1.0)
