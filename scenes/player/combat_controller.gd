class_name CombatController
extends Node

## CombatController
## Coordinates player melee combos, parry deflect windows, sustained guard,
## weapon reach adjustments, and stealth finishers per COMBAT_DESIGN.md.

signal combo_changed(combo_index: int)
signal parry_success(attacker: Node)
signal guard_state_changed(is_guarding: bool)
signal dash_started
signal clashed(attacker: Node)
signal shuriken_ammo_changed(current: int, max_ammo: int)

enum CombatState {
	IDLE,
	ATTACKING,
	PARRYING,
	GUARDING,
	DASHING,
	DASH_SLASH,
	PLUNGING,
	TAKEDOWN
}

@export var player: CharacterBody2D
@export var motor: PlayerMotor
@export var health_comp: HealthComponent
@export var poise_comp: PoiseComponent
@export var hitbox: HitboxComponent
@export var weapon_swap_mgr: WeaponSwapManager
@export var assassination_sys: AssassinationSystem

const SLASH_ARC_SCRIPT: Script = preload("res://scenes/fx/slash_arc.gd")
const KUNAI_SCRIPT: Script = preload("res://scenes/player/subweapons/kunai_projectile.gd")

var current_state: CombatState = CombatState.IDLE
var current_combo: int = 0
var combo_buffer: bool = false
var combo_timer: float = 0.0

var attack_timer: float = 0.0
var current_attack_data: AttackData = null

var parry_timer: float = 0.0
const PARRY_WINDOW: float = 0.10 # exactly 6 frames at 60 FPS
var counter_window_timer: float = 0.0
const COUNTER_WINDOW_DURATION: float = 0.50

var dash_timer: float = 0.0
var dash_cooldown_timer: float = 0.0
var dash_slash_cooldown_timer: float = 0.0
const DASH_DURATION: float = 0.25
const DASH_SPEED: float = 400.0
const DASH_COOLDOWN: float = 0.50
const DASH_SLASH_COOLDOWN: float = 1.20

## Last time (s) the katana hitbox was live - a hostile melee hit landing within
## data/combat.json clash.window_frames of it is a weapon clash, not damage.
var _slash_live_time: float = -100.0

## Shuriken sidearm (ability_secondary / G): a self-recharging stack of throwing
## stars, usable with any weapon, soft-aimed at the nearest enemy ahead.
const SHURIKEN_MAX: int = 6
const SHURIKEN_RECHARGE: float = 1.5 # seconds per star
const SHURIKEN_COOLDOWN: float = 0.22
const SHURIKEN_AIM_RANGE: float = 480.0
const SHURIKEN_AIM_CONE_DEG: float = 40.0
var shuriken_ammo: int = SHURIKEN_MAX
var _shuriken_recharge_timer: float = 0.0
var _shuriken_cooldown_timer: float = 0.0

## Scripted heavy effect waiting for its active frame (WeaponSpecials), "" = plain hitbox.
var _pending_special: String = ""

var plunge_recovery_timer: float = 0.0
var takedown_timer: float = 0.0

var attack_1_data: AttackData
var attack_2_data: AttackData
var attack_3_data: AttackData


func _ready() -> void:
	if player == null:
		player = get_parent() as CharacterBody2D
	if motor == null and player != null:
		motor = player.get_node_or_null("PlayerMotor") as PlayerMotor
	if weapon_swap_mgr == null and player != null:
		weapon_swap_mgr = player.get_node_or_null("WeaponSwapManager")
	if assassination_sys == null and player != null:
		assassination_sys = player.get_node_or_null("AssassinationSystem")
	if hitbox == null and player != null:
		hitbox = player.get_node_or_null("HitboxComponent") as HitboxComponent

	if hitbox != null and not hitbox.hit_landed.is_connected(_on_hitbox_hit_landed):
		hitbox.hit_landed.connect(_on_hitbox_hit_landed)

	if weapon_swap_mgr != null and not weapon_swap_mgr.weapon_swapped.is_connected(_on_weapon_swapped):
		weapon_swap_mgr.weapon_swapped.connect(_on_weapon_swapped)

	_init_attacks()


func _init_attacks() -> void:
	attack_1_data = WeaponData.combo_attack("katana", 0)
	attack_2_data = WeaponData.combo_attack("katana", 1)
	attack_3_data = WeaponData.combo_attack("katana", 2)
	if NoiseBus != null and not NoiseBus.noise_emitted.is_connected(_on_bus_noise):
		NoiseBus.noise_emitted.connect(_on_bus_noise)


