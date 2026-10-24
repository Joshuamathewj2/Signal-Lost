class_name EchoCache
extends Area2D

## EchoCache
## A hidden tuning fork: touching it grants +10 Echo Fragments once, forever
## (Progression cache key "ch3:<room_id>:<id>"). The fork is drawn with the
## reveal material (only sonar shows it); a tiny red glint twinkles unlit.

signal collected(key: String)

const REWARD: int = 10

@export var room_id: String = ""
@export var cache_id: String = "c1"

var taken: bool = false
var _t: float = 0.0
var _fork: Node2D = null


func cache_key() -> String:
	return "ch3:%s:%s" % [room_id, cache_id]


func _ready() -> void:
	add_to_group(&"echo_caches")
	add_to_group(&"interactable")
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(5, true)
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(24, 32)
	cs.shape = shape
	cs.position = Vector2(0, -16)
	add_child(cs)
	_fork = Node2D.new()
	_fork.name = "Fork"
	_fork.material = Ch3Style.reveal_only()
	_fork.draw.connect(_draw_fork)
	add_child(_fork)
	material = Ch3Style.unshaded()
	_t = fmod(global_position.x * 0.37, 3.0)
	if Progression != null and Progression.is_cache_taken(cache_key()):
		taken = true
		visible = false
		set_deferred(&"monitoring", false)
	body_entered.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group(&"player"):
			collect()
	)


func collect() -> void:
	if taken:
		return
	taken = true
	if Progression != null:
		if not Progression.take_cache(cache_key()):
			visible = false
			return
		Progression.add_echoes(REWARD, "echo_cache")
	Ch3Style.banner(self, "ECHO CACHE  +%d" % REWARD)
	if AudioManager != null:
		AudioManager.play_sfx(&"fragment_pickup", global_position)
	collected.emit(cache_key())
	var tw := create_tween()
	tw.tween_property(self, "scale", Vector2(1.6, 1.6), 0.25)
	tw.parallel().tween_property(self, "modulate:a", 0.0, 0.25)
	tw.tween_callback(func() -> void: visible = false)
	set_deferred(&"monitoring", false)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw_fork() -> void:
	var c: Color = Ch3Style.WHITE
	_fork.draw_line(Vector2(0, 0), Vector2(0, -10), c, 2.0)
	_fork.draw_line(Vector2(-6, -10), Vector2(6, -10), c, 2.0)
	_fork.draw_line(Vector2(-6, -10), Vector2(-6, -28), c, 2.0)
	_fork.draw_line(Vector2(6, -10), Vector2(6, -28), c, 2.0)
	_fork.draw_line(Vector2(-4, 0), Vector2(4, 0), c, 2.0)


func _draw() -> void:
	# Red glint: a short twinkle every 3 s at a tine tip (visible in darkness).
	var k: float = fmod(_t, 3.0)
	if k < 0.35:
		var a: float = sin(k / 0.35 * PI)
		var p := Vector2(6, -28)
		draw_line(p + Vector2(-4 * a, 0), p + Vector2(4 * a, 0), Ch3Style.red(0.9 * a), 1.0)
		draw_line(p + Vector2(0, -4 * a), p + Vector2(0, 4 * a), Ch3Style.red(0.9 * a), 1.0)
	draw_circle(Vector2(6, -28), 1.0, Ch3Style.red(0.35))
