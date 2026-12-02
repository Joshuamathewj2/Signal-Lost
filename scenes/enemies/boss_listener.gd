class_name BossListener
extends CharacterBody2D

## BossListener: THE LAST LISTENER (v4 Chapter III finale, docs/v4/V4_OVERDRIVE.md §2).
## The thing the Cathedral was built to contain; the Curator was only its keeper.
## Art: data/manifests/boss_listener.json (Google Flow sheet). 44 HP, 320 poise,
## three phases split at 66 % / 33 % health:
##   I   SOMETHING HEARD YOU  talon slam (+ shockwave), sound blade along the floor
##                            (jump it), scream ring
##   II  THE WORLD IS LYING   + Dead Air (pulses jam within 300 px for 5 s, red ring),
##                            bell rain, the Unheard Execution: a white tether snaps
##                            taut, then a SILENT glide across the arena (jump it)
##   III YOU ARE THE SIGNAL   False Death on entry: it shatters, then reforms behind
##                            you after 2 s - or at once if you pulse. Faster tells,
##                            twin sound blades (one from each wall), 5 bells.
## Always on: Punishment Echo - a Normal / Scream pulse is answered 0.8 s later by a
## red ring erupting where you pulsed (Whispers are ignored). Pulse, then move.
## Every attack has a >= 0.45 s red wind-up (tether / ring for the unseen ones).
## Poise break: 2.2 s stagger, hits taken then deal double damage.

signal phase_changed(new_phase: int)
signal boss_defeated
signal echo_punished(pos: Vector2)

enum Action { INTRO, IDLE, TELEGRAPH, ACTIVE, RECOVER, STAGGERED, TRANSITION, FALSE_DEATH, DEAD }

const UNIT: String = "boss_listener"
const GRAVITY: float = 1800.0
const PROJECTILE_SCENE: PackedScene = preload("res://scenes/enemies/manifest_projectile.tscn")
const DEAD_AIR_RADIUS: float = 300.0
const DEAD_AIR_TIME: float = 5.0
const ECHO_DELAY: float = 0.8
const ECHO_COOLDOWN: float = 1.2
const ECHO_MIN_NOISE_RADIUS: float = 100.0  ## Whisper noise (43 px) is beneath its notice
const FALSE_DEATH_TIME: float = 2.0
const STAGGER_TIME: float = 2.2
const BLADE_SPAWN: float = 56.0  ## px in front of the body: clear of our own hurtbox
const RED: Color = Color(0.878, 0.0, 0.0, 1.0)

@export var max_health: int = 44
@export var max_poise: float = 320.0
@export var intro_time: float = 2.2

@onready var health_comp: HealthComponent = $HealthComponent
@onready var poise_comp: PoiseComponent = $PoiseComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: VillainHitbox = $Hitbox
@onready var visual: Node2D = $Visual

var sprite: ManifestSprite = null
var phase: int = 1
var action: Action = Action.INTRO
var timer: float = 0.0
var cooldown: float = 0.8
var facing: int = -1
var attack: Dictionary = {}
## Read by PulseCharger while in group `jammers` (Dead Air).
var jam_radius: float = 0.0
var dead_air_left: float = 0.0
## Attack names started (tests).
var history: Array[String] = []

var _hit_done: bool = false
var _last_attack: String = ""
var _echo_ready_at: float = 0.0
var _overlay: ListenerOverlay = null

