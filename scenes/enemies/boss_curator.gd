class_name BossCurator
extends CharacterBody2D

## BossCurator: THE CURATOR, Keeper of the Last Echo (Chapter III finale).
## docs/v3/V3_ENEMIES_AI.md §5. 30 HP, 300 poise, three phases split at 66 % / 33 %:
##   I   REFLECTION       Toll, Chord, Echo Choir (2 echo decoys: sonar or a blade shatters them)
##   II  DEAD AIR         joins group `jammers` (jam_radius 2000): pulses fail arena-wide.
##                        Only the red eye shows; the outline flashes red every footstep (0.45 s).
##                        Silent Lunge (eye flare + ring), Bell Rain (3 bells, red floor markers 0.9 s), Toll
##   III BORROWED RHYTHM  jam ends. Records the hero's attack / heavy / dash inputs (NoiseBus tags)
##                        and replays the last 4: light -> low slash wave, heavy -> tall wave,
##                        dash -> it dashes. Glyphs ◇ ◆ » show the sequence for 1.0 s first,
##                        then it plays at the hero's own timing (gaps clamped 0.25-0.6 s).
## Every attack has a >= 0.55 s red wind-up. A poise break staggers it for 2.2 s and hits taken
## then deal double damage. Each phase change: 1.4 s invulnerable + a shove.
## Groups enemies + boss; signals boss_defeated / phase_changed hook it into the boss bar.

signal phase_changed(new_phase: int)
signal boss_defeated
signal echoes_spawned(echoes: Array)
signal rhythm_started(sequence: Array)

enum Action { INTRO, IDLE, TELEGRAPH, ACTIVE, RECOVER, REPLAY, STAGGERED, TRANSITION, DEAD }

const BOSS_ID: String = "curator"
const GRAVITY: float = 1800.0
const JAM_RADIUS: float = 2000.0
const STAGGER_TIME: float = 2.2
const PHASE_INVULN: float = 1.4
const STEP_INTERVAL: float = 0.45
const RHYTHM_LEN: int = 4
const RHYTHM_TELL: float = 1.0
const RHYTHM_GAP_MIN: float = 0.25
const RHYTHM_GAP_MAX: float = 0.6
const ECHO_SPREAD: float = 140.0
const REPLAY_DASH_TIME: float = 0.3
## Hero noise tag -> rhythm input.
const RHYTHM_TAGS: Dictionary = {&"attack": "light", &"heavy": "heavy", &"dash": "dash"}
const GLYPHS: Dictionary = {"light": "◇", "heavy": "◆", "dash": "»"}

@export var max_health: int = 30
@export var max_poise: float = 300.0
@export var intro_time: float = 1.4

@onready var health_comp: HealthComponent = $HealthComponent
@onready var poise_comp: PoiseComponent = $PoiseComponent
@onready var hurtbox: HurtboxComponent = $HurtboxComponent
@onready var hitbox: VillainHitbox = $Hitbox
@onready var visual: BossCuratorVisual = $Visual

var phase: int = 1
var action: Action = Action.INTRO
var timer: float = 0.0
var cooldown: float = 0.8
var facing: int = -1
var attack: Dictionary = {}
## Read by PulseCharger while in group `jammers` (phase II only).
var jam_radius: float = 0.0
## Last RHYTHM_LEN hero inputs: [{ "kind": "light"|"heavy"|"dash", "time": float }]
var rhythm_log: Array[Dictionary] = []
var echoes: Array[CuratorEcho] = []
var history: Array[String] = []

var _hits_done: int = 0
var _hit_done: bool = false
var _last_attack: String = ""
var _echo_round: int = 0
var _step_timer: float = 0.0
var _replay_queue: Array[Dictionary] = []
var _replay_dash_left: float = 0.0

