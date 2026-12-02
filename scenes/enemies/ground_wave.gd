class_name GroundWave
extends Node2D

## GroundWave
## v4 Sumo "ground_wave": a shockwave that runs along the floor away from the
## caster at `wave_speed` for `wave_range` px. Hurts a grounded hero once when
## the front passes them (jump it). Drawn as a self-lit red crest + the caster's
## shockwave art, and it rings the floor (IMPACT noise) every 64 px so the wave
## is heard - and seen by sonar - as it travels.

const CREST_W: float = 18.0
const HIT_DY: float = 30.0

var dir: int = 1
var speed: float = 300.0
var max_range: float = 460.0
var damage: int = 2
var poise: float = 50.0
var knockback: float = 300.0
var source: Node = null
var unit: String = ""

var _travelled: float = 0.0
var _rang_at: float = 0.0
var _done: bool = false
var _hitbox: VillainHitbox = null
var _sprite: ManifestSprite = null
var _t: float = 0.0


static func launch(parent: Node, caster: Node2D, facing: int, attack: Dictionary) -> GroundWave:
	if parent == null or caster == null:
		return null
	var w := GroundWave.new()
	w.dir = facing
	w.speed = float(attack.get("wave_speed", 300.0))
	w.max_range = float(attack.get("wave_range", 460.0))
	w.damage = int(attack.get("damage", 2))
	w.poise = float(attack.get("poise", 50.0))
	w.knockback = float(attack.get("knockback", 300.0))
	w.source = caster
	var data: Variant = caster.get("enemy_data")
	w.unit = String((data as Dictionary).get("manifest", "")) if data is Dictionary else ""
	parent.add_child(w)
	w.global_position = Vector2(caster.global_position.x + float(facing) * 24.0, EnemyBase.feet_y(caster))
	return w


func _ready() -> void:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	material = mat
	z_index = 4
	_hitbox = VillainHitbox.new()
	_hitbox.configure({"damage": damage, "poise": poise, "knockback": knockback})
	_hitbox.collision_layer = 0
	_hitbox.collision_mask = 0
	_hitbox.monitoring = false
	add_child(_hitbox)
	if unit != "":
		_sprite = ManifestSprite.new()
		_sprite.use_parent_material = true
		add_child(_sprite)
		_sprite.unit = unit
		_sprite.set_display_scale(float(_sprite.manifest.get("scale", 1.0)) * 0.45)
		_sprite.set_facing(dir)
		if not _sprite.play_anim(&"shockwave"):
			_sprite.visible = false
		_sprite.position.y = 4.0


func _physics_process(delta: float) -> void:
	_t += delta
	var step: float = speed * delta
	global_position.x += float(dir) * step
	_travelled += step
	if _travelled - _rang_at >= 64.0:
		_rang_at = _travelled
		if NoiseBus != null:
			var src: Node = source if is_instance_valid(source) else null
			NoiseBus.emit_noise(NoiseEvent.make(global_position, 140.0, 1.2, NoiseEvent.NoiseType.IMPACT, src))
	if not _done:
		_check_hit()
	queue_redraw()
	if _travelled >= max_range:
		set_physics_process(false)
		var t := create_tween()
		t.tween_property(self, "modulate:a", 0.0, 0.15)
		t.tween_callback(queue_free)


func _check_hit() -> void:
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if p == null:
		return
	if p is CharacterBody2D and not (p as CharacterBody2D).is_on_floor():
		return
	if absf(p.global_position.x - global_position.x) > CREST_W or absf(EnemyBase.feet_y(p) - global_position.y) > HIT_DY:
		return
	_done = true
	var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.receive_hit(_hitbox)


func _draw() -> void:
	var h: float = 14.0 + 6.0 * sin(_t * 30.0)
	var red := Color(0.878, 0.0, 0.0, 0.95)
	draw_line(Vector2(-CREST_W * float(dir), 0.0), Vector2(0.0, -h), red, 3.0)
	draw_line(Vector2(0.0, -h), Vector2(CREST_W * 0.5 * float(dir), 0.0), red, 3.0)
	draw_line(Vector2(-40.0 * float(dir), 0.0), Vector2(CREST_W * float(dir), 0.0), Color(1, 1, 1, 0.6), 1.0)