## name -> spec. phase = first phase it appears in.
var ATTACKS: Dictionary = {
	"talon_slam": {"phase": 1, "anim_tell": "windup", "anim": "slam", "telegraph": 0.80, "active": 0.20,
		"recovery": 0.75, "range": 115.0, "reach": 100.0, "damage": 2, "poise": 60.0, "knockback": 360.0,
		"radius": 140.0, "weight": 3},
	"sound_blade": {"phase": 1, "anim_tell": "listen", "anim": "sweep", "telegraph": 0.60, "active": 0.25,
		"recovery": 0.65, "range": 760.0, "min_range": 110.0, "damage": 1, "poise": 30.0, "knockback": 240.0,
		"speed": 430.0, "weight": 3},
	"scream": {"phase": 1, "anim_tell": "listen", "anim": "scream", "telegraph": 0.70, "active": 0.30,
		"recovery": 0.80, "range": 210.0, "damage": 1, "poise": 45.0, "knockback": 380.0, "radius": 200.0,
		"weight": 2},
	"dead_air": {"phase": 2, "anim_tell": "listen", "anim": "enraged", "telegraph": 0.60, "active": 0.20,
		"recovery": 0.40, "range": 900.0, "weight": 1},
	"bell_rain": {"phase": 2, "anim_tell": "listen", "anim": "scream", "telegraph": 0.55, "active": 0.40,
		"recovery": 0.70, "range": 900.0, "count": 3, "spacing": 52.0, "damage": 1, "poise": 25.0, "weight": 2},
	"execution": {"phase": 2, "anim_tell": "listen", "anim": "dash", "telegraph": 0.95, "active": 0.80,
		"recovery": 0.80, "range": 900.0, "min_range": 150.0, "reach": 42.0, "damage": 2, "poise": 50.0,
		"knockback": 380.0, "speed": 780.0, "weight": 2, "silent": true},
}


## Self-lit layer for the tells that have no sprite: the execution tether, the
## Dead Air ring and the reforming red mote of the False Death.
class ListenerOverlay:
	extends Node2D
	var boss: BossListener = null

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if boss == null:
			return
		if boss.dead_air_left > 0.0:
			var k: float = clampf(boss.dead_air_left / DEAD_AIR_TIME, 0.0, 1.0)
			draw_arc(Vector2(0.0, -40.0), DEAD_AIR_RADIUS * (0.85 + 0.15 * k), 0.0, TAU, 96, Color(RED, 0.55), 2.0)
		if boss.action == Action.TELEGRAPH and String(boss.attack.get("name", "")) == "execution":
			var p: Node2D = boss._player()
			if p != null:
				var taut: bool = boss.timer < 0.25
				var to: Vector2 = to_local(p.global_position + Vector2(0.0, -12.0))
				draw_line(Vector2(0.0, -50.0), to, RED if taut else Color(1, 1, 1, 0.85), 3.0 if taut else 1.0)
		if boss.action == Action.FALSE_DEATH:
			var p2: Node2D = boss._player()
			if p2 != null:
				var t: float = 1.0 - clampf(boss.timer / FALSE_DEATH_TIME, 0.0, 1.0)
				var mote: Vector2 = Vector2(0.0, -30.0).lerp(to_local(boss.reform_point()), t)
				draw_circle(mote, 4.0, RED)


func _ready() -> void:
	add_to_group(&"enemies")
	add_to_group(&"boss")
	if EnemyRegistry != null:
		EnemyRegistry.register_enemy(self)
	collision_layer = 8
	collision_mask = 3

	health_comp.max_health = max_health
	health_comp.current_health = max_health
	health_comp.invulnerability_duration = 0.0
	health_comp.health_changed.connect(_on_health_changed)
	health_comp.died.connect(_on_died)
	health_comp.damaged.connect(_on_damaged)
	poise_comp.max_poise = max_poise
	poise_comp.current_poise = max_poise
	poise_comp.staggered.connect(_on_staggered)

	sprite = ManifestSprite.new()
	visual.add_child(sprite)
	sprite.unit = UNIT
	var cs: CollisionShape2D = $CollisionShape2D
	sprite.set_anchor_position(Vector2(0.0, cs.position.y + cs.shape.get_rect().end.y))
	sprite.set_facing(facing)
	sprite.play_anim(&"listen")

	_overlay = ListenerOverlay.new()
	_overlay.boss = self
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	_overlay.material = mat
	_overlay.z_index = 6
	add_child(_overlay)

	if NoiseBus != null:
		NoiseBus.noise_emitted.connect(_on_bus_noise)
	timer = intro_time


func _exit_tree() -> void:
	_set_dead_air(false)
	if NoiseBus != null and NoiseBus.noise_emitted.is_connected(_on_bus_noise):
		NoiseBus.noise_emitted.disconnect(_on_bus_noise)


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


