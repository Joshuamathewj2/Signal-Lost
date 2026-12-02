class_name PowerController
extends Node

## PowerController (v4 "Overdrive", docs/v4/V4_OVERDRIVE.md §4)
## The hero's four hidden powers, found in Power Reliquaries (Progression.powers).
## One shared RESONANCE meter (100) pays for all of them; each has its own
## cooldown, only one body power (Iron Veil / Colossus) runs at a time, and every
## power costs stealth - that is the balance rule: the strongest move is often
## not to use one.
##   [1] ECHO SHIELD   25 · cd 8 s   bubble for 1.5 s, eats ONE hit (melee or shot).
##                    Blocked inside the first 0.3 s = perfect: attacker loses 60 poise.
##                    Raising it rings out (noise r 200).
##   [2] IRON VEIL     40 · 6 s · cd 18 s   armour: every hit loses 1 damage, no
##                    knockback. Heavy steps (noise r 180), no silent takedowns.
##   [3] COLOSSUS      60 · 5 s · cd 25 s   grow x2.2 (Ant-Man): +1 damage, double
##                    reach, landing stomp crushes (r 90, 2 dmg). Thunderous steps
##                    (noise r 320). Needs headroom to grow.
##   [4] ARC BLASTER   50 · cd 10 s   chest reactor charges 0.6 s (rising tone,
##                    everyone hears it), then a 460 px beam: 3 dmg + 80 poise to
##                    every foe in line, bosses included. Scream-loud.
## Resonance refills 5 / s, starting 2.5 s after the last power use, and carries
## through doors (a room change spawns a new hero; it must not refill the meter).

signal resonance_changed(value: float, max_value: float)
signal power_used(power_id: String)
signal power_denied(power_id: String, reason: String)

const UNIT: String = "hero_powers"
const MAX_RESONANCE: float = 100.0
const REGEN_PER_S: float = 5.0
const REGEN_DELAY: float = 2.5
const SPECS: Dictionary = {
	"shield": {"name": "ECHO SHIELD", "cost": 25.0, "cooldown": 8.0, "time": 1.5, "key": "1"},
	"armour": {"name": "IRON VEIL", "cost": 40.0, "cooldown": 18.0, "time": 6.0, "key": "2"},
	"colossus": {"name": "COLOSSUS", "cost": 60.0, "cooldown": 25.0, "time": 5.0, "key": "3"},
	"blaster": {"name": "ARC BLASTER", "cost": 50.0, "cooldown": 10.0, "time": 0.6, "key": "4"},
}
const ACTIONS: Dictionary = {
	&"power_shield": "shield", &"power_armour": "armour", &"power_colossus": "colossus", &"power_blaster": "blaster",
}
const SHIELD_PERFECT: float = 0.3
const GIANT_SCALE: float = 2.2
const BEAM_RANGE: float = 460.0
const BEAM_HALF_H: float = 26.0
const BEAM_DAMAGE: int = 3
const STOMP_RADIUS: float = 90.0

## Meter carried from the previous hero instance (room change / respawn).
static var carried_resonance: float = MAX_RESONANCE

var player: CharacterBody2D = null
var resonance: float = MAX_RESONANCE
## power id -> seconds left (active) / cooldown ready time (s, engine clock)
var active_left: Dictionary = {}
var ready_at: Dictionary = {}
## Lets tests run powers the save has not unlocked.
var force_unlocked: bool = false

var _regen_wait: float = 0.0
var _step_t: float = 0.0
var _avatar: ManifestSprite = null
var _avatar_root: Node2D = null
var _bubble: ManifestSprite = null
var _beam_hitbox: HitboxComponent = null
var _scaled: Array[Node2D] = []
var _base_scale: Dictionary = {}
var _base_pos: Dictionary = {}
var _airborne: bool = false
var _bar: Control = null


static func of(body: Node) -> PowerController:
	return body.get_node_or_null("PowerController") as PowerController if body != null else null


