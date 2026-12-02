extends Node

## Live test (v3 lane A): the arsenal's scripted heavies on real nodes + physics.
##   godot --headless --path . res://tests/live/test_v3_weapons.tscn
## Exit 0 = all checks pass. Weapons are equipped through the swap manager
## only, so the player's saved progression is never touched.

const LEVEL: String = "res://levels/test_villain_gallery.txt"
const FLOOR_Y: float = 10.0 * 32.0   # stand row 9 (feet)

var root: LevelRoot = null
var player: Player = null
var results: Array[String] = []
var failures: Array[String] = []
var lures: Array[NoiseEvent] = []


func _ready() -> void:
	call_deferred(&"_run")


func _run() -> void:
	root = (load("res://scenes/level/level_root.tscn") as PackedScene).instantiate() as LevelRoot
	root.level_path = LEVEL
	add_child(root)
	await _frames(5)
	player = get_tree().get_first_node_in_group(&"player") as Player
	player.health.max_health = 99
	player.health.current_health = 99
	NoiseBus.noise_emitted.connect(func(ev: NoiseEvent) -> void:
		if ev.tag == &"lure":
			lures.append(ev)
	)

	await _test_overlay()
	await _test_kunai_throw()
	await _test_chain_reel()
	await _test_chain_snare()
	await _test_fault_line()
	await _test_gale()
	await _test_fan_parry_window()
	await _test_shuriken_sidearm()

	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_v3_weapons: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_v3_weapons: ", f)
		get_tree().quit(1)