## name -> spec. phases = where it can be picked. Times are telegraph / active / recovery (s).
var ATTACKS: Dictionary = {
	"toll": {"phases": [1, 2, 3], "pose_tell": "toll_raise", "pose": "toll_slam", "telegraph": 0.80, "active": 0.20,
		"recovery": 0.80, "range": 110.0, "reach": 72.0, "damage": 2, "poise": 50.0, "knockback": 300.0,
		"radius": 130.0, "weight": 3},
	"chord": {"phases": [1, 3], "pose_tell": "toll_raise", "pose": "chord", "telegraph": 0.60, "active": 0.30,
		"recovery": 0.70, "range": 100.0, "reach": 92.0, "hits": 2, "damage": 1, "poise": 25.0, "knockback": 220.0,
		"weight": 3},
	"echo_choir": {"phases": [1], "pose_tell": "dash", "pose": "dash", "telegraph": 0.90, "active": 1.00,
		"recovery": 0.80, "range": 900.0, "min_range": 90.0, "reach": 30.0, "speed": 420.0, "damage": 2,
		"poise": 40.0, "knockback": 280.0, "weight": 3},
	"silent_lunge": {"phases": [2, 3], "pose_tell": "idle", "pose": "dash", "telegraph": 0.55, "active": 0.30,
		"recovery": 0.70, "range": 320.0, "min_range": 50.0, "reach": 30.0, "speed": 620.0, "damage": 2,
		"poise": 40.0, "knockback": 300.0, "silent": true, "weight": 3},
	"bell_rain": {"phases": [2], "pose_tell": "toll_raise", "pose": "toll_slam", "telegraph": 0.60, "active": 0.0,
		"recovery": 0.80, "range": 900.0, "count": 3, "spacing": 64.0, "marker": 0.9, "weight": 2},
	"rhythm_replay": {"phases": [3], "pose_tell": "toll_raise", "pose": "chord", "telegraph": RHYTHM_TELL,
		"active": 0.0, "recovery": 0.80, "range": 900.0, "speed": 520.0, "reach": 30.0, "damage": 1,
		"poise": 30.0, "knockback": 240.0, "weight": 4},
}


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

	visual.set_facing(facing)
	visual.telegraph(intro_time)
	timer = intro_time
	if NoiseBus != null:
		NoiseBus.noise_emitted.connect(_on_bus_noise)


func _exit_tree() -> void:
	_clear_echoes()


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


func _physics_process(delta: float) -> void:
	if action == Action.DEAD:
		velocity.x = move_toward(velocity.x, 0.0, 900.0 * delta)
		_apply_gravity(delta)
		move_and_slide()
		return
	timer -= delta
	var p: Node2D = _player()

	match action:
		Action.INTRO:
			velocity.x = 0.0
			if timer <= 0.0:
				_toll_sound(700.0)
				_enter_idle(0.6)
		Action.IDLE:
			_idle_move(p, delta)
			cooldown -= delta
			if cooldown <= 0.0 and p != null:
				_choose_attack(p)
		Action.TELEGRAPH:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if p != null and not _is_dash(attack):
				_face_toward(p.global_position.x)
			if timer <= 0.0:
				_begin_active(p)
		Action.ACTIVE:
			_update_active()
			if timer <= 0.0:
				_begin_recover()
		Action.REPLAY:
			_update_replay(p, delta)
		Action.RECOVER:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if timer <= 0.0:
				_enter_idle(_cooldown_for_phase())
		Action.STAGGERED, Action.TRANSITION:
			velocity.x = move_toward(velocity.x, 0.0, 1600.0 * delta)
			if timer <= 0.0:
				hurtbox.is_invulnerable = false
				visual.set_pose(&"idle")
				_enter_idle(0.5)

	_footsteps(delta)
	_apply_gravity(delta)
	move_and_slide()


func _apply_gravity(delta: float) -> void:
	if not is_on_floor():
		velocity.y = minf(velocity.y + GRAVITY * delta, 900.0)


func _cooldown_for_phase() -> float:
	return [0.0, 0.9, 0.75, 0.6][phase]


func _enter_idle(cd: float) -> void:
	action = Action.IDLE
	cooldown = cd
	attack = {}
	visual.set_pose(&"idle")


func _face_toward(x: float) -> void:
	var f: int = 1 if x >= global_position.x else -1
	if f != facing:
		facing = f
		visual.set_facing(facing)