func _on_weapon_swapped(type: int, _w_name: StringName) -> void:
	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null and visual.has_method("set_weapon_type"):
			visual.set_weapon_type(type)


## Active weapon id (data/weapons.json key).
func weapon_id() -> String:
	return WeaponSwapManager.id_for(_get_active_weapon_type())


func _has_upgrade(id: String) -> bool:
	return Progression != null and Progression.has_upgrade(id)


## Executions are announced by the enemy on the bus (tag "execution", source = hero).
func _on_bus_noise(event: NoiseEvent) -> void:
	if event == null or event.source != player or player == null:
		return
	if event.tag == &"execution":
		_on_finisher_landed("executions")


func _on_finisher_landed(stat: String) -> void:
	if Progression != null:
		Progression.bump_stat(stat)
	if _has_upgrade("execution_recovery") and health_comp != null and health_comp.has_method("heal"):
		health_comp.heal(1)


func _unhandled_input(event: InputEvent) -> void:
	if player != null and not player.get("is_alive"):
		return

	if event.is_action_pressed(&"attack"):
		handle_attack_input()
	elif event.is_action_pressed(&"attack_heavy"):
		handle_heavy_attack_input()
	elif event.is_action_pressed(&"dash"):
		handle_dash_input()
	elif event.is_action_pressed(&"block_parry"):
		start_parry()
	elif event.is_action_released(&"block_parry"):
		stop_guard()
	elif event.is_action_pressed(&"ability_secondary"):
		try_throw_shuriken()


func _physics_process(delta: float) -> void:
	if dash_cooldown_timer > 0.0:
		dash_cooldown_timer -= delta
	if dash_slash_cooldown_timer > 0.0:
		dash_slash_cooldown_timer -= delta
	if counter_window_timer > 0.0:
		counter_window_timer -= delta
	_tick_shuriken(delta)

	if combo_timer > 0.0:
		combo_timer -= delta
		if combo_timer <= 0.0 and current_state == CombatState.IDLE:
			current_combo = 0

	match current_state:
		CombatState.ATTACKING:
			_process_attack(delta)
		CombatState.PARRYING:
			parry_timer -= delta
			if parry_timer <= 0.0:
				if Input.is_action_pressed(&"block_parry"):
					current_state = CombatState.GUARDING
					guard_state_changed.emit(true)
				else:
					current_state = CombatState.IDLE
					if motor != null:
						motor.set_state(PlayerMotor.MotorState.IDLE)
					if player != null:
						var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
						if visual != null:
							visual.set_pose(&"idle")
		CombatState.GUARDING:
			if not Input.is_action_pressed(&"block_parry"):
				stop_guard()
		CombatState.DASHING:
			_process_dash(delta)
		CombatState.DASH_SLASH:
			_process_dash_slash(delta)
		CombatState.PLUNGING:
			_process_plunge(delta)
		CombatState.TAKEDOWN:
			takedown_timer -= delta
			if takedown_timer <= 0.0:
				current_state = CombatState.IDLE
				if motor != null:
					motor.set_state(PlayerMotor.MotorState.IDLE)
				if player != null:
					var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
					if visual != null:
						visual.set_pose(&"idle")


func _get_active_weapon_type() -> int:
	if weapon_swap_mgr != null:
		return int(weapon_swap_mgr.current_weapon)
	return 0 # KATANA


func _get_max_combo_steps() -> int:
	return WeaponData.combo_length(weapon_id())


func handle_attack_input() -> void:
	# 1. Counter Strike (0.5s counter window after parry deflect, 3 DMG riposte)
	if counter_window_timer > 0.0:
		start_counter_strike()
		return

	# 2. Dash Slash (input attack during dash, 1.2s cooldown, 1 DMG piercing hitbox)
	if current_state == CombatState.DASHING and dash_slash_cooldown_timer <= 0.0:
		start_dash_slash()
		return

	# 3. Plunge Strike (in air + down + attack, slam shockwave, 2 DMG, AoE stun)
	var is_airborne: bool = (player != null and not player.is_on_floor()) or (motor != null and not motor.is_on_floor)
	var want_down: bool = Input.is_action_pressed(&"sneak") or Input.get_axis(&"ui_up", &"ui_down") > 0.3
	if is_airborne and want_down:
		start_plunge_strike()
		return

	# 4. Rising Slash (up + attack launcher)
	var want_up: bool = Input.is_action_pressed(&"jump") or Input.get_axis(&"ui_up", &"ui_down") < -0.3
	if want_up:
		start_rising_slash()
		return

	# 5. Standard Idle handling (Assassination or Combo Strike)
	if current_state == CombatState.IDLE:
		if assassination_sys != null and player != null:
			var target: Node2D = _find_assassination_target()
			var silent: bool = bool(WeaponData.info(weapon_id()).get("assassin", false))
			if target != null and assassination_sys.execute(player, target, _assassin_cone(), silent):
				_on_finisher_landed("assassinations")
				current_state = CombatState.TAKEDOWN
				takedown_timer = 0.35
				if motor != null:
					motor.set_state(PlayerMotor.MotorState.TAKEDOWN)
				var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
				if visual != null:
					visual.set_pose(&"takedown")
				return
		start_combo_strike(1)
	elif current_state == CombatState.ATTACKING:
		combo_buffer = true


