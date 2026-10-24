extends Node

## Live test for THE CURATOR (Chapter III boss), headless:
##   godot --headless --path . res://tests/live/test_curator.tscn
## Flat lit arena (test_villain_gallery). Checks the contract (groups, signals,
## HealthComponent 30 HP), phase I Toll + Echo Choir (echoes are wave_reactive,
## a real sonar wavefront shatters them, a blade shatters them with a shriek),
## phase II Dead Air (group jammers, jam_radius 2000, the hero's pulse fails,
## Bell Rain + Silent Lunge hurt), phase III Borrowed Rhythm (jam ends, the
## hero's tagged inputs are replayed as waves with glyphs), stagger = double
## damage, boss_defeated on death. Exit 0 = all checks pass.
## Optional (windowed only): `-- --shots=<dir>` saves PNGs of each phase in the dark.

const LEVEL_ROOT: PackedScene = preload("res://scenes/level/level_root.tscn")
const ARENA: String = "res://levels/test_villain_gallery.txt"

var level: Node2D = null
var player: Node2D = null
var boss: BossCurator = null
var results: Array[String] = []
var failures: Array[String] = []
var shots_dir: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") and DisplayServer.get_name() != "headless":
			shots_dir = a.substr(8)
	call_deferred(&"_run")


func _shot(file: String) -> void:
	if shots_dir.is_empty():
		return
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null and boss != null:
		cam.global_position = (player.global_position + boss.global_position) * 0.5 + Vector2(0.0, -30.0)
	await get_tree().process_frame
	await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join(file))