func _physics_process(delta: float) -> void:
	if action == Action.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		return
	timer -= delta
	if dead_air_left > 0.0:
		dead_air_left -= delta
		if dead_air_left <= 0.0:
			_set_dead_air(false)
	var p: Node2D = _player()

	match action:
		Action.INTRO:
			velocity.x = 0.0
			if timer <= 0.0:
				_roar()
				_enter_idle(0.6)
		Action.IDLE:
			_idle_move(p)
			cooldown -= delta
			if cooldown <= 0.0 and p != null:
				_choose_attack(p)
		Action.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if p != null and String(attack.get("name", "")) != "execution":
				_face_toward(p.global_position.x)
			if timer <= 0.0:
				_begin_active(p)
		Action.ACTIVE:
			_update_active()
			if timer <= 0.0:
				_begin_recover()
		Action.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if timer <= 0.0:
				_enter_idle(_cooldown_for_phase())
		Action.STAGGERED, Action.TRANSITION:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if timer <= 0.0:
				hurtbox.is_invulnerable = false
				sprite.play_anim(&"enraged" if phase == 3 else &"idle")
				_enter_idle(0.5)
		Action.FALSE_DEATH:
			velocity.x = 0.0
			if timer <= 0.0:
				_reform()

	_apply_gravity(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)


func _cooldown_for_phase() -> float:
	return [0.0, 0.95, 0.75, 0.45][phase]


func _tell_mult() -> float:
	return 0.8 if phase == 3 else 1.0


func _enter_idle(cd: float) -> void:
	action = Action.IDLE
	cooldown = cd
	attack = {}


func _face_toward(x: float) -> void:
	var f: int = 1 if x >= global_position.x else -1
	if f != facing:
		facing = f
		sprite.set_facing(facing)


func _idle_move(p: Node2D) -> void:
	if p == null:
		velocity.x = 0.0
		return
	_face_toward(p.global_position.x)
	var dist: float = absf(p.global_position.x - global_position.x)
	var spd: float = [0.0, 60.0, 80.0, 110.0][phase]
	velocity.x = float(facing) * spd if dist > 100.0 else 0.0
	var rest: StringName = &"enraged" if phase == 3 else &"idle"
	var want: StringName = &"walk" if absf(velocity.x) > 1.0 else rest
	if sprite.animation != want:
		sprite.play_anim(want)


func _choose_attack(p: Node2D) -> void:
	var dist: float = absf(p.global_position.x - global_position.x)
	var pool: Array[String] = []
	var total: float = 0.0
	for n in ATTACKS:
		var a: Dictionary = ATTACKS[n]
		if int(a["phase"]) > phase or n == _last_attack:
			continue
		if n == "dead_air" and dead_air_left > 0.0:
			continue
		if dist > float(a["range"]) or dist < float(a.get("min_range", 0.0)):
			continue
		pool.append(n)
		total += float(a["weight"])
	if pool.is_empty():
		return
	var roll: float = randf() * total
	var pick: String = pool[0]
	for n in pool:
		roll -= float(ATTACKS[n]["weight"])
		if roll <= 0.0:
			pick = n
			break
	start_attack(pick)


## Public so tests can force a specific move.
func start_attack(attack_name: String, telegraph_override: float = -1.0) -> void:
	attack = ATTACKS[attack_name].duplicate()
	attack["name"] = attack_name
	_last_attack = attack_name
	history.append(attack_name)
	_hit_done = false
	action = Action.TELEGRAPH
	timer = (float(attack["telegraph"]) if telegraph_override < 0.0 else telegraph_override) * _tell_mult()
	sprite.play_anim(StringName(str(attack["anim_tell"])), true)
	sprite.force_tint("warning", timer)
	if NoiseBus != null and not bool(attack.get("silent", false)):
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 260.0, 1.4, NoiseEvent.NoiseType.ENEMY, self))


