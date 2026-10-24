class_name ManifestProjectile
extends Projectile

## ManifestProjectile
## Enemy projectile drawn with a manifest animation (arrows, flail balls,
## floating swords). Keeps every Projectile rule: hurts the hero, can be parried
## back at its shooter, breaks on terrain. Optional gravity bends it into an arc.
## v3 `ricochet`: the shot bounces off walls that many times before breaking;
## every bounce flashes white (and is itself a small, hearable impact).

@export var unit: String = ""
@export var anim: StringName = &"arrow"
@export var sprite_scale: float = 0.0
@export var arc_gravity: float = 0.0
@export var spin: float = 0.0     ## rad/s of visual spin (flail balls, swords)
@export var ricochet: int = 0     ## wall bounces left

const BOUNCE_FLASH_TIME: float = 0.12

var bounces: int = 0
var _bounce_flash: float = 0.0

var _holder: Node2D = null
var _sprite: ManifestSprite = null


func _ready() -> void:
	super._ready()
	if unit.is_empty():
		return
	_holder = Node2D.new()
	_holder.use_parent_material = true
	add_child(_holder)
	_sprite = ManifestSprite.new()
	_sprite.use_parent_material = true
	_sprite.procedural_enabled = false
	_sprite.display_scale_override = sprite_scale
	_holder.add_child(_sprite)
	_sprite.unit = unit
	_sprite.play_anim(anim)
	_orient()


func _physics_process(delta: float) -> void:
	if arc_gravity != 0.0 and not is_deflected:
		var v: Vector2 = direction * speed
		v.y += arc_gravity * delta
		speed = v.length()
		direction = v.normalized()
	position += direction * speed * delta
	lifetime -= delta
	if lifetime <= 0.0:
		queue_free()
		return
	_orient()
	if spin != 0.0 and _holder != null:
		_holder.rotation += spin * delta
	if _bounce_flash > 0.0:
		_bounce_flash -= delta
		queue_redraw()


func _orient() -> void:
	if _holder == null or spin != 0.0:
		return
	_holder.rotation = direction.angle()


func _draw() -> void:
	# Faint red streak behind the art so the shot reads in total darkness.
	var col := Color.WHITE if is_deflected else Palette.color(&"danger")
	col.a = 0.55
	draw_line(-direction * 14.0, Vector2.ZERO, col, 1.5)
	if _bounce_flash > 0.0:
		var a: float = _bounce_flash / BOUNCE_FLASH_TIME
		draw_circle(Vector2.ZERO, 3.0 + 5.0 * (1.0 - a), Color(1.0, 1.0, 1.0, a))


func _impact_terrain() -> void:
	if not is_deflected and try_ricochet(_surface_normal()):
		return
	super._impact_terrain()


## Bounces off a surface with normal `n`. False once the bounces are spent.
func try_ricochet(n: Vector2) -> bool:
	if ricochet <= 0 or n == Vector2.ZERO:
		return false
	ricochet -= 1
	bounces += 1
	direction = direction.bounce(n.normalized()).normalized()
	position += n.normalized() * 6.0
	_bounce_flash = BOUNCE_FLASH_TIME
	_orient()
	queue_redraw()
	if is_inside_tree():
		ParticlesFactory.spawn_hit_spark(get_parent(), global_position)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 90.0, 1.0, NoiseEvent.NoiseType.IMPACT, null))
	return true


## Normal of the terrain just hit (short ray along the flight path).
func _surface_normal() -> Vector2:
	if not is_inside_tree():
		return Vector2(-signf(direction.x), 0.0)
	var q := PhysicsRayQueryParameters2D.create(global_position - direction * 20.0, global_position + direction * 20.0, 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	if hit.is_empty():
		return Vector2(-signf(direction.x), 0.0) if absf(direction.x) > 0.01 else Vector2(0.0, -signf(direction.y))
	return hit["normal"]


func deflect(by_actor: Node = null) -> void:
	super.deflect(by_actor)
	arc_gravity = 0.0
	_orient()