func _check(ok: bool, label: String) -> void:
	if ok:
		results.append(label)
	else:
		failures.append(label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _equip(id: String) -> void:
	var swap: WeaponSwapManager = player.get_node("WeaponSwapManager") as WeaponSwapManager
	swap.set_weapon_id(id)
	player.combat.current_state = CombatController.CombatState.IDLE


func _place_player(x: float, facing: int) -> void:
	player.global_position = Vector2(x, FLOOR_Y - 9.0)
	player.velocity = Vector2.ZERO
	player.motor.facing = facing
	await _frames(3)


func _spawn(x: float) -> EnemyBase:
	var e: EnemyBase = (load("res://scenes/enemies/test_fighter.tscn") as PackedScene).instantiate() as EnemyBase
	e.position = Vector2(x, FLOOR_Y - 14.0)
	root.enemies.add_child(e)
	e.mover.graph = root.platform_graph
	e.state_machine.process_mode = Node.PROCESS_MODE_DISABLED
	e.health_component.max_health = 20
	e.health_component.current_health = 20
	e.health_component.invulnerability_duration = 0.0
	return e


## HitStop scales Engine.time_scale, so wait on conditions, not frame counts.
func _until(cond: Callable, max_frames: int = 300) -> void:
	for i in max_frames:
		if cond.call():
			return
		await get_tree().physics_frame


func _snare_mode() -> int:
	for c in player.get_parent().get_children():
		if c is ChainSnare:
			return int((c as ChainSnare).mode)
	return -1


func _heavy() -> void:
	player.combat.current_state = CombatController.CombatState.IDLE
	player.combat.handle_heavy_attack_input()


func _count(type: Variant) -> int:
	var n: int = 0
	for c in player.get_parent().get_children():
		if is_instance_of(c, type):
			n += 1
	return n


func _test_overlay() -> void:
	await _place_player(300.0, 1)
	_equip("kusarigama")
	await _frames(2)
	var ov: WeaponOverlay = player.get_node("Visual").get("weapon_overlay") as WeaponOverlay
	_check(ov != null and ov.visible and ov.weapon_type == 3, "kusarigama overlay is drawn on the hero")
	_equip("katana")
	await _frames(2)
	_check(ov != null and not ov.visible, "katana uses the sprite's own blade (no overlay)")


func _test_kunai_throw() -> void:
	await _place_player(300.0, 1)
	_equip("kunai")
	var before: int = _count(KunaiProjectile)
	_heavy()
	await _until(func() -> bool: return _count(KunaiProjectile) > before, 120)
	_check(_count(KunaiProjectile) > before, "kunai heavy throws a kunai")
	# Clear the kunai so it cannot hit the next check's enemy.
	for c in player.get_parent().get_children():
		if c is KunaiProjectile:
			c.queue_free()
	await _frames(2)


func _test_chain_reel() -> void:
	await _place_player(300.0, 1)
	var e: EnemyBase = _spawn(450.0)
	await _frames(4)
	_equip("kusarigama")
	var hp0: int = e.health_component.current_health
	var x0: float = e.global_position.x
	_heavy()
	await _until(func() -> bool: return e.health_component.current_health < hp0)
	await _frames(20)
	_check(e.health_component.current_health < hp0, "chain reel damages the enemy (%d -> %d)" % [hp0, e.health_component.current_health])
	_check(e.global_position.x < x0 - 8.0, "chain reel drags the enemy toward the hero (%.0f -> %.0f)" % [x0, e.global_position.x])
	e.queue_free()
	await _frames(2)


func _test_chain_snare() -> void:
	await _place_player(140.0, -1)   # facing the west wall, ~100 px away
	_equip("kusarigama")
	lures.clear()
	_heavy()
	await _until(func() -> bool: return _snare_mode() == ChainSnare.Mode.SNARED)
	_check(_snare_mode() == ChainSnare.Mode.SNARED, "chain sticks into the wall as an Echo Snare")
	await _until(func() -> bool: return lures.size() >= 2, 400)
	_check(lures.size() >= 2, "Echo Snare keeps ringing lures (%d so far)" % lures.size())


func _test_fault_line() -> void:
	await _place_player(300.0, 1)
	var near: EnemyBase = _spawn(560.0)   # same floor, out of blade reach
	await _frames(6)
	var p0: float = near.poise_component.current_poise
	_equip("odachi")
	_heavy()
	await _until(func() -> bool: return near.poise_component.current_poise < p0 or near.poise_component.is_staggered)
	_check(near.poise_component.current_poise < p0 or near.poise_component.is_staggered, "fault line hits an enemy 260 px away on the same floor")
	var span: Array = WeaponSpecials.floor_span(player)
	_check(span.size() == 3 and float(span[1]) - float(span[0]) > 600.0, "fault line spans the whole floor (%s)" % str(span))
	near.queue_free()
	await _frames(2)


func _test_gale() -> void:
	await _place_player(300.0, 1)
	var e: EnemyBase = _spawn(345.0)
	await _frames(4)
	_equip("war_fan")
	lures.clear()
	var x0: float = e.global_position.x
	_heavy()
	await _until(func() -> bool: return not lures.is_empty())
	await _frames(12)
	_check(e.global_position.x > x0 + 12.0, "gale shoves the enemy away (%.0f -> %.0f)" % [x0, e.global_position.x])
	var thrown: bool = false
	for ev in lures:
		if ev.position.x > player.global_position.x + 200.0:
			thrown = true
	_check(thrown, "gale throws a decoy sound ahead of the hero")
	e.queue_free()
	await _frames(2)


func _test_fan_parry_window() -> void:
	_equip("war_fan")
	player.combat.start_parry()
	var fan_t: float = player.combat.parry_timer
	player.combat.stop_guard()
	_equip("katana")
	player.combat.start_parry()
	var kat_t: float = player.combat.parry_timer
	player.combat.stop_guard()
	_check(fan_t > kat_t, "war fan parry window %.3f s > katana %.3f s" % [fan_t, kat_t])


## G (ability_secondary) throws a star with any weapon; it crosses the room and lands.
func _test_shuriken_sidearm() -> void:
	await _place_player(300.0, 1)
	_equip("katana")
	var e: EnemyBase = _spawn(520.0)
	await _frames(3)
	var hp0: int = e.health_component.current_health
	var ammo0: int = player.combat.shuriken_ammo
	var press := InputEventAction.new()
	press.action = &"ability_secondary"
	press.pressed = true
	Input.parse_input_event(press)
	var release := InputEventAction.new()
	release.action = &"ability_secondary"
	release.pressed = false
	Input.parse_input_event(release)
	await _until(func() -> bool: return e.health_component.current_health < hp0, 120)
	_check(player.combat.shuriken_ammo == ammo0 - 1, "G spends one shuriken (%d -> %d)" % [ammo0, player.combat.shuriken_ammo])
	_check(e.health_component.current_health < hp0, "shuriken hits an enemy 220 px away")
	e.queue_free()
