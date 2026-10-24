class_name CuratorEcho
extends Area2D

## CuratorEcho
## Echo Choir decoy: looks exactly like THE CURATOR, telegraphs and dashes with
## it, but is only sound. Any sonar wavefront that touches it shatters it with
## a white burst (group wave_reactive, SonarSystem calls on_wavefront). A blade
## shatters it too, with a shriek that gives you away (a loud noise, no damage).
## It never deals damage.

signal shattered(echo: CuratorEcho, by_wave: bool)

const SHRIEK_RADIUS: float = 420.0

var facing: int = -1
var telegraph: float = 0.9
var active: float = 1.0
var speed: float = 420.0
var bounds: Rect2 = Rect2()
var source: Node = null

var visual: BossCuratorVisual = null
var is_shattered: bool = false
var _t: float = 0.0


static func spawn(parent: Node, pos: Vector2, p_facing: int, p_telegraph: float, p_active: float,
		p_speed: float, p_bounds: Rect2, p_source: Node) -> CuratorEcho:
	var e := CuratorEcho.new()
	e.facing = p_facing
	e.telegraph = p_telegraph
	e.active = p_active
	e.speed = p_speed
	e.bounds = p_bounds
	e.source = p_source
	parent.add_child(e)
	e.global_position = pos
	return e


func _ready() -> void:
	add_to_group(&"wave_reactive")
	add_to_group(&"curator_echoes")
	# Same layer as enemy hurtboxes so the hero's blade finds it.
	collision_layer = 8
	collision_mask = 0
	monitoring = false
	var shape := CollisionShape2D.new()
	var cap := CapsuleShape2D.new()
	cap.radius = 16.0
	cap.height = 86.0
	shape.shape = cap
	add_child(shape)
	visual = BossCuratorVisual.new()
	visual.position = Vector2(0.0, 44.0)  # body centre -> feet, as on the boss
	add_child(visual)
	visual.set_facing(facing)
	visual.telegraph(telegraph)
	visual.set_pose(&"dash")


func _physics_process(delta: float) -> void:
	if is_shattered:
		return
	_t += delta
	if _t > telegraph and _t <= telegraph + active:
		global_position.x += float(facing) * speed * delta
		if bounds.size.x > 0.0:
			global_position.x = clampf(global_position.x, bounds.position.x, bounds.end.x)
	elif _t > telegraph + active + 0.3:
		# Out of breath: the echo fades on its own.
		set_physics_process(false)
		var tw := create_tween()
		tw.tween_property(self, "modulate:a", 0.0, 0.3)
		tw.tween_callback(queue_free)


## SonarSystem: a pulse wavefront reached the echo.
func on_wavefront(_profile: PulseProfile, _origin: Vector2) -> void:
	shatter(true)


## Hero blade (HitboxComponent -> receive_hit). No damage, but it shrieks.
func receive_hit(_hitbox: Area2D) -> bool:
	if is_shattered:
		return false
	shatter(false)
	return true


func shatter(by_wave: bool) -> void:
	if is_shattered:
		return
	is_shattered = true
	remove_from_group(&"wave_reactive")
	set_deferred(&"collision_layer", 0)
	visual.shatter()
	if is_inside_tree():
		ParticlesFactory.spawn_hit_spark(get_parent(), global_position)
	if not by_wave and NoiseBus != null:
		# The shriek: loud enough that it reads as "you were found".
		NoiseBus.emit_noise(NoiseEvent.make(global_position, SHRIEK_RADIUS, 3.0, NoiseEvent.NoiseType.ENEMY, source))
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.25)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 1.6 if by_wave else 2.2)
	shattered.emit(self, by_wave)
	var tw := create_tween()
	tw.tween_interval(0.35)
	tw.tween_callback(queue_free)
