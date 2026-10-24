class_name CuratorBell
extends Node2D

## CuratorBell
## Bell Rain hazard (THE CURATOR, phase II). A red floor marker glows for
## `delay` s (0.9) before a bell drops onto it; the impact hurts the hero once
## if standing in its column. Readable in Dead Air: the marker is self-lit red.
## Origin = floor point of the impact.

const WIDTH: float = 20.0
const HEIGHT: float = 110.0
const DROP_TIME: float = 0.12

var delay: float = 0.9
var damage: int = 1
var source: Node = null

var _t: float = 0.0
var _landed: bool = false
var _hitbox: VillainHitbox = null


static func drop(parent: Node, floor_pos: Vector2, p_delay: float, p_source: Node) -> CuratorBell:
	var b := CuratorBell.new()
	b.delay = p_delay
	b.source = p_source
	parent.add_child(b)
	b.global_position = floor_pos
	return b


func _ready() -> void:
	add_to_group(&"curator_bells")
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 4
	_hitbox = VillainHitbox.new()
	_hitbox.configure({"damage": damage, "poise": 30.0, "knockback": 200.0})
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	add_child(_hitbox)


func _physics_process(delta: float) -> void:
	_t += delta
	if not _landed and _t >= delay:
		_landed = true
		_impact()
	if _t >= delay + 0.5:
		set_physics_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.2)
		tw.tween_callback(queue_free)
	queue_redraw()


func _impact() -> void:
	ParticlesFactory.spawn_smash_impact(get_parent(), global_position)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.2)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 0.5)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 240.0, 1.8, NoiseEvent.NoiseType.IMPACT, source))
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null:
		return
	var feet: float = EnemyBase.feet_y(p)
	if absf(p.global_position.x - global_position.x) > WIDTH or feet < global_position.y - HEIGHT or feet > global_position.y + 8.0:
		return
	var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.receive_hit(_hitbox)


func _draw() -> void:
	var red := Color(0.878, 0.0, 0.0, 1.0)
	var white := Color(1.0, 1.0, 1.0, 1.0)
	if not _landed:
		# Floor marker: pulsing red bar + faint column, brighter as the bell nears.
		var k: float = clampf(_t / delay, 0.0, 1.0)
		draw_rect(Rect2(-WIDTH, -HEIGHT, WIDTH * 2.0, HEIGHT), Color(red.r, red.g, red.b, 0.06 + 0.1 * k))
		draw_line(Vector2(-WIDTH, 0.0), Vector2(WIDTH, 0.0), red, 2.0 + 1.5 * k, true)
		draw_line(Vector2(-WIDTH * 0.5, -4.0), Vector2(WIDTH * 0.5, -4.0), red, 1.0, true)
		# The bell appears high above in the last DROP_TIME and falls.
		var drop_k: float = clampf((_t - (delay - DROP_TIME)) / DROP_TIME, 0.0, 1.0)
		if drop_k > 0.0:
			_draw_bell(Vector2(0.0, -HEIGHT * (1.0 - drop_k)), white)
	else:
		_draw_bell(Vector2.ZERO, white)
		var r: float = 8.0 + 60.0 * clampf((_t - delay) / 0.3, 0.0, 1.0)
		draw_arc(Vector2(0.0, -6.0), r, PI, TAU, 18, Color(1.0, 1.0, 1.0, 0.8), 1.25, true)


func _draw_bell(base: Vector2, col: Color) -> void:
	var pts := PackedVector2Array([base + Vector2(-5.0, -22.0), base + Vector2(5.0, -22.0),
			base + Vector2(10.0, 0.0), base + Vector2(-10.0, 0.0)])
	draw_colored_polygon(pts, Color.BLACK)
	pts.append(pts[0])
	draw_polyline(pts, col, 1.5, true)
	draw_line(base + Vector2(0.0, -22.0), base + Vector2(0.0, -26.0), col, 1.5, true)
