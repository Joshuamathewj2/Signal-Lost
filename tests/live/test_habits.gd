extends Node

## Live test for the v3 adaptive villain habits (headless):
##   godot --headless --path . res://tests/live/test_habits.tscn
## Flat gallery level; walls / a raised platform are added at runtime.
##   1 counter_dash   the hero dashes within 220 px of a chasing echo_phantom ->
##                    it winds up (!, >= 0.3 s red tint) aimed at the predicted
##                    exit (hero + facing x 96) and dashes toward it
##   2 seismic        a hero land / heavy on the same floor is felt by a
##                    seismic_monk through a wall (≋, goes to investigate);
##                    the same vibration from a raised platform is not
##   3 triangulation  2 heard hero pulses <= 120 px apart within 8 s -> ◎ +
##                    investigate that origin at 1.25x; 200 px apart or a lure
##                    in between -> nothing
## Exit 0 = all checks pass.

const LEVEL_ROOT: PackedScene = preload("res://scenes/level/level_root.tscn")
const GALLERY: String = "res://levels/test_villain_gallery.txt"

var level: Node2D = null
var player: CharacterBody2D = null
var results: Array[String] = []
var failures: Array[String] = []


func _ready() -> void:
	call_deferred(&"_run")


func _check(ok: bool, label: String) -> void:
	if ok:
		results.append(label)
	else:
		failures.append(label)


func _frames(n: int, reveal: bool = false) -> void:
	for i in n:
		if reveal:
			PulseRegistry.set_bubbles([{"active": true, "origin": player.global_position, "radius": 4000.0, "brightness": 1.0}])
		await get_tree().physics_frame


func _new_level() -> void:
	if level != null and is_instance_valid(level):
		level.queue_free()
		await get_tree().process_frame
	PulseRegistry.set_bubbles([])
	level = LEVEL_ROOT.instantiate() as Node2D
	level.set("level_path", GALLERY)
	add_child(level)
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	var hc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
	hc.max_health = 99
	hc.current_health = 99
	player.global_position.x = 600.0
	await _frames(20)


func _spawn(kind: String, dx: float) -> EnemyBase:
	var cell := Vector2i(int((player.global_position.x + dx) / 32.0), 9)
	return EntitySpawner.spawn_villain(kind, cell, level.get_node("Enemies") as Node2D,
			level.get("platform_graph") as PlatformGraph) as EnemyBase


## Solid world block (layer 1) whose bottom edge sits on the gallery floor.
func _block(center_x: float, width: float, height: float) -> StaticBody2D:
	var floor_y: float = EnemyBase.feet_y(player)
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	var cs := CollisionShape2D.new()
	var rect := RectangleShape2D.new()
	rect.size = Vector2(width, height)
	cs.shape = rect
	body.add_child(cs)
	level.add_child(body)
	body.global_position = Vector2(center_x, floor_y - height * 0.5)
	return body


func _hero_noise(tag: StringName, n_type: NoiseEvent.NoiseType, pos: Vector2 = Vector2.INF) -> void:
	var ev := NoiseEvent.make(player.global_position if pos == Vector2.INF else pos, 400.0, 2.0, n_type, player)
	ev.tag = tag
	NoiseBus.emit_noise(ev)


func _tell_text(v: Node) -> String:
	var vis: ManifestVisual = v.get_node_or_null("Visual") as ManifestVisual
	if vis == null or vis.tell_label == null or not vis.tell_label.visible:
		return ""
	return vis.tell_label.text


func _state(v: EnemyBase) -> StringName:
	return v.state_machine.current.name if v.state_machine.current != null else &""


func _run() -> void:
	await _test_counter_dash()
	await _test_seismic()
	await _test_triangulation()
	_report()


# --- 1 counter_dash ---------------------------------------------------------------