func handle_heavy_attack_input() -> void:
	if current_state != CombatState.IDLE:
		return

	current_state = CombatState.ATTACKING
	current_combo = 0
	combo_buffer = false

	current_attack_data = WeaponData.heavy_attack(weapon_id())
	_pending_special = WeaponData.heavy_special(weapon_id())
	attack_timer = current_attack_data.total_duration_sec()

	if motor != null:
		motor.set_state(PlayerMotor.MotorState.HEAVY)
	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"heavy")

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(
			player.global_position,
			current_attack_data.noise_radius,
			current_attack_data.noise_loudness,
			NoiseEvent.NoiseType.COMBAT,
			player
		)
		ev.tag = &"heavy"
		NoiseBus.emit_noise(ev)

	if _pending_special.is_empty():
		_configure_hitbox(current_attack_data)


func _assassin_cone() -> float:
	return float(WeaponData.info(weapon_id()).get("assassin_cone_deg", AssassinationSystem.REAR_CONE_ANGLE_DEG))


func throw_kunai() -> void:
	if player == null or not is_inside_tree():
		return

	var facing_dir: float = 1.0
	if motor != null:
		facing_dir = float(motor.facing)

	var kunai: Area2D = KUNAI_SCRIPT.new() as Area2D
	kunai.global_position = player.global_position + Vector2(facing_dir * 16.0, -10.0)
	kunai.set("direction", Vector2(facing_dir, 0.0))
	player.get_parent().add_child(kunai)

	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"kunai_toss")


func throw_shuriken() -> void:
	if player == null or not is_inside_tree():
		return

	var facing_dir: float = 1.0
	if motor != null:
		facing_dir = float(motor.facing)

	var origin: Vector2 = player.global_position + Vector2(facing_dir * 16.0, -10.0)
	var shuriken := Shuriken.new()
	shuriken.global_position = origin
	shuriken.direction = shuriken_aim(origin, facing_dir)
	player.get_parent().add_child(shuriken)


## Spends one star and throws it; false when empty, cooling down or mid-takedown.
func try_throw_shuriken() -> bool:
	if current_state == CombatState.TAKEDOWN or current_state == CombatState.PLUNGING:
		return false
	if shuriken_ammo <= 0 or _shuriken_cooldown_timer > 0.0:
		return false
	shuriken_ammo -= 1
	_shuriken_cooldown_timer = SHURIKEN_COOLDOWN
	shuriken_ammo_changed.emit(shuriken_ammo, SHURIKEN_MAX)
	throw_shuriken()
	return true


## 0..1 progress toward the next recharged star (1.0 when the stack is full).
func shuriken_recharge_progress() -> float:
	if shuriken_ammo >= SHURIKEN_MAX:
		return 1.0
	return clampf(_shuriken_recharge_timer / SHURIKEN_RECHARGE, 0.0, 1.0)


func _tick_shuriken(delta: float) -> void:
	if _shuriken_cooldown_timer > 0.0:
		_shuriken_cooldown_timer -= delta
	if shuriken_ammo >= SHURIKEN_MAX:
		_shuriken_recharge_timer = 0.0
		return
	_shuriken_recharge_timer += delta
	if _shuriken_recharge_timer >= SHURIKEN_RECHARGE:
		_shuriken_recharge_timer = 0.0
		shuriken_ammo += 1
		shuriken_ammo_changed.emit(shuriken_ammo, SHURIKEN_MAX)


