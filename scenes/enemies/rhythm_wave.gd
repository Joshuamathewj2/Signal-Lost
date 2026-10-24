class_name RhythmWave
extends Node2D

## RhythmWave
## Borrowed Rhythm projectile: THE CURATOR replays the hero's own inputs.
##   LOW  (your light attack)  a knee-high slash wave along the floor.
##        Jump over it or parry it (parry shatters it).
##   TALL (your heavy attack)  a wall of sound as tall as the room's doors.
##        Unblockable: only a dash (i-frames) passes through.
## Origin = floor point under the wave; travels horizontally, breaks on walls.
## Self-lit red/white line-art so it reads in the dark.

enum Mode { LOW, TALL }

const LOW_HEIGHT: float = 26.0
const TALL_HEIGHT: float = 120.0
const HALF_WIDTH: float = 12.0

var mode: Mode = Mode.LOW
var dir: int = 1
var speed: float = 320.0
var life: float = 2.4
var damage: int = 1
var source: Node = null

var _hitbox: VillainHitbox = null
var _done: bool = false
var _t: float = 0.0


static func spawn(parent: Node, floor_pos: Vector2, p_mode: Mode, p_dir: int, p_source: Node) -> RhythmWave:
	var w := RhythmWave.new()
	w.mode = p_mode
	w.dir = 1 if p_dir >= 0 else -1
	w.source = p_source
	if p_mode == Mode.TALL:
		w.speed = 280.0
	parent.add_child(w)
	w.global_position = floor_pos
	return w


func height() -> float:
	return TALL_HEIGHT if mode == Mode.TALL else LOW_HEIGHT


func _ready() -> void:
	add_to_group(&"rhythm_waves")
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 4
	_hitbox = VillainHitbox.new()
	_hitbox.configure({"damage": damage, "poise": 25.0, "knockback": 220.0})
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	add_child(_hitbox)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 260.0, 1.4, NoiseEvent.NoiseType.ENEMY, source))


func _physics_process(delta: float) -> void:
	_t += delta
	var step: float = float(dir) * speed * delta
	if _blocked(step):
		_dissipate()
		return
	global_position.x += step
	if not _done:
		_check_hit()
	if _t >= life:
		_dissipate()
	queue_redraw()


func _blocked(step: float) -> bool:
	if not is_inside_tree():
		return false
	var from := global_position + Vector2(0.0, -10.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(step + float(dir) * HALF_WIDTH, 0.0), 1)
	return not get_world_2d().direct_space_state.intersect_ray(q).is_empty()


func _check_hit() -> void:
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null:
		return
	var feet: float = EnemyBase.feet_y(p)
	var head: float = feet - 30.0
	if absf(p.global_position.x - global_position.x) > HALF_WIDTH + 8.0:
		return
	# Overlap test between the hero's body and the wave's column.
	if feet < global_position.y - height() or head > global_position.y + 4.0:
		return
	_done = true
	if mode == Mode.TALL:
		# Unblockable: guard / parry cannot stop it, the dash's i-frames can.
		var info := DamageInfo.make(damage, source, DamageInfo.Faction.ENEMY,
				Vector2(float(dir) * 240.0, -100.0), &"unblockable")
		info.poise_damage = 30.0
		info.hitstop_ms = 80
		info.apply_to(p)
	else:
		var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
		if hurt != null:
			hurt.receive_hit(_hitbox)


## The hero's parry (CombatController calls deflect on the hitbox owner).
func deflect(_by_actor: Node = null) -> void:
	_dissipate()


func _dissipate() -> void:
	if not is_physics_processing():
		return
	set_physics_process(false)
	_done = true
	if is_inside_tree():
		ParticlesFactory.spawn_hit_spark(get_parent(), global_position + Vector2(0.0, -height() * 0.5))
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.15)
	tw.tween_callback(queue_free)


func _draw() -> void:
	var h: float = height()
	var red := Color(0.878, 0.0, 0.0, 0.95)
	var white := Color(1.0, 1.0, 1.0, 0.9)
	var f: float = float(dir)
	if mode == Mode.LOW:
		# Crescent slash skimming the floor.
		var pts := PackedVector2Array()
		for i in 9:
			var k: float = float(i) / 8.0
			pts.append(Vector2(f * (sin(k * PI) * HALF_WIDTH), -k * h))
		draw_polyline(pts, red, 2.0, true)
		draw_line(Vector2(-f * 18.0, -2.0), Vector2(f * 4.0, -2.0), white, 1.0, true)
	else:
		# A standing wall of sound: stacked chevrons.
		draw_line(Vector2(0.0, 0.0), Vector2(0.0, -h), red, 2.0, true)
		var n: int = 7
		for i in n:
			var y: float = -h * (float(i) + 0.5) / float(n)
			var wob: float = 3.0 * sin(_t * 18.0 + float(i))
			draw_line(Vector2(-f * 8.0, y - 6.0), Vector2(f * (6.0 + wob), y), white, 1.25, true)
			draw_line(Vector2(f * (6.0 + wob), y), Vector2(-f * 8.0, y + 6.0), white, 1.25, true)