## +1 weapon damage while Colossus is up (CombatController._configure_hitbox).
static func bonus_damage(body: Node) -> int:
	var pc: PowerController = of(body)
	var zodiac_bonus: int = Zodiac.melee_bonus() if Zodiac != null else 0
	return (1 if pc != null and pc.is_active("colossus") else 0) + zodiac_bonus


## Iron Veil / Colossus are far too loud for a silent takedown.
static func blocks_silent(body: Node) -> bool:
	var pc: PowerController = of(body)
	return pc != null and (pc.is_active("armour") or pc.is_active("colossus"))


func _ready() -> void:
	player = get_parent() as CharacterBody2D
	resonance = carried_resonance
	_avatar_root = Node2D.new()
	_avatar_root.name = "PowerAvatar"
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_avatar_root.material = mat
	_avatar_root.z_index = 3
	player.add_child.call_deferred(_avatar_root)
	_beam_hitbox = HitboxComponent.new()
	_beam_hitbox.name = "BeamHitbox"
	_beam_hitbox.damage = BEAM_DAMAGE
	_beam_hitbox.poise_damage = 80.0
	_beam_hitbox.knockback_force = 340.0
	_beam_hitbox.collision_layer = 0
	_beam_hitbox.collision_mask = 0
	_beam_hitbox.set_meta(&"is_heavy", true)
	player.add_child.call_deferred(_beam_hitbox)
	var motor: Node = player.get("motor") as Node
	if motor != null and motor.has_signal("landed"):
		motor.connect("landed", _on_landed)
	_attach_bar.call_deferred()


func _attach_bar() -> void:
	if not is_inside_tree() or not has_any_power() or (_bar != null and is_instance_valid(_bar)):
		return
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud == null:
		return
	_bar = PowerBar.new()
	_bar.set("powers", self)
	hud.add_child(_bar)


func _exit_tree() -> void:
	carried_resonance = resonance
	if _bar != null and is_instance_valid(_bar):
		_bar.queue_free()


func has_power(id: String) -> bool:
	# Zodiac Shadows runs use the talismans instead (same number keys).
	if Zodiac != null and Zodiac.active and not force_unlocked:
		return false
	return force_unlocked or (Progression != null and Progression.has_power(id))


func has_any_power() -> bool:
	for id in SPECS:
		if has_power(id):
			return true
	return false


func is_active(id: String) -> bool:
	return float(active_left.get(id, 0.0)) > 0.0


func cooldown_left(id: String) -> float:
	return maxf(float(ready_at.get(id, 0.0)) - _now(), 0.0)


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


func _unhandled_input(event: InputEvent) -> void:
	if player == null or not bool(player.get("is_alive")):
		return
	# Zodiac Shadows: keys 1-4 belong to the talismans; never swallow them here.
	if Zodiac != null and Zodiac.active and not force_unlocked:
		return
	for action in ACTIONS:
		if event.is_action_pressed(action):
			activate(String(ACTIONS[action]))
			get_viewport().set_input_as_handled()
			return


## Public (tests, HUD): returns true when the power fired.
func activate(id: String) -> bool:
	if not SPECS.has(id):
		return false
	var spec: Dictionary = SPECS[id]
	var reason: String = ""
	if not has_power(id):
		reason = "NOT FOUND YET"
	elif cooldown_left(id) > 0.0 or is_active(id):
		reason = "RECHARGING"
	elif resonance < float(spec["cost"]):
		reason = "NOT ENOUGH RESONANCE"
	elif (id == "armour" and is_active("colossus")) or (id == "colossus" and is_active("armour")):
		reason = "ONE BODY POWER AT A TIME"
	elif id == "colossus" and not _room_to_grow():
		reason = "NO ROOM TO GROW"
	if not reason.is_empty():
		power_denied.emit(id, reason)
		return false
	resonance -= float(spec["cost"])
	_regen_wait = REGEN_DELAY
	ready_at[id] = _now() + float(spec["cooldown"]) + float(spec["time"])
	active_left[id] = float(spec["time"])
	resonance_changed.emit(resonance, MAX_RESONANCE)
	match id:
		"shield":
			_start_shield()
		"armour":
			_set_avatar(&"armour_assemble", &"armour_idle", 1.0)
			_noise(200.0, 1.4)
		"colossus":
			_grow(true)
		"blaster":
			_set_avatar(&"reactor_charge", &"", 1.0)
			_noise(300.0, 1.6)  # the rising reactor tone: everyone near hears it coming
	power_used.emit(id)
	return true