func _is_dash(a: Dictionary) -> bool:
	return ["echo_choir", "silent_lunge"].has(String(a.get("name", "")))


func _idle_move(p: Node2D, _delta: float) -> void:
	if p == null:
		velocity.x = 0.0
		return
	_face_toward(p.global_position.x)
	var dist: float = absf(p.global_position.x - global_position.x)
	var spd: float = [0.0, 60.0, 80.0, 95.0][phase]
	velocity.x = float(facing) * spd if dist > 80.0 else 0.0
	visual.set_pose(&"walk" if absf(velocity.x) > 1.0 else &"idle")


## Dead Air: the outline flashes red on every footstep.
func _footsteps(delta: float) -> void:
	if absf(velocity.x) < 1.0 or not is_on_floor():
		_step_timer = 0.0
		return
	_step_timer += delta
	if _step_timer >= STEP_INTERVAL:
		_step_timer -= STEP_INTERVAL
		visual.step_flash()
		if NoiseBus != null:
			NoiseBus.emit_noise(NoiseEvent.make(global_position, 140.0, 0.8, NoiseEvent.NoiseType.ENEMY, self))


func _choose_attack(p: Node2D) -> void:
	var dist: float = absf(p.global_position.x - global_position.x)
	var pool: Array[String] = []
	var total: float = 0.0
	for n in ATTACKS:
		var a: Dictionary = ATTACKS[n]
		if not (a["phases"] as Array).has(phase) or n == _last_attack:
			continue
		if dist > float(a["range"]) or dist < float(a.get("min_range", 0.0)):
			continue
		if n == "rhythm_replay" and rhythm_log.is_empty():
			continue
		pool.append(n)
		total += float(a["weight"])
	if pool.is_empty():
		return  # keep walking in until something is in range
	var roll: float = randf() * total
	var pick: String = pool[0]
	for n in pool:
		roll -= float(ATTACKS[n]["weight"])
		if roll <= 0.0:
			pick = n
			break
	start_attack(pick)


## Public so tests can force a specific move.
func start_attack(attack_name: String) -> void:
	attack = ATTACKS[attack_name].duplicate()
	attack["name"] = attack_name
	_last_attack = attack_name
	history.append(attack_name)
	_hit_done = false
	_hits_done = 0
	action = Action.TELEGRAPH
	timer = float(attack["telegraph"])
	velocity.x = 0.0
	visual.set_pose(StringName(str(attack["pose_tell"])))
	visual.telegraph(timer)
	var p: Node2D = _player()
	if p != null:
		_face_toward(p.global_position.x)
	match attack_name:
		"silent_lunge":
			visual.eye_flare(timer)
		"echo_choir":
			_split_into_echoes()
		"rhythm_replay":
			_prepare_replay()
	if NoiseBus != null and not bool(attack.get("silent", false)):
		NoiseBus.emit_noise(NoiseEvent.make(global_position, 260.0, 1.4, NoiseEvent.NoiseType.ENEMY, self))


func _begin_active(p: Node2D) -> void:
	action = Action.ACTIVE
	timer = float(attack["active"])
	visual.set_pose(StringName(str(attack["pose"])))
	hitbox.configure(attack)
	_mark_clash_window(timer)
	match String(attack["name"]):
		"toll":
			_strike(float(attack["reach"]), false)
			_shockwave(float(attack["radius"]))
		"chord":
			_chord_hit()
		"echo_choir", "silent_lunge":
			velocity.x = float(facing) * float(attack["speed"])
		"bell_rain":
			_drop_bells(p)
		"rhythm_replay":
			action = Action.REPLAY
			timer = 0.0
			return
	_swing_sfx()


func _update_active() -> void:
	match String(attack.get("name", "")):
		"chord":
			var hits: int = int(attack.get("hits", 2))
			var active_len: float = float(attack["active"])
			var due: int = int(floor((active_len - timer) / maxf(active_len / float(hits), 0.01))) + 1
			if _hits_done < mini(due, hits):
				_chord_hit()
		"echo_choir", "silent_lunge":
			velocity.x = float(facing) * float(attack["speed"])
			if not _hit_done:
				_strike(float(attack["reach"]), true)
			if is_on_wall():
				timer = 0.0