func _test_counter_dash() -> void:
	await _new_level()
	var ph: EnemyBase = _spawn("echo_phantom", 200.0)
	await _frames(3, true)
	ph.face(-1)
	ph.state_machine.change_state(&"Chase", {"resume": true})
	await _frames(2, true)
	_check(_state(ph) == &"Chase", "counter_dash: echo_phantom is chasing at ~200 px (state %s)" % _state(ph))

	(player.get_node("PlayerMotor") as PlayerMotor).facing = -1  # hero dashes away from it
	var expected_x: float = player.global_position.x - EnemyBase.COUNTER_DASH_LEAD
	var x0: float = ph.global_position.x
	_hero_noise(&"dash", NoiseEvent.NoiseType.FOOTSTEP)
	await _frames(1, true)
	var atk_state: StVillainAttack = ph.state_machine.get_node("Attack") as StVillainAttack
	_check(_state(ph) == &"Attack" and bool(atk_state.attack.get("counter", false)), "counter_dash: the hero's dash triggers a counter-dash (state %s)" % _state(ph))
	_check(is_equal_approx(float(atk_state.attack.get("aim_x", 0.0)), expected_x),
			"counter_dash: aims at the predicted exit hero + facing x 96 (%.0f vs %.0f)" % [float(atk_state.attack.get("aim_x", 0.0)), expected_x])
	var tel: float = float(atk_state.attack.get("telegraph", 0.0))
	_check(tel >= 0.3 and is_equal_approx(tel, EnemyBase.COUNTER_DASH_TELL_TIME), "counter_dash: %.2f s wind-up (>= 0.3 s)" % tel)
	_check(_tell_text(ph) == "!", "counter_dash: shows the ! tell (got '%s')" % _tell_text(ph))
	var sprite: ManifestSprite = (ph.get_node("Visual") as ManifestVisual).sprite
	_check(sprite != null and str(sprite.get("_forced_tint")) == "warning", "counter_dash: red warning tint during the wind-up")
	_check(ph.facing == (1 if expected_x >= ph.global_position.x else -1), "counter_dash: faces the predicted exit")

	# Still winding up after 0.25 s, dashing by 0.5 s.
	await _frames(15, true)
	_check(atk_state.phase == StVillainAttack.Phase.TELEGRAPH, "counter_dash: still telegraphing at 0.25 s")
	await _frames(15, true)
	var moved: float = ph.global_position.x - x0
	_check(signf(moved) == signf(expected_x - x0) and absf(moved) > 40.0,
			"counter_dash: dashes toward the exit (moved %.0f px)" % moved)

	# A second dash while the phantom's dash is on cooldown is not countered.
	await _frames(60, true)
	ph.state_machine.change_state(&"Chase", {"resume": true, "force": true})
	await _frames(1, true)
	_hero_noise(&"dash", NoiseEvent.NoiseType.FOOTSTEP)
	await _frames(1, true)
	_check(not (_state(ph) == &"Attack" and bool(atk_state.attack.get("counter", false))), "counter_dash: needs its dash attack off cooldown")


# --- 2 seismic --------------------------------------------------------------------

func _test_seismic() -> void:
	await _new_level()
	var monk: EnemyBase = _spawn("seismic_monk", 260.0)
	_block(player.global_position.x + 130.0, 32.0, 128.0)  # wall between them
	await _frames(30)
	_check(monk.is_on_floor() and player.is_on_floor(), "seismic: both stand on the gallery floor")
	_check(monk._wall_between(player.global_position), "seismic: a wall blocks the line between them")
	var felt: Array = []
	monk.felt_vibration.connect(func(tag: StringName, _p: Vector2) -> void: felt.append(tag))

	_hero_noise(&"land", NoiseEvent.NoiseType.COMBAT)
	await _frames(2)
	_check(felt == [&"land"], "seismic: a landing on the same floor is felt through the wall (%s)" % str(felt))
	_check(_tell_text(monk) == EnemyBase.SEISMIC_TELL, "seismic: shows the ≋ tell (got '%s')" % _tell_text(monk))
	await _frames(10)
	_check(_state(monk) == &"Investigate", "seismic: goes to investigate the vibration (state %s)" % _state(monk))

	_hero_noise(&"heavy", NoiseEvent.NoiseType.COMBAT)
	await _frames(2)
	_check(felt.has(&"heavy"), "seismic: a heavy attack on the same floor is felt (%s)" % str(felt))

	# Control for the platform case below: same floor, same distance, felt again.
	felt.clear()
	monk._seismic_tell_at = -100.0
	_hero_noise(&"land", NoiseEvent.NoiseType.COMBAT)
	_check(felt.size() == 1, "seismic: control, felt again at 260 px")

	# A raised platform: the hero stands 64 px above the monk's floor.
	await _new_level()
	var monk2: EnemyBase = _spawn("seismic_monk", 260.0)
	var plat_x: float = player.global_position.x
	_block(plat_x, 128.0, 64.0)
	player.global_position = Vector2(plat_x, player.global_position.y - 90.0)
	player.velocity = Vector2.ZERO
	await _frames(40)
	var dy: float = absf(EnemyBase.feet_y(player) - EnemyBase.feet_y(monk2))
	_check(player.is_on_floor() and dy > EnemyBase.SEISMIC_MAX_DY, "seismic: hero stands on a platform %.0f px higher" % dy)
	var felt2: Array = []
	monk2.felt_vibration.connect(func(tag: StringName, _p: Vector2) -> void: felt2.append(tag))
	_hero_noise(&"land", NoiseEvent.NoiseType.COMBAT)
	_hero_noise(&"heavy", NoiseEvent.NoiseType.COMBAT)
	await _frames(5)
	_check(felt2.is_empty(), "seismic: nothing is felt from a different platform height (%s)" % str(felt2))
	_check(_state(monk2) != &"Investigate", "seismic: it does not come looking (state %s)" % _state(monk2))

	# Airborne: a dash in the air does not run through the floor.
	player.velocity = Vector2(0.0, -400.0)
	player.global_position.y -= 40.0
	await _frames(2)
	_hero_noise(&"dash", NoiseEvent.NoiseType.FOOTSTEP)
	await _frames(2)
	_check(felt2.is_empty(), "seismic: an airborne dash is not felt")