func _begin_active(p: Node2D) -> void:
	action = Action.ACTIVE
	timer = float(attack["active"])
	sprite.play_anim(StringName(str(attack["anim"])), true)
	hitbox.configure(attack)
	_mark_clash_window(timer)
	match String(attack["name"]):
		"talon_slam":
			_strike(float(attack["reach"]), false)
			_shockwave(float(attack["radius"]), true)
		"sound_blade":
			# Projectiles collide with enemy bodies / hurtboxes too: spawn clear
			# of our own (r 30) and let the wall-side twin die before it reaches us.
			_fire_blade(global_position.x + float(facing) * BLADE_SPAWN, facing, 3.2)
			if phase == 3:
				var r: Rect2 = _arena_rect()
				var far_x: float = r.end.x - 20.0 if facing < 0 else r.position.x + 20.0
				get_tree().create_timer(0.35).timeout.connect(func() -> void:
					if is_instance_valid(self) and action != Action.DEAD:
						var run: float = absf(global_position.x - far_x) - BLADE_SPAWN
						_fire_blade(far_x, -facing, maxf(run, 0.0) / float(ATTACKS["sound_blade"]["speed"])))
		"scream":
			ManifestFx.spawn(get_parent(), UNIT, &"scream_ring", global_position + Vector2(0.0, -50.0), facing, 0.6, 1.6)
			_shockwave(float(attack["radius"]), false)
		"dead_air":
			_set_dead_air(true)
			_prompt("DEAD AIR - YOUR PULSES DIE NEAR IT")
		"bell_rain":
			_drop_bells(p)
		"execution":
			velocity.x = float(facing) * float(attack["speed"])
			ManifestFx.spawn(get_parent(), UNIT, &"sound_blade", global_position + Vector2(0.0, -40.0), facing, 0.4)
	if not bool(attack.get("silent", false)):
		_swing_sfx()


func _update_active() -> void:
	if String(attack.get("name", "")) == "execution":
		velocity.x = float(facing) * float(attack["speed"])
		if not _hit_done:
			_strike(float(attack["reach"]), true)
		if is_on_wall():
			timer = 0.0
			get_tree().call_group(&"camera_rig", &"add_trauma", 0.4)


func _begin_recover() -> void:
	action = Action.RECOVER
	timer = float(attack.get("recovery", 0.6))
	velocity.x *= 0.2


## Frontal (or both-sided) melee check against the hero.
func _strike(reach: float, both_sides: bool) -> bool:
	var p: Node2D = _player()
	if p == null or _hit_done:
		return false
	var d: Vector2 = p.global_position - global_position
	if absf(d.x) > reach or absf(d.y) > 90.0:
		return false
	if not both_sides and d.x * float(facing) < -16.0:
		return false
	_hit_done = true
	_deliver(p)
	return true


func _deliver(p: Node2D) -> void:
	var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.receive_hit(hitbox)


## grounded_only: the talon slam's floor wave can be jumped; the scream cannot.
func _shockwave(radius: float, grounded_only: bool) -> void:
	var origin: Vector2 = global_position
	if grounded_only:
		ParticlesFactory.spawn_smash_impact(get_parent(), origin + Vector2(0.0, 40.0))
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.5)
	var p: Node2D = _player()
	if p != null and not _hit_done and p.global_position.distance_to(origin) <= radius:
		if not grounded_only or not (p is CharacterBody2D) or (p as CharacterBody2D).is_on_floor():
			_hit_done = true
			_deliver(p)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(origin, 600.0, 3.0, NoiseEvent.NoiseType.IMPACT, self))


func _fire_blade(x: float, dir: int, life: float) -> void:
	if life <= 0.05:
		return
	var s: ManifestProjectile = PROJECTILE_SCENE.instantiate() as ManifestProjectile
	s.unit = UNIT
	s.anim = &"sound_blade"
	s.sprite_scale = 0.16
	s.direction = Vector2(float(dir), 0.0)
	s.speed = float(attack.get("speed", 430.0))
	s.damage = int(attack.get("damage", 1))
	s.poise_damage = float(attack.get("poise", 30.0))
	s.lifetime = life
	s.source_turret = self
	s.position = Vector2(x, EnemyBase.feet_y(self) - 12.0)
	get_parent().add_child(s)