func _begin_recover() -> void:
	action = Action.RECOVER
	timer = float(attack.get("recovery", 0.6))
	velocity.x *= 0.2
	visual.set_pose(&"idle")


## Frontal (or both-sided) melee check against the hero.
func _strike(reach: float, both_sides: bool) -> bool:
	var p: Node2D = _player()
	if p == null or _hit_done:
		return false
	var d: Vector2 = p.global_position - global_position
	if absf(d.x) > reach or absf(d.y) > 72.0:
		return false
	if not both_sides and d.x * float(facing) < -12.0:
		return false
	_hit_done = true
	var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
	if hurt != null:
		hurt.receive_hit(hitbox)
	return true


## Chord: each of its 2 hits checks the 92 px sweep on its own.
func _chord_hit() -> void:
	_hits_done += 1
	_hit_done = false
	_strike(float(attack["reach"]), false)
	_swing_sfx()


func _shockwave(radius: float) -> void:
	var origin: Vector2 = global_position
	ParticlesFactory.spawn_smash_impact(get_parent(), origin + Vector2(0.0, 40.0))
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.45)
	var p: Node2D = _player()
	if p != null and not _hit_done and p.global_position.distance_to(origin) <= radius:
		if not (p is CharacterBody2D) or (p as CharacterBody2D).is_on_floor():
			_hit_done = true
			var hurt: HurtboxComponent = p.get_node_or_null("HurtboxComponent") as HurtboxComponent
			if hurt != null:
				hurt.receive_hit(hitbox)
	_toll_sound(520.0)


# --- Phase I: Echo Choir ----------------------------------------------------------

## Three identical Curators line up; the real one takes a slot that rotates
## each cast (left -> centre -> right). Only sonar tells them apart.
func _split_into_echoes() -> void:
	_clear_echoes()
	var bounds: Rect2 = _arena_rect()
	var cx: float = clampf(global_position.x, bounds.position.x + ECHO_SPREAD, bounds.end.x - ECHO_SPREAD)
	var slots: Array[float] = [cx - ECHO_SPREAD, cx, cx + ECHO_SPREAD]
	var real_slot: int = _echo_round % 3
	_echo_round += 1
	ParticlesFactory.spawn_hit_spark(get_parent(), global_position + Vector2(0.0, -20.0))
	global_position.x = slots[real_slot]
	var p: Node2D = _player()
	var list: Array = []
	for i in 3:
		if i == real_slot:
			continue
		var f: int = facing
		if p != null:
			f = 1 if p.global_position.x >= slots[i] else -1
		var e: CuratorEcho = CuratorEcho.spawn(get_parent(), Vector2(slots[i], global_position.y), f,
				float(attack["telegraph"]), float(attack["active"]), float(attack["speed"]), bounds, self)
		echoes.append(e)
		list.append(e)
	if p != null:
		_face_toward(p.global_position.x)
	echoes_spawned.emit(list)


func _clear_echoes() -> void:
	for e in echoes:
		if is_instance_valid(e):
			e.queue_free()
	echoes.clear()


# --- Phase II: Dead Air -------------------------------------------------------------

func _drop_bells(p: Node2D) -> void:
	if p == null:
		return
	var n: int = int(attack["count"])
	for i in n:
		var off: float = (float(i) - float(n - 1) * 0.5) * float(attack["spacing"])
		var x: float = p.global_position.x + off
		CuratorBell.drop(get_parent(), Vector2(x, _floor_y_at(x, p)), float(attack["marker"]), self)
	_toll_sound(360.0)


## Floor height under x (ray down from the hero's height), else the hero's feet.
func _floor_y_at(x: float, p: Node2D) -> float:
	var feet: float = EnemyBase.feet_y(p)
	if not is_inside_tree():
		return feet
	var from := Vector2(x, p.global_position.y - 24.0)
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(0.0, 320.0), 1)
	var hit: Dictionary = get_world_2d().direct_space_state.intersect_ray(q)
	return float((hit["position"] as Vector2).y) if not hit.is_empty() else feet