## Soft aim: the nearest living enemy ahead within range and a vertical cone,
## aimed at its hurtbox centre; straight ahead when nobody qualifies.
func shuriken_aim(origin: Vector2, facing_dir: float) -> Vector2:
	var best_dir := Vector2(facing_dir, 0.0)
	if not is_inside_tree():
		return best_dir
	var best_dist: float = SHURIKEN_AIM_RANGE
	var max_angle: float = deg_to_rad(SHURIKEN_AIM_CONE_DEG)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if not (e is Node2D) or e.get("is_dead") == true:
			continue
		var hc: Node = e.get_node_or_null("HealthComponent")
		if hc != null and hc.has_method("is_alive") and not hc.call("is_alive"):
			continue
		var target: Vector2 = (e as Node2D).global_position
		var hurt_shape: Node2D = e.get_node_or_null("HurtboxComponent/CollisionShape2D") as Node2D
		if hurt_shape != null:
			target = hurt_shape.global_position
		var offset: Vector2 = target - origin
		if offset.x * facing_dir <= 0.0:
			continue
		var dist: float = offset.length()
		if dist >= best_dist or absf(atan2(offset.y, absf(offset.x))) > max_angle:
			continue
		best_dist = dist
		best_dir = offset / dist
	return best_dir


func _find_assassination_target() -> Node2D:
	if player == null or not is_inside_tree() or PowerController.blocks_silent(player):
		return null
	var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
	var cone: float = _assassin_cone()
	for e in enemies:
		if e is Node2D and AssassinationSystem.can_assassinate(player, e as Node2D, cone):
			return e as Node2D
	return null


func handle_dash_input() -> void:
	if current_state == CombatState.DASHING or current_state == CombatState.DASH_SLASH:
		return

	# If attack action is held or buffered, execute Dash Slash!
	if (Input.is_action_pressed(&"attack") or combo_buffer) and dash_slash_cooldown_timer <= 0.0:
		start_dash_slash()
		return

	if dash_cooldown_timer > 0.0:
		return
	if current_state == CombatState.ATTACKING and hitbox != null:
		hitbox.deactivate()

	current_state = CombatState.DASHING
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN

	if health_comp != null:
		health_comp.start_invulnerability(0.20) # 12 i-frames at 60 FPS

	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"dash")

	# Cold Dash: the dash itself is silent (landings still make noise).
	if NoiseBus != null and player != null and not _has_upgrade("cold_dash"):
		var ev: NoiseEvent = NoiseEvent.make(player.global_position, 60.0, 0.4, NoiseEvent.NoiseType.FOOTSTEP, player)
		ev.tag = &"dash"
		NoiseBus.emit_noise(ev)

	dash_started.emit()


func start_combo_strike(step: int) -> void:
	current_combo = step
	current_state = CombatState.ATTACKING
	combo_buffer = false
	_pending_special = ""

	var w_id: String = weapon_id()
	if w_id == "katana":
		match step:
			1: current_attack_data = attack_1_data
			2: current_attack_data = attack_2_data
			3: current_attack_data = attack_3_data
			_: current_attack_data = attack_1_data
	else:
		current_attack_data = WeaponData.combo_attack(w_id, step - 1)
		if w_id == "kunai" and _has_upgrade("silent_blade"):
			current_attack_data.noise_radius *= 0.3
			current_attack_data.noise_loudness *= 0.3

	attack_timer = current_attack_data.total_duration_sec()
	combo_timer = 0.35

	if motor != null:
		match step:
			1: motor.set_state(PlayerMotor.MotorState.ATTACK_1)
			2: motor.set_state(PlayerMotor.MotorState.ATTACK_2)
			3: motor.set_state(PlayerMotor.MotorState.ATTACK_3)
			_: motor.set_state(PlayerMotor.MotorState.ATTACK_1)

	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			match step:
				1: visual.set_pose(&"attack_1")
				2: visual.set_pose(&"attack_2")
				3: visual.set_pose(&"attack_3")
				_: visual.set_pose(&"attack_1")

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(
			player.global_position,
			current_attack_data.noise_radius,
			current_attack_data.noise_loudness,
			NoiseEvent.NoiseType.COMBAT,
			player
		)
		ev.tag = &"attack"
		NoiseBus.emit_noise(ev)

	_configure_hitbox(current_attack_data)
	combo_changed.emit(current_combo)


func _configure_hitbox(atk: AttackData) -> void:
	if hitbox == null:
		return
	hitbox.damage = atk.damage + PowerController.bonus_damage(player)
	hitbox.poise_damage = atk.poise_damage
	hitbox.knockback_force = atk.knockback_force
	hitbox.hitstop_duration = atk.hitstop_duration
	hitbox.attack_data = atk
	hitbox.set_meta(&"weapon_type", _get_active_weapon_type())
	hitbox.set_meta(&"is_heavy", atk.poise_damage >= 50.0 or str(atk.attack_name).contains("heavy"))

	var facing_dir: float = 1.0
	if motor != null:
		facing_dir = float(motor.facing)

	# Update collision shape size and position according to weapon reach
	var col_shape: CollisionShape2D = hitbox.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if col_shape == null:
		for c in hitbox.get_children():
			if c is CollisionShape2D:
				col_shape = c as CollisionShape2D
				break
	if col_shape != null:
		# Kusarigama whirl (and any "both_sides" move) covers front and back.
		var both: bool = atk.slash_arc_style == &"both_sides"
		if col_shape.shape is RectangleShape2D:
			(col_shape.shape as RectangleShape2D).size = Vector2(atk.reach * (2.0 if both else 1.0), 24.0)
		col_shape.position = Vector2(0.0 if both else facing_dir * atk.reach * 0.5, 0.0)