func _physics_process(delta: float) -> void:
	if player == null:
		return
	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif resonance < MAX_RESONANCE:
		resonance = minf(resonance + REGEN_PER_S * delta, MAX_RESONANCE)
		resonance_changed.emit(resonance, MAX_RESONANCE)
	for id in active_left.keys():
		var left: float = float(active_left[id])
		if left <= 0.0:
			continue
		left -= delta
		active_left[id] = left
		if left <= 0.0:
			_expire(String(id))
	_update_body_power(delta)


func _expire(id: String) -> void:
	match id:
		"shield":
			_end_shield(false)
		"armour":
			_clear_avatar()
		"colossus":
			_grow(false)
		"blaster":
			_fire_beam()


func _update_body_power(delta: float) -> void:
	var loud: float = 320.0 if is_active("colossus") else (180.0 if is_active("armour") else 0.0)
	if _avatar != null and _avatar_root != null:
		var motor: Node = player.get("motor") as Node
		var f: int = int(motor.get("facing")) if motor != null else 1
		_avatar.set_facing(f)
		if is_active("armour") and not String(_avatar.animation).begins_with("armour_assemble"):
			var want: StringName = &"armour_walk" if absf(player.velocity.x) > 20.0 else &"armour_idle"
			if _avatar.animation != want:
				_avatar.play_anim(want)
	if loud <= 0.0:
		return
	if player.is_on_floor() and absf(player.velocity.x) > 20.0:
		_step_t -= delta
		if _step_t <= 0.0:
			_step_t = 0.4
			_noise(loud, 1.6, NoiseEvent.NoiseType.FOOTSTEP)
			if is_active("colossus"):
				get_tree().call_group(&"camera_rig", &"add_trauma", 0.12)


# --- Echo Shield ------------------------------------------------------------------

func _start_shield() -> void:
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = ManifestSprite.new()
	_bubble.use_parent_material = true
	_avatar_root.add_child(_bubble)
	_bubble.unit = UNIT
	_bubble.set_display_scale(float(_bubble.manifest.get("scale", 0.115)) * 1.0)
	_bubble.play_anim(&"shield_bubble")
	_bubble.set_anchor_position(Vector2(0.0, -16.0))  # centred on the body, not the feet
	_noise(200.0, 1.4)


func _end_shield(shattered: bool) -> void:
	active_left["shield"] = 0.0
	if _bubble != null and is_instance_valid(_bubble):
		_bubble.queue_free()
	_bubble = null
	if shattered and player != null and player.is_inside_tree():
		ManifestFx.spawn(player.get_parent(), UNIT, &"shield_shatter", player.global_position + Vector2(0.0, -6.0), 1, 0.4, 0.5)


## Player.intercept_hit asks first. Shield eats one hit; Iron Veil softens it.
func intercept_hit(hostile_hitbox: Area2D) -> bool:
	if hostile_hitbox == null:
		return false
	if is_active("shield"):
		var used: float = float(SPECS["shield"]["time"]) - float(active_left["shield"])
		if used <= SHIELD_PERFECT:
			_poise_hit(hostile_hitbox.get_parent(), 60.0)
		if hostile_hitbox is Projectile or hostile_hitbox is ManifestProjectile:
			hostile_hitbox.call_deferred("queue_free")
		_end_shield(true)
		if AudioManager != null:
			AudioManager.play_sfx(&"sfx_blade_clash", player.global_position, 1.4)
		return true
	if is_active("armour"):
		var dmg: int = int(hostile_hitbox.get("damage")) if hostile_hitbox.get("damage") != null else 1
		var health: HealthComponent = player.get_node_or_null("HealthComponent") as HealthComponent
		if health != null and dmg - 1 > 0:
			health.take_damage(dmg - 1, Vector2.ZERO, &"armour")
		if _avatar != null:
			_avatar.flash(0.08)
		if AudioManager != null:
			AudioManager.play_sfx(&"sfx_blade_clash", player.global_position, 0.8)
		return true
	return false


