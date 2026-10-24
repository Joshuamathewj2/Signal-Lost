class_name WeaponSpecials
extends RefCounted

## WeaponSpecials
## Scripted heavy attacks of the v3 arsenal, fired by CombatController on the
## heavy's first active frame (data/weapons.json "special"):
##   kunai_throw  silent thrown kunai
##   chain_throw  Kusarigama chain: reel an enemy in, or stick as an Echo Snare
##   fault_line   Odachi slam whose vibration runs along the hero's platform:
##                reveals it and staggers every enemy standing on it
##   gale         War Fan gust: shoves enemies, turns projectiles, and throws a
##                decoy sound ahead of the hero

const CHAIN_SNARE_SCRIPT: Script = preload("res://scenes/player/subweapons/chain_snare.gd")
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)
const FAULT_RANGE: float = 420.0
const FAULT_STEP: float = 16.0


static func fire(ctrl: CombatController, special: String, atk: AttackData) -> void:
	if ctrl == null or ctrl.player == null or not ctrl.is_inside_tree():
		return
	match special:
		"kunai_throw":
			ctrl.throw_kunai()
		"chain_throw":
			_chain_throw(ctrl)
		"fault_line":
			_fault_line_strike(ctrl, atk)
		"gale":
			_gale(ctrl, atk)


static func _facing(ctrl: CombatController) -> int:
	return ctrl.motor.facing if ctrl.motor != null else 1


## Decoy sound (type DECOY, tag "lure"): villains investigate it as if it were you.
static func emit_lure(source: Node, pos: Vector2, radius: float, loudness: float) -> void:
	if NoiseBus == null:
		return
	var ev := NoiseEvent.make(pos, radius, loudness, NoiseEvent.NoiseType.DECOY, source)
	ev.tag = &"lure"
	NoiseBus.emit_noise(ev)
	if source is Node2D and (source as Node2D).is_inside_tree():
		LureMarker.spawn((source as Node2D).get_parent(), pos)


# --- Kusarigama ----------------------------------------------------------------

static func _chain_throw(ctrl: CombatController) -> void:
	var p: CharacterBody2D = ctrl.player
	var snare: Area2D = CHAIN_SNARE_SCRIPT.new() as Area2D
	var f: int = _facing(ctrl)
	snare.set("hero", p)
	snare.set("direction", Vector2(float(f), 0.0))
	snare.set("rings", 6 if ctrl._has_upgrade("snare_chorus") else 3)
	snare.set("iron_reel", ctrl._has_upgrade("snare_reel"))
	snare.global_position = p.global_position + Vector2(float(f) * 14.0, -14.0)
	p.get_parent().add_child(snare)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_naginata_thrust", p.global_position, 1.3)


# --- Odachi --------------------------------------------------------------------

static func _fault_line_strike(ctrl: CombatController, atk: AttackData) -> void:
	# The blade itself still hits in front, for the attack's active frames.
	if ctrl.hitbox != null:
		ctrl._configure_hitbox(atk)
		ctrl.hitbox.activate()
		ctrl.get_tree().create_timer(atk.active_duration_sec()).timeout.connect(func() -> void:
			if is_instance_valid(ctrl) and ctrl.hitbox != null:
				ctrl.hitbox.deactivate()
		)
	SlashArc.spawn(ctrl.player, Vector2(0.0, -10.0), _facing(ctrl), atk.reach)
	fault_line(ctrl.player, 1.0)
	if ctrl._has_upgrade("aftershock"):
		var hero: Node2D = ctrl.player
		ctrl.get_tree().create_timer(0.5).timeout.connect(func() -> void:
			if is_instance_valid(hero) and hero.is_inside_tree():
				fault_line(hero, 0.6)
		)