func _on_hitbox_hit_landed(target: Area2D) -> void:
	if current_attack_data != null and is_inside_tree() and get_tree() != null:
		HitStop.freeze(get_tree(), current_attack_data.hitstop_duration)
	if player != null:
		ParticlesFactory.spawn_hit_spark(player.get_parent(), hitbox.global_position)


func _process_attack(delta: float) -> void:
	attack_timer -= delta
	if current_attack_data == null:
		current_state = CombatState.IDLE
		if motor != null:
			motor.set_state(PlayerMotor.MotorState.IDLE)
		return

	var elapsed: float = current_attack_data.total_duration_sec() - attack_timer
	var s_time: float = current_attack_data.startup_duration_sec()
	var a_time: float = s_time + current_attack_data.active_duration_sec()

	if not _pending_special.is_empty():
		if elapsed >= s_time:
			var special: String = _pending_special
			_pending_special = ""
			WeaponSpecials.fire(self, special, current_attack_data)
	elif hitbox != null:
		if elapsed >= s_time and elapsed < a_time:
			_slash_live_time = _now()
			if not hitbox.is_active:
				hitbox.activate()
				var facing_i: int = motor.facing if motor != null else 1
				var p_node: Node2D = player if player != null else self
				SLASH_ARC_SCRIPT.spawn(p_node, Vector2(0.0, -12.0), facing_i, current_attack_data.reach)
				if current_attack_data.slash_arc_style == &"both_sides":
					SLASH_ARC_SCRIPT.spawn(p_node, Vector2(0.0, -12.0), -facing_i, current_attack_data.reach)
		else:
			if hitbox.is_active:
				hitbox.deactivate()

	if attack_timer <= 0.0:
		if hitbox != null:
			hitbox.deactivate()
		var max_steps: int = _get_max_combo_steps()
		if combo_buffer and current_combo < max_steps:
			start_combo_strike(current_combo + 1)
		else:
			current_state = CombatState.IDLE
			if motor != null:
				motor.set_state(PlayerMotor.MotorState.IDLE)
			if player != null:
				var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
				if visual != null:
					visual.set_pose(&"idle")
			if current_combo >= max_steps:
				current_combo = 0


func _process_dash(delta: float) -> void:
	dash_timer -= delta
	if player != null and motor != null:
		player.velocity.x = float(motor.facing) * DASH_SPEED * (Zodiac.dash_mult() if Zodiac != null else 1.0)
	if dash_timer <= 0.0:
		current_state = CombatState.IDLE
		if motor != null:
			motor.set_state(PlayerMotor.MotorState.IDLE)


func start_parry() -> void:
	if current_state == CombatState.DASHING:
		return
	if current_state == CombatState.ATTACKING and hitbox != null:
		hitbox.deactivate()

	current_state = CombatState.PARRYING
	# War Fan opens a wider deflect window (10 frames vs 6).
	parry_timer = WeaponData.parry_window(weapon_id()) if weapon_swap_mgr != null else PARRY_WINDOW

	if motor != null:
		motor.set_state(PlayerMotor.MotorState.PARRY)
	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"parry")


func stop_guard() -> void:
	if current_state == CombatState.GUARDING or current_state == CombatState.PARRYING:
		current_state = CombatState.IDLE
		guard_state_changed.emit(false)
		if motor != null:
			motor.set_state(PlayerMotor.MotorState.IDLE)
		if player != null:
			var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
			if visual != null:
				visual.set_pose(&"idle")


func intercept_hit(hostile_hitbox: Area2D) -> bool:
	if _is_clash(hostile_hitbox):
		_execute_clash(hostile_hitbox)
		return true
	if current_state == CombatState.PARRYING:
		_execute_parry_deflect(hostile_hitbox)
		return true
	elif current_state == CombatState.GUARDING:
		_execute_guard_absorption(hostile_hitbox)
		return true
	return false