func _poise_hit(target: Node, amount: float) -> void:
	if target == null:
		return
	var pc: Node = target.get_node_or_null("PoiseComponent")
	if pc != null and pc.has_method("damage_poise"):
		pc.call("damage_poise", amount)


# --- Avatar (armour / giant / reactor art replaces the hero sprite) -----------------

func _set_avatar(first: StringName, then: StringName, scale_mult: float) -> void:
	_clear_avatar()
	_avatar = ManifestSprite.new()
	_avatar.use_parent_material = true
	_avatar_root.add_child(_avatar)
	_avatar.unit = UNIT
	_avatar.set_display_scale(float(_avatar.manifest.get("scale", 0.115)) * scale_mult)
	var cs: CollisionShape2D = player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var feet: float = 9.0
	if cs != null and cs.shape != null:
		feet = cs.position.y + cs.shape.get_rect().end.y * cs.scale.y
	_avatar.set_anchor_position(Vector2(0.0, feet))
	_avatar.play_anim(first, true)
	if then != &"":
		_avatar.animation_finished.connect(func() -> void:
			if _avatar != null and is_instance_valid(_avatar) and _avatar.animation == first:
				_avatar.play_anim(then), CONNECT_ONE_SHOT)
	var vis: CanvasItem = player.get_node_or_null("Visual") as CanvasItem
	if vis != null:
		vis.visible = false


func _clear_avatar() -> void:
	if _avatar != null and is_instance_valid(_avatar):
		_avatar.queue_free()
	_avatar = null
	var vis: CanvasItem = player.get_node_or_null("Visual") as CanvasItem if player != null else null
	if vis != null and not is_active("armour") and not is_active("colossus"):
		vis.visible = true


# --- Colossus -----------------------------------------------------------------------

func _giant_nodes() -> Array[Node2D]:
	var out: Array[Node2D] = []
	for path in ["CollisionShape2D", "HurtboxComponent", "HitboxComponent"]:
		var n: Node2D = player.get_node_or_null(path) as Node2D
		if n != null:
			out.append(n)
	return out


func _room_to_grow() -> bool:
	if player == null or not player.is_inside_tree():
		return true
	var cs: CollisionShape2D = player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if cs == null or cs.shape == null:
		return true
	var half: float = cs.shape.get_rect().size.y * 0.5
	var q := PhysicsShapeQueryParameters2D.new()
	q.shape = cs.shape
	q.collision_mask = 1
	q.transform = Transform2D(0.0, Vector2.ONE * GIANT_SCALE, 0.0,
			player.global_position + Vector2(0.0, -half * (GIANT_SCALE - 1.0) - 1.0))
	return player.get_world_2d().direct_space_state.intersect_shape(q, 1).is_empty()


func _grow(on: bool) -> void:
	var cs: CollisionShape2D = player.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var half: float = cs.shape.get_rect().size.y * 0.5 if cs != null and cs.shape != null else 9.0
	if on:
		_scaled = _giant_nodes()
		for n in _scaled:
			_base_scale[n] = n.scale
			_base_pos[n] = n.position
			n.scale = n.scale * GIANT_SCALE
			n.position = Vector2(n.position.x * GIANT_SCALE, n.position.y - half * (GIANT_SCALE - 1.0))
		_set_avatar(&"grow", &"giant", GIANT_SCALE)
		_noise(420.0, 2.4, NoiseEvent.NoiseType.IMPACT)
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.4)
	else:
		for n in _scaled:
			if is_instance_valid(n):
				n.scale = _base_scale.get(n, Vector2.ONE)
				n.position = _base_pos.get(n, Vector2.ZERO)
		_scaled.clear()
		_clear_avatar()
		if is_active("armour"):
			_set_avatar(&"armour_idle", &"", 1.0)