func is_jamming() -> bool:
	return is_in_group(&"jammers")


func _set_jamming(on: bool) -> void:
	if on:
		jam_radius = JAM_RADIUS
		add_to_group(&"jammers")
	else:
		jam_radius = 0.0
		if is_in_group(&"jammers"):
			remove_from_group(&"jammers")
	visual.set_dead_air(on)


# --- Phase III: Borrowed Rhythm -----------------------------------------------------

func _on_bus_noise(event: NoiseEvent) -> void:
	if action == Action.DEAD or event == null or not RHYTHM_TAGS.has(event.tag):
		return
	if event.source == null or not is_instance_valid(event.source) or not event.source.is_in_group(&"player"):
		return
	record_input(String(RHYTHM_TAGS[event.tag]), float(Time.get_ticks_msec()) / 1000.0)


## Public for tests: log one hero input ("light" | "heavy" | "dash").
func record_input(kind: String, time: float) -> void:
	rhythm_log.append({"kind": kind, "time": time})
	while rhythm_log.size() > RHYTHM_LEN:
		rhythm_log.pop_front()


## Delay before each replayed input: 0 for the first, then the hero's own gaps
## clamped to 0.25-0.6 s.
static func replay_gaps(times: Array) -> Array[float]:
	var out: Array[float] = []
	for i in times.size():
		if i == 0:
			out.append(0.0)
		else:
			out.append(clampf(float(times[i]) - float(times[i - 1]), RHYTHM_GAP_MIN, RHYTHM_GAP_MAX))
	return out


static func glyphs_for(kinds: Array) -> String:
	var parts: PackedStringArray = []
	for k in kinds:
		parts.append(str(GLYPHS.get(str(k), "?")))
	return " ".join(parts)


func _prepare_replay() -> void:
	var kinds: Array = []
	var times: Array = []
	for e in rhythm_log:
		kinds.append(e["kind"])
		times.append(e["time"])
	var gaps: Array[float] = replay_gaps(times)
	_replay_queue.clear()
	for i in kinds.size():
		_replay_queue.append({"kind": kinds[i], "delay": gaps[i]})
	rhythm_log.clear()  # your inputs are spent; stop attacking and there is nothing to replay
	visual.show_glyphs(glyphs_for(kinds), RHYTHM_TELL + 0.2)
	rhythm_started.emit(kinds)


func _update_replay(p: Node2D, delta: float) -> void:
	if _replay_dash_left > 0.0:
		_replay_dash_left -= delta
		velocity.x = float(facing) * float(attack["speed"])
		if not _hit_done:
			_strike(float(attack["reach"]), true)
		if _replay_dash_left <= 0.0 or is_on_wall():
			_replay_dash_left = 0.0
			velocity.x = 0.0
	if timer > 0.0:
		return
	velocity.x = 0.0
	if _replay_queue.is_empty():
		_begin_recover()
		return
	var next: Dictionary = _replay_queue.pop_front()
	_hit_done = false
	if p != null:
		_face_toward(p.global_position.x)
	match String(next["kind"]):
		"light":
			visual.set_pose(&"chord")
			RhythmWave.spawn(get_parent(), Vector2(global_position.x + float(facing) * 20.0, EnemyBase.feet_y(self)), RhythmWave.Mode.LOW, facing, self)
		"heavy":
			visual.set_pose(&"toll_slam")
			RhythmWave.spawn(get_parent(), Vector2(global_position.x + float(facing) * 20.0, EnemyBase.feet_y(self)), RhythmWave.Mode.TALL, facing, self)
		"dash":
			visual.set_pose(&"dash")
			_replay_dash_left = REPLAY_DASH_TIME
	_swing_sfx()
	# Time until the following input (or a short follow-through after the last).
	timer = float(_replay_queue[0]["delay"]) if not _replay_queue.is_empty() else 0.3


# --- Misc -----------------------------------------------------------------------------