func _execute_parry_deflect(hostile_hitbox: Area2D) -> void:
	if health_comp != null:
		health_comp.start_invulnerability(0.266) # 16 i-frames

	if player != null:
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null and visual.has_method("flash"):
			visual.flash()

	var attacker: Node = hostile_hitbox.get_parent()
	if attacker != null:
		var hostile_poise: Node = attacker.get_node_or_null("PoiseComponent")
		if hostile_poise == null:
			for c in attacker.get_children():
				if c is PoiseComponent or c.get_script() == PoiseComponent:
					hostile_poise = c
					break
		if hostile_poise != null and hostile_poise.has_method("damage_poise"):
			hostile_poise.damage_poise(40.0)

	# Deflect projectile if parried strike is a ranged projectile
	if hostile_hitbox != null and hostile_hitbox.has_method("deflect"):
		hostile_hitbox.call("deflect", player)
	elif hostile_hitbox != null and hostile_hitbox.get_parent() != null and hostile_hitbox.get_parent().has_method("deflect"):
		hostile_hitbox.get_parent().call("deflect", player)

	# Open 0.5s counter window for lethal riposte Counter Strike
	counter_window_timer = COUNTER_WINDOW_DURATION

	if is_inside_tree() and get_tree() != null:
		HitStop.freeze(get_tree(), 0.12)

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(player.global_position, 260.0, 2.2, NoiseEvent.NoiseType.COMBAT, player)
		ev.tag = &"parry"
		NoiseBus.emit_noise(ev)

	_apply_parry_upgrades(attacker)
	parry_success.emit(attacker)


## v3: perfect-parry stat, Ghost Return (free Whisper reveal), Resonant Parry
## (poise burst around the hero), and the War Fan's redirected deflection
## (the clang is thrown behind the attacker as a lure).
func _apply_parry_upgrades(attacker: Node) -> void:
	if Progression != null:
		Progression.bump_stat("perfect_parries")
	if player == null or not is_inside_tree():
		return
	if _has_upgrade("ghost_return"):
		var sonar: Node = get_tree().get_first_node_in_group(&"sonar_system")
		var prof: PulseProfile = GameConfig.pulse_for_tier(0) if GameConfig != null else null
		if sonar != null and prof != null and sonar.has_method("spawn"):
			sonar.call("spawn", prof, player.global_position)
	if _has_upgrade("resonant_parry"):
		for e in get_tree().get_nodes_in_group(&"enemies"):
			if e is Node2D and (e as Node2D).global_position.distance_to(player.global_position) <= 110.0:
				var pc: Node = e.get_node_or_null("PoiseComponent")
				if pc != null and pc.has_method("damage_poise"):
					pc.call("damage_poise", 35.0)
		ParticlesFactory.spawn_hit_spark(player.get_parent(), player.global_position + Vector2(0.0, -12.0))
	if weapon_id() == "war_fan" and attacker is Node2D:
		var a2d: Node2D = attacker as Node2D
		var away: float = signf(a2d.global_position.x - player.global_position.x)
		WeaponSpecials.emit_lure(player, a2d.global_position + Vector2((away if away != 0.0 else 1.0) * 140.0, -8.0), 260.0, 2.0)


func _now() -> float:
	return float(Time.get_ticks_msec()) / 1000.0


## Weapon clash: a hostile MELEE hit arriving while (or within a few frames
## after) the katana is live, from an enemy in front of the hero within reach.
## Projectiles and hazards never clash (they are parried / dodged instead).
func _is_clash(hostile_hitbox: Area2D) -> bool:
	if hostile_hitbox == null or player == null:
		return false
	if current_state != CombatState.ATTACKING and current_state != CombatState.DASH_SLASH:
		return false
	var cfg: Dictionary = CombatTuning.combat("clash")
	if _now() - _slash_live_time > float(cfg.get("window_frames", 4)) / 60.0:
		return false
	if hostile_hitbox.has_method("deflect") or hostile_hitbox is Projectile:
		return false
	var attacker: Node2D = hostile_hitbox.get_parent() as Node2D
	if attacker == null or not attacker.is_in_group(&"enemies"):
		return false
	var dx: float = attacker.global_position.x - player.global_position.x
	var facing_dir: int = motor.facing if motor != null else 1
	return dx * float(facing_dir) > -4.0 and absf(dx) <= float(cfg.get("max_distance", 64.0))


## Enemy side of a clash: the katana reached an enemy whose own melee is live.
func clash_with(attacker: Node2D) -> void:
	var hb: Area2D = attacker.get_node_or_null("Hitbox") as Area2D
	if hb != null:
		_execute_clash(hb)