## The floor span the hero stands on, as [left_x, right_x, floor_y]; empty if airborne.
static func floor_span(hero: Node2D) -> Array:
	var space: PhysicsDirectSpaceState2D = hero.get_world_2d().direct_space_state
	var down := PhysicsRayQueryParameters2D.create(hero.global_position + Vector2(0.0, -8.0), hero.global_position + Vector2(0.0, 40.0), 3)
	down.exclude = [hero.get_rid()] if hero is CollisionObject2D else []
	var hit: Dictionary = space.intersect_ray(down)
	if hit.is_empty():
		return []
	var fy: float = (hit["position"] as Vector2).y
	var ends: Array[float] = [hero.global_position.x, hero.global_position.x]
	for side in [-1, 1]:
		var x: float = hero.global_position.x
		var travelled: float = 0.0
		while travelled < FAULT_RANGE:
			var nx: float = x + float(side) * FAULT_STEP
			var wall := PhysicsRayQueryParameters2D.create(Vector2(x, fy - 10.0), Vector2(nx, fy - 10.0), 1)
			if not space.intersect_ray(wall).is_empty():
				break
			var probe := PhysicsRayQueryParameters2D.create(Vector2(nx, fy - 4.0), Vector2(nx, fy + 6.0), 3)
			if space.intersect_ray(probe).is_empty():
				break
			x = nx
			travelled += FAULT_STEP
		ends[0 if side < 0 else 1] = x
	return [ends[0], ends[1], fy]


## Seismic slam along the hero's platform. `power` scales poise and noise (aftershock 0.6).
static func fault_line(hero: Node2D, power: float) -> int:
	var span: Array = floor_span(hero)
	if span.is_empty():
		return 0
	var lx: float = span[0]
	var rx: float = span[1]
	var fy: float = span[2]
	var tree: SceneTree = hero.get_tree()
	var staggered: int = 0
	for e in tree.get_nodes_in_group(&"enemies"):
		if not (e is Node2D) or e == hero:
			continue
		var ep: Vector2 = (e as Node2D).global_position
		if ep.x < lx - 12.0 or ep.x > rx + 12.0 or ep.y - fy > 6.0 or fy - ep.y > 80.0:
			continue
		if e is CharacterBody2D and not (e as CharacterBody2D).is_on_floor():
			continue
		staggered += 1
		var pc: Node = e.get_node_or_null("PoiseComponent")
		if pc != null and pc.has_method("damage_poise"):
			pc.call("damage_poise", 70.0 * power)
		var hc: Node = e.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("take_damage"):
			hc.call("take_damage", 1, Vector2(0.0, -120.0), &"fault_line")
		if e.has_method("stagger"):
			e.call("stagger", 1.2 * power)
		elif e.has_method("apply_impulse"):
			e.call("apply_impulse", Vector2(0.0, -160.0), 0.4)
	# The vibration lights the platform: Whisper reveals along it.
	var sonar: Node = tree.get_first_node_in_group(&"sonar_system")
	var prof: PulseProfile = GameConfig.pulse_for_tier(0) if GameConfig != null else null
	if sonar != null and prof != null and sonar.has_method("spawn"):
		for x in [lx, (lx + rx) * 0.5, rx]:
			sonar.call("spawn", prof, Vector2(x, fy - 16.0))
	FaultLineFx.spawn(hero.get_parent(), lx, rx, fy)
	ParticlesFactory.spawn_smash_impact(hero.get_parent(), Vector2(hero.global_position.x, fy))
	tree.call_group(&"camera_rig", &"add_trauma", 0.5 * power)
	if NoiseBus != null:
		var ev := NoiseEvent.make(Vector2(hero.global_position.x, fy), 520.0 * power, 3.0 * power, NoiseEvent.NoiseType.IMPACT, hero)
		ev.tag = &"fault_line"
		NoiseBus.emit_noise(ev)
	return staggered


# --- War Fan -------------------------------------------------------------------