func _arena_rect() -> Rect2:
	var lr: Node = get_tree().get_first_node_in_group(&"level_root")
	if lr != null and lr.has_method("get_room_bounds"):
		var r: Rect2i = lr.call("get_room_bounds")
		return Rect2(r.position + Vector2i(48, 0), r.size - Vector2i(96, 0))
	return Rect2(global_position.x - 500.0, 0.0, 1000.0, 600.0)


func _mark_clash_window(duration: float) -> void:
	set_meta(&"attack_live_until", float(Time.get_ticks_msec()) / 1000.0 + duration)


func _swing_sfx() -> void:
	if AudioManager != null and not bool(attack.get("silent", false)):
		AudioManager.play_sfx(&"sfx_naginata_thrust", global_position, 0.7)


func _toll_sound(radius: float) -> void:
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.3)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", global_position, 0.45)
	if NoiseBus != null:
		NoiseBus.emit_noise(NoiseEvent.make(global_position, radius, 2.6, NoiseEvent.NoiseType.ENEMY, self))


# --- Damage / phases ------------------------------------------------------------------

## Hits while staggered deal double damage (the punish window).
func intercept_hit(hitbox_area: Area2D) -> bool:
	if action == Action.STAGGERED and hitbox_area != null and hitbox_area.get_parent() != null \
			and hitbox_area.get_parent().is_in_group(&"player"):
		var base: int = int(hitbox_area.get("damage")) if hitbox_area.get("damage") != null else 1
		health_comp.take_damage(base * 2, Vector2.ZERO, &"punish")
		ParticlesFactory.spawn_sprite_hit_spark(get_parent(), global_position + Vector2(0.0, -30.0))
		HitStop.freeze(get_tree(), 0.08)
		return true
	return false


## Clash / shove from the hero: only nudges the boss.
func apply_impulse(v: Vector2, _lock: float = 0.0) -> void:
	if action == Action.IDLE or action == Action.RECOVER:
		velocity.x += v.x * 0.15


func _on_damaged(_amount: int, _kb: Vector2) -> void:
	visual.flash(0.08)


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
	_clear_echoes()
	_replay_queue.clear()
	_replay_dash_left = 0.0
	_set_jamming(n == 2)
	phase_changed.emit(n)
	action = Action.TRANSITION
	timer = PHASE_INVULN
	velocity.x = 0.0
	hurtbox.is_invulnerable = true
	poise_comp.reset_poise()
	visual.set_pose(&"stagger")
	visual.telegraph(PHASE_INVULN)
	visual.eye_flare(PHASE_INVULN)
	_toll_sound(800.0)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.7)
	# Shove the hero back so the transition is a breather, not a trap.
	var p: Node2D = _player()
	if p != null and "velocity" in p and p.global_position.distance_to(global_position) < 180.0:
		p.set("velocity", Vector2(signf(p.global_position.x - global_position.x) * 320.0, -220.0))
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud != null and hud.has_method("show_tutorial_prompt"):
		hud.call("show_tutorial_prompt", "DEAD AIR: YOUR SONAR IS SILENCED" if n == 2 else "BORROWED RHYTHM: IT PLAYS YOUR OWN MOVES")


func _on_staggered(_duration: float) -> void:
	if action == Action.DEAD or action == Action.TRANSITION:
		return
	_replay_queue.clear()
	_replay_dash_left = 0.0
	action = Action.STAGGERED
	timer = STAGGER_TIME
	velocity.x = 0.0
	visual.set_pose(&"stagger")
	HitStop.freeze(get_tree(), 0.12)


func _on_died(_cause: StringName) -> void:
	if action == Action.DEAD:
		return
	action = Action.DEAD
	_set_jamming(false)
	_clear_echoes()
	_replay_queue.clear()
	collision_layer = 0
	hurtbox.monitorable = false
	hurtbox.monitoring = false
	visual.set_pose(&"defeat")
	visual.flash(0.4)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.9)
	HitStop.freeze(get_tree(), 0.25)
	_toll_sound(900.0)
	boss_defeated.emit()
	var t := create_tween()
	t.tween_interval(2.0)
	t.tween_property(self, "modulate:a", 0.0, 1.2)
	t.tween_callback(queue_free)