# --- 3 triangulation --------------------------------------------------------------

func _test_triangulation() -> void:
	await _new_level()
	var ph: EnemyBase = _spawn("echo_phantom", 320.0)
	ph.face(1)  # looking away: it can only hear
	await _frames(20)
	var spots: Array[Vector2] = []
	ph.triangulated.connect(func(s: Vector2) -> void: spots.append(s))
	var o1: Vector2 = player.global_position
	var o2: Vector2 = player.global_position + Vector2(-90.0, 0.0)

	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, o1)
	await _frames(45)  # sound travel (~0.45 s) + a beat
	_check(spots.is_empty() and ph.acoustic.size() == 1, "triangulation: one heard pulse is logged, nothing more")
	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, o2)
	var saw_tell: Array = [false]
	for i in 45:
		await _frames(1)
		if _tell_text(ph) == AcousticMemory.TELL:
			saw_tell[0] = true
	_check(spots == [o2], "triangulation: 2nd pulse 90 px away within 8 s gives the hero away (%s)" % str(spots))
	_check(saw_tell[0], "triangulation: shows the ◎ tell")
	_check(is_equal_approx(ph.awareness.value, 1.0) or ph.awareness.value > 0.9, "triangulation: awareness to max (%.2f)" % ph.awareness.value)
	var inv: StInvestigate = ph.state_machine.get_node("Investigate") as StInvestigate
	_check(_state(ph) == &"Investigate" and inv.target_pos == o2, "triangulation: investigates that exact origin (%s)" % str(inv.target_pos))
	_check(is_equal_approx(inv.speed_mult, AcousticMemory.INVESTIGATE_SPEED_MULT), "triangulation: at 1.25x speed")

	# Too far apart: no triangulation.
	await _new_level()
	var ph2: EnemyBase = _spawn("echo_phantom", 320.0)
	ph2.face(1)
	await _frames(20)
	var spots2: Array[Vector2] = []
	ph2.triangulated.connect(func(s: Vector2) -> void: spots2.append(s))
	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, player.global_position)
	await _frames(30)
	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, player.global_position + Vector2(-200.0, 0.0))
	await _frames(50)
	_check(spots2.is_empty(), "triangulation: pulses 200 px apart do not triangulate")

	# A lure heard between two pulses resets the evidence.
	await _new_level()
	var ph3: EnemyBase = _spawn("echo_phantom", 320.0)
	ph3.face(1)
	await _frames(20)
	var spots3: Array[Vector2] = []
	ph3.triangulated.connect(func(s: Vector2) -> void: spots3.append(s))
	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, player.global_position)
	await _frames(40)
	_hero_noise(&"lure", NoiseEvent.NoiseType.DECOY, player.global_position + Vector2(400.0, 0.0))
	await _frames(40)
	_hero_noise(&"", NoiseEvent.NoiseType.PULSE, player.global_position + Vector2(-40.0, 0.0))
	await _frames(50)
	_check(spots3.is_empty(), "triangulation: a lure between the pulses resets the log")


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_habits: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_habits: ", f)
		get_tree().quit(1)