func _execute_clash(hostile_hitbox: Area2D) -> void:
	var cfg: Dictionary = CombatTuning.combat("clash")
	var attacker: Node2D = hostile_hitbox.get_parent() as Node2D
	var facing_dir: float = float(motor.facing) if motor != null else 1.0
	var mid: Vector2 = (player.global_position + attacker.global_position) * 0.5 + Vector2(0.0, -12.0)
	var push: float = float(cfg.get("pushback", 170.0))

	# Both blades rebound: hero slides back, attacker is shoved and loses its swing.
	if hitbox != null:
		hitbox.deactivate()
	player.velocity.x = -facing_dir * push
	if attacker.has_method("apply_impulse"):
		attacker.call("apply_impulse", Vector2(facing_dir * push, 0.0), float(cfg.get("attacker_lock", 0.2)))
	elif "velocity" in attacker:
		attacker.set("velocity", Vector2(facing_dir * push, 0.0))
	var sm: Node = attacker.get_node_or_null("StateMachine")
	if sm != null and sm.get("current") != null and (sm.get("current") as Node).has_method("interrupt"):
		(sm.get("current") as Node).call("interrupt")

	ParticlesFactory.spawn_hit_spark(player.get_parent(), mid)
	ParticlesFactory.spawn_sprite_hit_spark(player.get_parent(), mid)
	if AudioManager != null:
		AudioManager.play_sfx(&"sfx_blade_clash", mid)
	if is_inside_tree():
		HitStop.freeze(get_tree(), float(cfg.get("hitstop_ms", 70)) / 1000.0)
		get_tree().call_group(&"camera_rig", &"add_trauma", float(cfg.get("shake", 0.25)))
	if NoiseBus != null:
		NoiseBus.emit_action(player, mid, &"clash")
	clashed.emit(attacker)


func _execute_guard_absorption(hostile_hitbox: Area2D) -> void:
	var incoming_dmg: int = int(hostile_hitbox.get("damage")) if hostile_hitbox.get("damage") != null else 1
	var poise_dmg: float = float(hostile_hitbox.get("poise_damage")) if hostile_hitbox.get("poise_damage") != null else 20.0

	var chip_dmg: int = maxi(1, int(float(incoming_dmg) * 0.3))
	if health_comp != null:
		health_comp.take_damage(chip_dmg, Vector2.ZERO, &"chip")

	if poise_comp != null:
		poise_comp.damage_poise(poise_dmg)

	if is_inside_tree() and get_tree() != null:
		HitStop.freeze(get_tree(), 0.06)


func start_dash_slash() -> void:
	if dash_slash_cooldown_timer > 0.0:
		return
	if current_state == CombatState.ATTACKING and hitbox != null:
		hitbox.deactivate()

	current_state = CombatState.DASH_SLASH
	dash_timer = DASH_DURATION
	dash_cooldown_timer = DASH_COOLDOWN
	dash_slash_cooldown_timer = DASH_SLASH_COOLDOWN

	if health_comp != null:
		health_comp.start_invulnerability(DASH_DURATION)

	# 1 DMG piercing hitbox passing through targets
	var atk := AttackData.new()
	atk.attack_name = &"dash_slash"
	atk.reach = 48.0
	atk.damage = 1
	atk.poise_damage = 20.0
	atk.knockback_force = 180.0
	atk.hitstop_duration = 0.08
	atk.noise_radius = 210.0
	atk.noise_loudness = 1.6
	current_attack_data = atk
	_configure_hitbox(atk)

	if hitbox != null:
		hitbox.set_meta(&"is_piercing", true)
		hitbox.activate()

	if player != null:
		var facing_i: int = motor.facing if motor != null else 1
		SLASH_ARC_SCRIPT.spawn(player, Vector2(0.0, -10.0), facing_i, atk.reach)
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"dash_slash")

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(player.global_position, atk.noise_radius, atk.noise_loudness, NoiseEvent.NoiseType.COMBAT, player)
		NoiseBus.emit_noise(ev)

	dash_started.emit()


func _process_dash_slash(delta: float) -> void:
	dash_timer -= delta
	if player != null and motor != null:
		player.velocity.x = float(motor.facing) * DASH_SPEED * (Zodiac.dash_mult() if Zodiac != null else 1.0)
		player.move_and_slide()
	if dash_timer <= 0.0:
		if hitbox != null:
			hitbox.deactivate()
		current_state = CombatState.IDLE
		if motor != null:
			motor.set_state(PlayerMotor.MotorState.IDLE)
		if player != null:
			var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
			if visual != null:
				visual.set_pose(&"idle")


func start_plunge_strike() -> void:
	current_state = CombatState.PLUNGING
	plunge_recovery_timer = 0.0
	if player != null:
		player.velocity.x = 0.0
		player.velocity.y = 520.0
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"plunge")
	if motor != null:
		motor.set_state(PlayerMotor.MotorState.HEAVY)