func _check(ok: bool, label: String) -> void:
	if ok:
		results.append(label)
	else:
		failures.append(label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _player_hp() -> int:
	return int((player.get_node("HealthComponent") as HealthComponent).current_health)


func _hero_hitbox(dmg: int, poise: float) -> Area2D:
	var hb := VillainHitbox.new()
	hb.damage = dmg
	hb.poise_damage = poise
	player.add_child(hb)
	return hb


## Puts the boss `dx` px from the hero (same floor) and lets it idle.
func _place(dx: float) -> void:
	boss.global_position = Vector2(player.global_position.x + dx, player.global_position.y - 30.0)
	boss.velocity = Vector2.ZERO
	boss.action = BossCurator.Action.IDLE
	boss.cooldown = 99.0
	await _frames(12)


func _hero_tag(tag: StringName) -> void:
	var ev := NoiseEvent.make(player.global_position, 60.0, 0.4, NoiseEvent.NoiseType.COMBAT, player)
	ev.tag = tag
	NoiseBus.emit_noise(ev)


func _damage_to(ratio: float) -> void:
	var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
	hc.take_damage(hc.current_health - int(floor(float(hc.max_health) * ratio)), Vector2.ZERO, &"test")


func _run() -> void:
	level = LEVEL_ROOT.instantiate() as Node2D
	level.set("level_path", ARENA)
	add_child(level)
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group(&"player") as Node2D
	var phc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
	phc.max_health = 99
	phc.current_health = 99
	phc.invulnerability_duration = 0.05
	await _frames(5)
	player.global_position.x = 600.0
	await _frames(5)

	var cell := Vector2i(int((player.global_position.x + 90.0) / 32.0), 9)
	boss = EntitySpawner.spawn_villain("boss_curator", cell, level.get_node("Enemies") as Node2D, null) as BossCurator
	_check(boss != null, "curator: spawns via EntitySpawner.VILLAIN_SCENES")
	if boss == null:
		_report()
		return
	await _frames(2)
	var hc: HealthComponent = boss.get_node_or_null("HealthComponent") as HealthComponent
	_check(boss.is_in_group(&"enemies") and boss.is_in_group(&"boss"), "curator: groups enemies + boss")
	_check(hc != null and hc.max_health == 30, "curator: HealthComponent with 30 HP")
	_check(boss.has_signal(&"boss_defeated") and boss.has_signal(&"phase_changed"), "curator: boss_defeated + phase_changed signals")
	_check(not boss.is_in_group(&"jammers"), "curator: not jamming in phase I")
	await _frames(int(60 * 1.6))  # intro

	await _test_phase_one()
	await _test_phase_two()
	await _test_phase_three()
	await _test_stagger_and_death()
	_report()


func _test_phase_one() -> void:
	await _place(60.0)
	var hp0: int = _player_hp()
	boss.start_attack("toll")
	await _frames(70)
	_check(_player_hp() < hp0, "phase I: Toll hits the hero in front (%d -> %d)" % [hp0, _player_hp()])

	await _place(260.0)
	var spawned: Array = []
	boss.echoes_spawned.connect(func(list: Array) -> void: spawned.append_array(list), CONNECT_ONE_SHOT)
	boss.start_attack("echo_choir")
	await _frames(2)
	_check(spawned.size() == 2, "phase I: Echo Choir makes 2 echoes (got %d)" % spawned.size())
	if spawned.size() < 2:
		return
	var e1: CuratorEcho = spawned[0]
	var e2: CuratorEcho = spawned[1]
	_check(e1.is_in_group(&"wave_reactive") and e2.is_in_group(&"wave_reactive"), "phase I: echoes are wave_reactive")
	await _shot("curator_p1_echo_choir.png")
	# A real sonar pulse fired at the first echo shatters it through SonarSystem.
	var sonar: SonarSystem = get_tree().get_first_node_in_group(&"sonar_system") as SonarSystem
	var by_wave: Array = [false]
	e1.shattered.connect(func(_e: CuratorEcho, w: bool) -> void: by_wave[0] = w)
	if sonar != null:
		var prof: PulseProfile = GameConfig.pulse_for_tier(0).duplicate() as PulseProfile
		prof.reveal_radius = 60.0
		sonar.spawn(prof, e1.global_position)
	else:
		e1.on_wavefront(GameConfig.pulse_for_tier(0), e1.global_position)
	await _frames(20)
	_check(e1.is_shattered and by_wave[0], "phase I: a sonar wavefront shatters an echo (sonar=%s)" % str(sonar != null))
	# A blade shatters the other one with a shriek, no damage to anyone.
	var shrieks: Array = [0]
	var listen := func(ev: NoiseEvent) -> void:
		if ev.source == boss and ev.radius >= CuratorEcho.SHRIEK_RADIUS:
			shrieks[0] += 1
	NoiseBus.noise_emitted.connect(listen)
	var bhp: int = (boss.get_node("HealthComponent") as HealthComponent).current_health
	var hb: Area2D = _hero_hitbox(1, 10.0)
	_check(e2.receive_hit(hb) and e2.is_shattered, "phase I: a blade shatters an echo")
	NoiseBus.noise_emitted.disconnect(listen)
	_check(shrieks[0] >= 1, "phase I: the struck echo shrieks (alerts)")
	_check((boss.get_node("HealthComponent") as HealthComponent).current_health == bhp, "phase I: striking an echo deals no boss damage")
	hb.queue_free()
	await _frames(60 * 2)


func _test_phase_two() -> void:
	var phases: Array[int] = []
	boss.phase_changed.connect(func(n: int) -> void: phases.append(n))
	_damage_to(0.66)
	await _frames(2)
	_check(boss.phase == 2 and phases == [2], "phase II: reached at <= 66% HP")
	_check(boss.is_in_group(&"jammers") and is_equal_approx(boss.jam_radius, BossCurator.JAM_RADIUS), "phase II: joins jammers, jam_radius 2000")
	_check((boss.get_node("HurtboxComponent") as HurtboxComponent).is_invulnerable, "phase II: 1.4 s invulnerable on the change")
	await _frames(int(60 * 1.6))
	_check(not (boss.get_node("HurtboxComponent") as HurtboxComponent).is_invulnerable, "phase II: invulnerability ends")

	var pc: PulseCharger = player.get_node_or_null("PulseCharger") as PulseCharger
	if pc != null:
		var failed: Array = [false]
		pc.pulse_failed.connect(func() -> void: failed[0] = true, CONNECT_ONE_SHOT)
		pc.cooldowns.clear()
		pc.charge_time = 0.0
		pc.call("_release_pulse")
		_check(failed[0], "phase II: the hero's pulse fails (Dead Air)")

	await _place(160.0)
	boss.velocity.x = -60.0
	await _frames(28)
	await _shot("curator_p2_dead_air_step.png")
	await _place(160.0)
	var hp0: int = _player_hp()
	boss.start_attack("bell_rain")
	await _frames(3 + int(60 * 0.6))
	await _shot("curator_p2_bell_rain.png")
	_check(get_tree().get_nodes_in_group(&"curator_bells").size() == 3, "phase II: Bell Rain drops 3 bells")
	await _frames(int(60 * 1.2))
	_check(_player_hp() < hp0, "phase II: a bell lands on the hero (%d -> %d)" % [hp0, _player_hp()])

	await _place(150.0)
	var hp1: int = _player_hp()
	boss.start_attack("silent_lunge")
	await _frames(70)
	_check(_player_hp() < hp1, "phase II: Silent Lunge hits (%d -> %d)" % [hp1, _player_hp()])
	await _frames(60)


func _test_phase_three() -> void:
	await _place(140.0)
	_damage_to(0.33)
	await _frames(2)
	_check(boss.phase == 3, "phase III: reached at <= 33% HP")
	_check(not boss.is_in_group(&"jammers"), "phase III: the jam ends (left jammers)")
	await _frames(int(60 * 1.6))
	var pc: PulseCharger = player.get_node_or_null("PulseCharger") as PulseCharger
	if pc != null:
		var released: Array = [false]
		pc.pulse_released.connect(func(_p: PulseProfile, _o: Vector2) -> void: released[0] = true, CONNECT_ONE_SHOT)
		pc.cooldowns.clear()
		pc.charge_time = 0.0
		var bat: Node = player.get_node_or_null("Battery")
		if bat != null and bat.get("energy") != null:
			bat.set("energy", 100.0)
		pc.call("_release_pulse")
		_check(released[0], "phase III: the hero's pulse works again")
		await _frames(30)

	for tag in [&"attack", &"heavy", &"dash", &"attack", &"attack"]:
		_hero_tag(tag)
		await _frames(18)
	_check(boss.rhythm_log.size() == BossCurator.RHYTHM_LEN, "phase III: keeps the last 4 hero inputs (got %d)" % boss.rhythm_log.size())

	await _place(150.0)
	var seq: Array = []
	boss.rhythm_started.connect(func(s: Array) -> void: seq.append_array(s), CONNECT_ONE_SHOT)
	var hp0: int = _player_hp()
	var saw_low: Array = [false]
	var saw_tall: Array = [false]
	boss.start_attack("rhythm_replay")
	_check(seq == ["heavy", "dash", "light", "light"], "phase III: replays the last 4 inputs in order %s" % str(seq))
	var t: int = 0
	while t < 60 * 4:
		await _frames(1)
		t += 1
		for w in get_tree().get_nodes_in_group(&"rhythm_waves"):
			if (w as RhythmWave).mode == RhythmWave.Mode.LOW:
				saw_low[0] = true
			else:
				saw_tall[0] = true
		if t == 30:
			_check(boss.action == BossCurator.Action.TELEGRAPH, "phase III: 1.0 s glyph tell before the replay")
			await _shot("curator_p3_glyphs.png")
		if t == 80:
			await _shot("curator_p3_waves.png")
	_check(saw_low[0] and saw_tall[0], "phase III: light -> low wave, heavy -> tall wave")
	_check(_player_hp() < hp0, "phase III: the replay hurts a hero who stands still (%d -> %d)" % [hp0, _player_hp()])
	_check(boss.rhythm_log.is_empty(), "phase III: inputs are spent after a replay")


func _test_stagger_and_death() -> void:
	await _place(120.0)
	var pc: PoiseComponent = boss.get_node("PoiseComponent") as PoiseComponent
	pc.damage_poise(999.0)
	await _frames(2)
	_check(boss.action == BossCurator.Action.STAGGERED and boss.timer > 2.0, "stagger: poise break gives a 2.2 s window")
	var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
	var hp_before: int = hc.current_health
	var hb: Area2D = _hero_hitbox(1, 10.0)
	(boss.get_node("HurtboxComponent") as HurtboxComponent).receive_hit(hb)
	_check(hc.current_health == hp_before - 2, "stagger: hits deal double damage (%d -> %d)" % [hp_before, hc.current_health])

	var defeated: Array = [false]
	boss.boss_defeated.connect(func() -> void: defeated[0] = true)
	hc.take_damage(99, Vector2.ZERO, &"test")
	await _frames(10)
	_check(defeated[0], "death: boss_defeated emitted")
	_check(get_tree().get_nodes_in_group(&"jammers").is_empty(), "death: no jammer left behind")


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_curator: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_curator: ", f)
		get_tree().quit(1)