func _drop_bells(p: Node2D) -> void:
	if p == null:
		return
	var n: int = 5 if phase == 3 else int(attack["count"])
	for i in n:
		var off: float = (float(i) - float(n - 1) * 0.5) * float(attack["spacing"])
		var b: ManifestProjectile = PROJECTILE_SCENE.instantiate() as ManifestProjectile
		b.unit = UNIT
		b.anim = &"bell"
		b.sprite_scale = 0.12
		b.direction = Vector2.DOWN
		b.speed = 280.0 + 30.0 * float(i % 2)
		b.damage = int(attack.get("damage", 1))
		b.poise_damage = float(attack.get("poise", 25.0))
		b.lifetime = 2.4
		b.source_turret = self
		b.position = Vector2(p.global_position.x + off, p.global_position.y - 240.0 - 26.0 * float(i % 2))
		get_parent().add_child(b)
	_toll(420.0)


func _set_dead_air(on: bool) -> void:
	if on:
		jam_radius = DEAD_AIR_RADIUS
		dead_air_left = DEAD_AIR_TIME
		add_to_group(&"jammers")
	else:
		jam_radius = 0.0
		dead_air_left = 0.0
		if is_in_group(&"jammers"):
			remove_from_group(&"jammers")


func is_jamming() -> bool:
	return is_in_group(&"jammers")


# --- Punishment Echo + False Death (hero pulses) ----------------------------------

func _on_bus_noise(event: NoiseEvent) -> void:
	if action == Action.DEAD or action == Action.INTRO or event == null or event.type != NoiseEvent.NoiseType.PULSE:
		return
	if event.source == null or not is_instance_valid(event.source) or not event.source.is_in_group(&"player"):
		return
	if event.radius < ECHO_MIN_NOISE_RADIUS:
		return
	if action == Action.FALSE_DEATH:
		timer = minf(timer, 0.05)  # any loud pulse calls it back at once
		return
	punish_echo(EnemyBase.feet_y(event.source as Node2D), event.position.x)


## Public for tests: answers a pulse at (x, floor_y) with a delayed red ring.
func punish_echo(floor_y: float, x: float) -> bool:
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if now < _echo_ready_at or not is_inside_tree():
		return false
	_echo_ready_at = now + ECHO_COOLDOWN
	var h: BossHazard = BossHazard.pillar(get_parent(), Vector2(x, floor_y), ECHO_DELAY * _tell_mult(), self, UNIT, &"", &"scream_ring")
	h.width = 34.0
	h.height = 70.0
	echo_punished.emit(Vector2(x, floor_y))
	return true


## Where the False Death reforms: behind the hero, inside the arena.
func reform_point() -> Vector2:
	var p: Node2D = _player()
	if p == null:
		return global_position
	var r: Rect2 = _arena_rect()
	var x: float = clampf(p.global_position.x - float(EnemyBase.hero_facing(p)) * 90.0, r.position.x + 40.0, r.end.x - 40.0)
	return Vector2(x, global_position.y)


func _reform() -> void:
	global_position = reform_point()
	velocity = Vector2.ZERO
	modulate.a = 1.0
	hurtbox.is_invulnerable = false
	var p: Node2D = _player()
	if p != null:
		_face_toward(p.global_position.x)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.6)
	start_attack("talon_slam", 0.6)


# --- Damage / phases ------------------------------------------------------------

func intercept_hit(hitbox_area: Area2D) -> bool:
	if action == Action.STAGGERED and hitbox_area != null and hitbox_area.get_parent() != null \
			and hitbox_area.get_parent().is_in_group(&"player"):
		var base: int = int(hitbox_area.get("damage")) if hitbox_area.get("damage") != null else 1
		health_comp.take_damage(base * 2, Vector2.ZERO, &"punish")
		ParticlesFactory.spawn_sprite_hit_spark(get_parent(), global_position + Vector2(0.0, -50.0))
		HitStop.freeze(get_tree(), 0.08)
		return true
	return false


func apply_impulse(v: Vector2, _lock: float = 0.0) -> void:
	if action == Action.IDLE or action == Action.RECOVER:
		velocity.x += v.x * 0.1


func _on_damaged(_amount: int, _kb: Vector2) -> void:
	sprite.flash(0.08)