func _process_plunge(delta: float) -> void:
	if plunge_recovery_timer > 0.0:
		plunge_recovery_timer -= delta
		if plunge_recovery_timer <= 0.0:
			current_state = CombatState.IDLE
			if motor != null:
				motor.set_state(PlayerMotor.MotorState.IDLE)
			if player != null:
				var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
				if visual != null:
					visual.set_pose(&"idle")
		return

	if player != null:
		player.velocity.x = 0.0
		player.velocity.y = 520.0
		player.move_and_slide()

		if player.is_on_floor():
			_execute_plunge_slam()


func _execute_plunge_slam() -> void:
	plunge_recovery_timer = 0.22
	if is_inside_tree() and get_tree() != null:
		HitStop.freeze(get_tree(), 0.10)

	if player != null:
		ParticlesFactory.spawn_smash_impact(player.get_parent(), player.global_position)
		if NoiseBus != null:
			var ev: NoiseEvent = NoiseEvent.make(player.global_position, 240.0, 2.4, NoiseEvent.NoiseType.COMBAT, player)
			NoiseBus.emit_noise(ev)

		# AoE stun and 2 DMG shockwave to nearby enemies within 64px
		if is_inside_tree():
			var enemies: Array[Node] = get_tree().get_nodes_in_group(&"enemies")
			for e in enemies:
				if e is Node2D and e != player:
					var dist: float = player.global_position.distance_to((e as Node2D).global_position)
					if dist <= 64.0:
						var hc: Node = e.get_node_or_null("HealthComponent")
						if hc != null and hc.has_method("take_damage"):
							hc.call("take_damage", 2, Vector2.ZERO, &"plunge")
						var pc: Node = e.get_node_or_null("PoiseComponent")
						if pc != null and pc.has_method("damage_poise"):
							pc.call("damage_poise", 50.0)
						if e.has_method("stagger"):
							e.call("stagger", 1.0)
						elif e.has_method("stun"):
							e.call("stun", 1.0)


func start_rising_slash() -> void:
	current_state = CombatState.ATTACKING
	current_combo = 0
	combo_buffer = false

	var atk := AttackData.new()
	atk.attack_name = &"rising_slash"
	atk.reach = 42.0
	atk.damage = 2
	atk.poise_damage = 35.0
	atk.knockback_force = 280.0
	atk.hitstop_duration = 0.08
	atk.noise_radius = 220.0
	atk.noise_loudness = 1.8
	atk.startup_frames = 4
	atk.active_frames = 5
	atk.recovery_frames = 14
	current_attack_data = atk

	attack_timer = atk.total_duration_sec()

	if player != null:
		player.velocity.y = -340.0
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"rising_slash")

	if motor != null:
		motor.set_state(PlayerMotor.MotorState.ATTACK_1)

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(player.global_position, atk.noise_radius, atk.noise_loudness, NoiseEvent.NoiseType.COMBAT, player)
		NoiseBus.emit_noise(ev)

	_configure_hitbox(atk)


func start_counter_strike() -> void:
	counter_window_timer = 0.0
	current_state = CombatState.ATTACKING
	current_combo = 0
	combo_buffer = false

	var atk := AttackData.new()
	atk.attack_name = &"counter_strike"
	atk.reach = 46.0
	atk.damage = 3
	atk.poise_damage = 60.0
	atk.knockback_force = 360.0
	atk.hitstop_duration = 0.15
	atk.noise_radius = 280.0
	atk.noise_loudness = 2.5
	atk.startup_frames = 3
	atk.active_frames = 4
	atk.recovery_frames = 16
	current_attack_data = atk

	attack_timer = atk.total_duration_sec()

	if player != null:
		var facing_i: int = motor.facing if motor != null else 1
		player.velocity.x = float(facing_i) * 220.0
		var visual: PlayerVisual = player.get_node_or_null("Visual") as PlayerVisual
		if visual != null:
			visual.set_pose(&"counter_strike")
			if visual.has_method("flash"):
				visual.flash()

	if is_inside_tree() and get_tree() != null:
		HitStop.freeze(get_tree(), 0.15)

	if motor != null:
		motor.set_state(PlayerMotor.MotorState.HEAVY)

	if NoiseBus != null and player != null:
		var ev: NoiseEvent = NoiseEvent.make(player.global_position, atk.noise_radius, atk.noise_loudness, NoiseEvent.NoiseType.COMBAT, player)
		NoiseBus.emit_noise(ev)

	_configure_hitbox(atk)