func _on_landed(_impact: float) -> void:
	if not is_active("colossus") or player == null:
		return
	if _avatar != null:
		_avatar.play_anim(&"giant_stomp", true)
		_avatar.animation_finished.connect(func() -> void:
			if _avatar != null and is_instance_valid(_avatar) and is_active("colossus"):
				_avatar.play_anim(&"giant"), CONNECT_ONE_SHOT)
	var info := DamageInfo.make(2, player, DamageInfo.Faction.PLAYER, Vector2(260.0, -160.0), &"colossus_stomp")
	Shockwave.strike(get_tree(), player.global_position, STOMP_RADIUS, info, player)
	ParticlesFactory.spawn_smash_impact(player.get_parent(), player.global_position + Vector2(0.0, 10.0))
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.35)
	_noise(360.0, 2.0, NoiseEvent.NoiseType.IMPACT)


# --- Arc Blaster --------------------------------------------------------------------

## Fires when the 0.6 s charge (SPECS.blaster.time) runs out. Public for tests.
func _fire_beam() -> int:
	_clear_avatar()
	if player == null or not player.is_inside_tree():
		return 0
	var motor: Node = player.get("motor") as Node
	var f: int = int(motor.get("facing")) if motor != null else 1
	var origin: Vector2 = player.global_position + Vector2(float(f) * 8.0, -6.0)
	var reach: float = BEAM_RANGE
	var q := PhysicsRayQueryParameters2D.create(origin, origin + Vector2(float(f) * BEAM_RANGE, 0.0), 1)
	var wall: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(q)
	if not wall.is_empty():
		reach = absf((wall["position"] as Vector2).x - origin.x)
	var hits: int = 0
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if not (e is Node2D) or not is_instance_valid(e):
			continue
		var d: Vector2 = (e as Node2D).global_position - origin
		if d.x * float(f) < 0.0 or absf(d.x) > reach + 16.0 or absf(d.y) > BEAM_HALF_H + 30.0:
			continue
		var hurt: HurtboxComponent = (e as Node).get_node_or_null("HurtboxComponent") as HurtboxComponent
		if hurt != null and hurt.receive_hit(_beam_hitbox):
			hits += 1
	_beam_fx(origin, f, reach)
	_noise(560.0, 3.0, NoiseEvent.NoiseType.COMBAT)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.3)
	return hits


func _beam_fx(origin: Vector2, f: int, reach: float) -> void:
	var fx := ManifestFx.spawn(player.get_parent(), UNIT, &"beam", origin + Vector2(float(f) * reach * 0.5, 0.0), f, 0.35)
	if fx != null and fx.get_child_count() > 0:
		var s: ManifestSprite = fx.get_child(0) as ManifestSprite
		var w: float = 1.0
		if s != null and s.sprite_frames != null:
			var tex: Texture2D = s.sprite_frames.get_frame_texture(s.animation, 0)
			w = float(tex.get_width()) * absf(s.scale.x) if tex != null else 1.0
		fx.scale = Vector2(reach / maxf(w, 1.0), 0.5)
	ManifestFx.spawn(player.get_parent(), UNIT, &"impact", origin + Vector2(float(f) * reach, 0.0), f, 0.3, 0.6)


func _noise(radius: float, loud: float, type: NoiseEvent.NoiseType = NoiseEvent.NoiseType.COMBAT) -> void:
	if NoiseBus != null and player != null:
		NoiseBus.emit_noise(NoiseEvent.make(player.global_position, radius, loud, type, player))