func _on_health_changed(cur: int, max_hp: int) -> void:
	if action == Action.DEAD or cur <= 0:
		return
	var ratio: float = float(cur) / float(max_hp)
	if phase == 1 and ratio <= 0.66:
		_enter_phase(2)
	elif phase == 2 and ratio <= 0.33:
		_enter_phase(3)


func _enter_phase(n: int) -> void:
	phase = n
	phase_changed.emit(n)
	velocity.x = 0.0
	hurtbox.is_invulnerable = true
	poise_comp.reset_poise()
	_set_dead_air(false)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.7)
	var p: Node2D = _player()
	if p != null and "velocity" in p and p.global_position.distance_to(global_position) < 170.0:
		p.set("velocity", Vector2(signf(p.global_position.x - global_position.x) * 320.0, -220.0))
	if n == 2:
		action = Action.TRANSITION
		timer = 1.4
		sprite.play_anim(&"transition", true)
		ManifestFx.spawn(get_parent(), UNIT, &"scream_ring", global_position + Vector2(0.0, -50.0), facing, 0.7, 2.0)
		_prompt("THE WORLD IS LYING")
	else:
		# False Death: it shatters and the arena goes quiet. Do not pulse.
		action = Action.FALSE_DEATH
		timer = FALSE_DEATH_TIME
		sprite.play_anim(&"defeat", true)
		create_tween().tween_property(self, "modulate:a", 0.12, 0.6)
		_prompt("IT IS NOT DEAD. DO NOT PULSE.")


func _on_staggered(_duration: float) -> void:
	if action == Action.DEAD or action == Action.TRANSITION or action == Action.FALSE_DEATH:
		return
	action = Action.STAGGERED
	timer = STAGGER_TIME
	velocity.x = 0.0
	sprite.play_anim(&"stagger", true)
	HitStop.freeze(get_tree(), 0.12)


func _on_died(_cause: StringName) -> void:
	if action == Action.DEAD:
		return
	action = Action.DEAD
	_set_dead_air(false)
	collision_layer = 0
	hurtbox.monitorable = false
	hurtbox.monitoring = false
	modulate.a = 1.0
	sprite.play_anim(&"defeat", true)
	get_tree().call_group(&"camera_rig", &"add_trauma", 1.0)
	HitStop.freeze(get_tree(), 0.3)
	for i in 6:
		ParticlesFactory.spawn_blood_splat(get_parent(), global_position + Vector2(randf_range(-30.0, 30.0), randf_range(-80.0, 0.0)))
	boss_defeated.emit()
	var t := create_tween()
	t.tween_interval(2.4)
	t.tween_property(self, "modulate:a", 0.0, 1.2)
	t.tween_callback(queue_free)


# --- Helpers -----------------------------------------------------------------------

func _arena_rect() -> Rect2:
	var lr: Node = get_tree().get_first_node_in_group(&"level_root")
	if lr != null and lr.has_method("get_room_bounds"):
		var r: Rect2i = lr.call("get_room_bounds")
		return Rect2(r.position + Vector2i(32, 0), r.size - Vector2i(64, 0))
	return Rect2(global_position.x - 600.0, 0.0, 1200.0, 700.0)


func _mark_clash_window(duration: float) -> void:
	set_meta(&"attack_live_until", float(Time.get_ticks_msec()) / 1000.0 + duration)


func _swing_sfx() -> void:
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_naginata_thrust", global_position, 0.5)


func _toll(radius: float) -> void:
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 0.4)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, radius, 2.0, NoiseEvent.NoiseType.ENEMY, self))


func _roar() -> void:
	sprite.play_anim(&"idle")
	ManifestFx.spawn(get_parent(), UNIT, &"scream_ring", global_position + Vector2(0.0, -50.0), facing, 0.8, 2.2)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.8)
	_prompt("THE CURATOR WAS ONLY ITS KEEPER")
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 800.0, 3.0, NoiseEvent.NoiseType.ENEMY, self))


func _prompt(text: String) -> void:
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud != null and hud.has_method("show_tutorial_prompt"):
		hud.call("show_tutorial_prompt", text)