static func _gale(ctrl: CombatController, atk: AttackData) -> void:
	var p: CharacterBody2D = ctrl.player
	var f: int = _facing(ctrl)
	var origin: Vector2 = p.global_position + Vector2(0.0, -12.0)
	for e in ctrl.get_tree().get_nodes_in_group(&"enemies"):
		if not (e is Node2D):
			continue
		var d: Vector2 = (e as Node2D).global_position - p.global_position
		if d.x * float(f) < -8.0 or absf(d.x) > atk.reach + 20.0 or absf(d.y) > 56.0:
			continue
		if e.has_method("apply_impulse"):
			e.call("apply_impulse", Vector2(float(f) * atk.knockback_force, -80.0), 0.45)
		var pc: Node = e.get_node_or_null("PoiseComponent")
		if pc != null and pc.has_method("damage_poise"):
			pc.call("damage_poise", atk.poise_damage)
	# Turn incoming projectiles around.
	var q := PhysicsShapeQueryParameters2D.new()
	var circle := CircleShape2D.new()
	circle.radius = 96.0
	q.shape = circle
	q.transform = Transform2D(0.0, origin + Vector2(float(f) * 48.0, 0.0))
	q.collide_with_areas = true
	q.collide_with_bodies = false
	q.collision_mask = 0xFFFFFFFF
	for hit in p.get_world_2d().direct_space_state.intersect_shape(q, 16):
		var c: Object = hit.get("collider")
		if c != null and c.has_method("deflect"):
			c.call("deflect", p)
	# Throw the sound away from you.
	var tempest: bool = ctrl._has_upgrade("tempest")
	var dist: float = 520.0 if tempest else 260.0
	emit_lure(p, p.global_position + Vector2(float(f) * dist, -8.0), 420.0 if tempest else 300.0, 3.2 if tempest else 2.2)
	GustFx.spawn(p.get_parent(), origin, f)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_parry_deflect", p.global_position, 0.8)


# --- Tiny procedural FX (tri-color, unshaded) ----------------------------------

class FaultLineFx extends Node2D:
	var pts: PackedVector2Array = PackedVector2Array()
	var life: float = 0.7

	static func spawn(parent: Node, lx: float, rx: float, fy: float) -> void:
		if parent == null:
			return
		var fx := FaultLineFx.new()
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		fx.material = mat
		fx.z_index = 15
		var x: float = lx
		var i: int = 0
		while x <= rx:
			fx.pts.append(Vector2(x, fy - 1.0 - (3.0 if i % 2 == 0 else 0.0) - float((i * 7) % 3)))
			x += 9.0
			i += 1
		parent.add_child(fx)

	func _process(delta: float) -> void:
		life -= delta
		modulate.a = clampf(life / 0.7, 0.0, 1.0)
		if life <= 0.0:
			queue_free()

	func _draw() -> void:
		if pts.size() >= 2:
			draw_polyline(pts, RED, 2.5)
			draw_polyline(pts, Color(1, 1, 1, 0.8), 1.0)


class GustFx extends Node2D:
	var facing: int = 1
	var t: float = 0.0

	static func spawn(parent: Node, pos: Vector2, f: int) -> void:
		if parent == null:
			return
		var fx := GustFx.new()
		fx.facing = f
		fx.global_position = pos
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		fx.material = mat
		fx.z_index = 15
		parent.add_child(fx)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t >= 0.35:
			queue_free()

	func _draw() -> void:
		var k: float = t / 0.35
		for i in 3:
			var r: float = 24.0 + 70.0 * k + float(i) * 12.0
			var a0: float = -0.6 if facing > 0 else PI - 0.6
			draw_arc(Vector2.ZERO, r, a0, a0 + 1.2, 16, Color(1, 1, 1, (1.0 - k) * (0.8 - 0.2 * float(i))), 2.0)


class LureMarker extends Node2D:
	var t: float = 0.0

	static func spawn(parent: Node, pos: Vector2) -> void:
		if parent == null:
			return
		var fx := LureMarker.new()
		fx.global_position = pos
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		fx.material = mat
		fx.z_index = 14
		parent.add_child(fx)

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()
		if t >= 0.9:
			queue_free()

	func _draw() -> void:
		var k: float = t / 0.9
		draw_arc(Vector2.ZERO, 6.0 + 40.0 * k, 0.0, TAU, 24, Color(RED, 1.0 - k), 2.0)
		draw_arc(Vector2.ZERO, 3.0 + 18.0 * k, 0.0, TAU, 16, Color(1, 1, 1, (1.0 - k) * 0.7), 1.0)
