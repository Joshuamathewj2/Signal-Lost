extends Node

## Live test for v4 "Overdrive" (docs/v4/V4_OVERDRIVE.md), headless:
##   godot --headless --path . res://tests/live/test_v4_overdrive.tscn
## Flat lit arena (test_villain_gallery). Checks:
##   villains   Sumo / Blade / Speedster / Electro spawn from VILLAIN_SCENES with
##              their Google Flow art; Sumo's ground wave runs along the floor and
##              hurts; Blade parries a blow on the same beat; Speedster sprints at
##              a heard sound; Electro is charged by a pulse and drops pillars
##   boss       THE LAST LISTENER: contract, talon slam, sound blade, Punishment
##              Echo, phase II Dead Air (the hero's pulse fails) + execution,
##              phase III False Death reforming on a pulse, stagger = double
##              damage, boss_defeated
##   powers     shield eats a hit, Iron Veil softens a hit, Colossus grows and
##              shrinks back, Arc Blaster beams a foe, resonance gates use
##   menu       hero turntable (8 views) left, menu options right
##   chapter    data/chapter3.json: Last Listener in the Sanctum, 4 reliquaries,
##              the four new villains placed
## Exit 0 = all checks pass. Optional (windowed only): `-- --shots=<dir>`.

const LEVEL_ROOT: PackedScene = preload("res://scenes/level/level_root.tscn")
const MAIN_MENU: PackedScene = preload("res://scenes/ui/main_menu.tscn")
const ARENA: String = "res://levels/test_villain_gallery.txt"

var level: Node2D = null
var player: CharacterBody2D = null
var results: Array[String] = []
var failures: Array[String] = []
var shots_dir: String = ""


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots=") and DisplayServer.get_name() != "headless":
			shots_dir = a.substr(8)
	call_deferred(&"_run")


func _shot(file: String, focus: Node2D = null) -> void:
	if shots_dir.is_empty():
		return
	var cam: Camera2D = get_viewport().get_camera_2d()
	if cam != null and focus != null and is_instance_valid(focus):
		cam.global_position = (player.global_position + focus.global_position) * 0.5 + Vector2(0.0, -40.0)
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


## Game-time wait: hit-stop and slow-motion stretch it exactly like the boss timers.
func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true, false).timeout


## Real-time wait (the Blade measures its beat in real milliseconds).
func _wait_real(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _hp(n: Node) -> int:
	return int((n.get_node("HealthComponent") as HealthComponent).current_health)


func _heal_player() -> void:
	var phc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
	phc.current_health = phc.max_health


func _spawn(kind: String, dx: float) -> Node2D:
	var cell := Vector2i(int((player.global_position.x + dx) / 32.0), 9)
	var e: Node2D = EntitySpawner.spawn_villain(kind, cell, level.get_node("Enemies") as Node2D, null)
	return e


func _hero_hitbox(dmg: int, poise: float) -> HitboxComponent:
	var hb := HitboxComponent.new()
	hb.damage = dmg
	hb.poise_damage = poise
	hb.collision_layer = 0
	hb.collision_mask = 0
	player.add_child(hb)
	return hb


func _villain_hitbox(dmg: int) -> VillainHitbox:
	var hb := VillainHitbox.new()
	hb.configure({"damage": dmg, "poise": 20.0, "knockback": 100.0})
	hb.collision_layer = 0
	hb.collision_mask = 0
	add_child(hb)
	return hb


func _hero_noise(pos: Vector2, type: NoiseEvent.NoiseType, radius: float, tag: StringName = &"") -> void:
	var ev := NoiseEvent.make(pos, radius, 1.4, type, player)
	ev.tag = tag
	NoiseBus.emit_noise(ev)


func _state(e: Node) -> StringName:
	var sm: StateMachine = e.get_node_or_null("StateMachine") as StateMachine
	return sm.current.name if sm != null and sm.current != null else &""


func _clear_enemies() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		if is_instance_valid(e):
			(e as Node).queue_free()
	await _frames(3)


func _run() -> void:
	await _test_menu()
	_test_chapter_data()
	level = LEVEL_ROOT.instantiate() as Node2D
	level.set("level_path", ARENA)
	add_child(level)
	await get_tree().process_frame
	player = get_tree().get_first_node_in_group(&"player") as CharacterBody2D
	var phc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
	phc.max_health = 99
	phc.current_health = 99
	phc.invulnerability_duration = 0.05
	await _frames(5)
	player.global_position.x = 600.0
	await _frames(10)

	await _test_villains()
	await _clear_enemies()
	await _test_powers()
	await _clear_enemies()
	await _test_boss()
	_report()


# --- Main menu ----------------------------------------------------------------------

func _test_menu() -> void:
	var menu: Control = MAIN_MENU.instantiate() as Control
	add_child(menu)
	await get_tree().process_frame
	var tt: HeroTurntable = menu.get_node_or_null("HeroTurntable") as HeroTurntable
	_check(tt != null, "menu: HeroTurntable on the title screen")
	var box: Control = menu.get_node_or_null("CenterContainer") as Control
	_check(box != null and box.anchor_left >= 0.4, "menu: options moved to the right (anchor_left %.2f)" % (box.anchor_left if box != null else -1.0))
	_check(menu.get_node_or_null("CenterContainer/VBoxContainer/ButtonGroup/PlayButton") != null, "menu: button paths unchanged")
	if tt != null:
		var a0: float = tt.angle
		var views: int = tt._a.sprite_frames.get_frame_count(HeroTurntable.ANIM) if tt._a.sprite_frames != null else 0
		_check(views == 8, "menu: turntable has 8 views (%d)" % views)
		await _frames(30)
		_check(tt.angle > a0, "menu: the hero turns (%.1f -> %.1f deg)" % [a0, tt.angle])
		tt.angle = 180.0 - 1.0
		await get_tree().process_frame
		await get_tree().process_frame
		_check(tt._a.frame == 4 or tt._b.frame == 4, "menu: the back view shows near 180 deg")
	await _shot_menu()
	menu.queue_free()
	await get_tree().process_frame


func _shot_menu() -> void:
	if shots_dir.is_empty():
		return
	for i in 3:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(shots_dir.path_join("v4_main_menu.png"))


# --- Chapter III data -------------------------------------------------------------

func _test_chapter_data() -> void:
	var d: Dictionary = DataLoader.load_json("res://data/chapter3.json")
	var rooms: Dictionary = d.get("rooms", {})
	var sanctum: Dictionary = rooms.get("ch3_room_06_sanctum", {})
	var boss_types: Array = (sanctum.get("enemies", []) as Array).map(func(e: Dictionary) -> String: return str(e["type"]))
	_check(boss_types == ["boss_listener"] and str(sanctum.get("boss_title", "")) == "THE LAST LISTENER",
			"chapter III: the Sanctum holds THE LAST LISTENER")
	var powers: Array[String] = []
	var kinds: Dictionary = {}
	for rid in rooms:
		for p in (rooms[rid] as Dictionary).get("props", []):
			if str((p as Dictionary).get("type", "")) == "power_cache":
				powers.append(str(p["power"]))
		for e in (rooms[rid] as Dictionary).get("enemies", []):
			kinds[str((e as Dictionary)["type"])] = true
	powers.sort()
	_check(powers == ["armour", "blaster", "colossus", "shield"], "chapter III: four reliquaries, one per power (%s)" % [powers])
	for k in ["sumo", "blade", "speedster", "electro"]:
		_check(kinds.has(k), "chapter III: %s is placed" % k)


# --- Villains --------------------------------------------------------------------------

func _test_villains() -> void:
	for kind in ["sumo", "blade", "speedster", "electro"]:
		var v: Node2D = _spawn(kind, 220.0)
		_check(v != null and v.is_in_group(&"enemies"), "%s: spawns via EntitySpawner" % kind)
		if v == null:
			continue
		await _frames(4)
		var vis: ManifestVisual = v.get_node_or_null("Visual") as ManifestVisual
		_check(vis != null and vis.sprite != null and vis.sprite.sprite_frames != null and vis.sprite.has_anim(&"idle"),
				"%s: Google Flow art loaded (idle)" % kind)
		v.queue_free()
		await _frames(2)

	# Sumo: ground wave runs along the floor and hurts a grounded hero.
	var sumo: EnemyBase = _spawn("sumo", 240.0) as EnemyBase
	await _frames(20)
	_check(sumo.is_hyper_armored(), "sumo: hyper-armoured")
	var hp0: int = _hp(player)
	sumo.call("_force_attack", "ground_wave", 0.3, {})
	await _wait(0.4)
	await _shot("v4_sumo_ground_wave.png", sumo)
	var waves: int = 0
	for c in level.get_node("Enemies").get_children():
		if c is GroundWave:
			waves += 1
	_check(waves == 1, "sumo: ground wave launched (%d)" % waves)
	await _frames(60)
	_check(_hp(player) < hp0, "sumo: the wave hurts a grounded hero (%d -> %d)" % [hp0, _hp(player)])
	sumo.queue_free()
	await _frames(30)

	# Blade: a blow on the same beat as the previous one is parried.
	var blade: EnemyBase = _spawn("blade", 30.0) as EnemyBase
	await _frames(10)
	var bsm: StateMachine = blade.get_node("StateMachine") as StateMachine
	bsm.change_state(&"Patrol")
	bsm.process_mode = Node.PROCESS_MODE_DISABLED  # hold it still: the parry is not taken mid-attack
	blade.face(-1 if player.global_position.x < blade.global_position.x else 1)
	var parried: Array = [false]
	blade.parried_rhythm.connect(func() -> void: parried[0] = true)
	var hb: HitboxComponent = _hero_hitbox(1, 10.0)
	var front := func() -> void: hb.global_position = blade.global_position + Vector2(float(blade.facing) * 10.0, 0.0)
	front.call()
	var first: bool = blade.intercept_hit(hb)
	await _wait_real(0.4)
	front.call()
	var second: bool = blade.intercept_hit(hb)
	await _wait_real(0.4)
	front.call()
	var third: bool = blade.intercept_hit(hb)
	_check(not first and not second and third and parried[0], "blade: the third blow on the same beat is parried (%s %s %s)" % [first, second, third])
	await _frames(2)
	_check(_state(blade) == &"Attack", "blade: answers the parry with an attack (%s)" % _state(blade))
	bsm.change_state(&"Patrol")
	await _wait_real(0.62)
	front.call()
	_check(not blade.intercept_hit(hb), "blade: an off-beat blow lands")
	hb.queue_free()
	blade.queue_free()
	await _frames(30)

	# Speedster: sprints at a heard sound.
	_heal_player()
	var sp: EnemyBase = _spawn("speedster", 300.0) as EnemyBase
	await _frames(20)
	_hero_noise(player.global_position, NoiseEvent.NoiseType.LAND, 200.0, &"land")
	await _frames(2)
	var sa: StVillainAttack = sp.get_node("StateMachine/Attack") as StVillainAttack
	_check(_state(sp) == &"Attack" and sa.attack.get("name", "") == "blur_dash", "speedster: echo sprint toward the sound (%s %s)" % [_state(sp), sa.attack.get("name", "")])
	await _shot("v4_speedster_sprint.png", sp)
	sp.queue_free()
	await _frames(30)

	# Electro: charged by a pulse, storm pillars land.
	_heal_player()
	var el: EnemyBase = _spawn("electro", 200.0) as EnemyBase
	await _frames(20)
	_hero_noise(player.global_position, NoiseEvent.NoiseType.PULSE, 200.0)
	await _frames(1)
	_check(el.is_charged(), "electro: a pulse within 300 px charges it")
	var hp1: int = _hp(player)
	el.call("_force_attack", "storm_pillars", 0.3, {})
	await _wait(0.45)
	var hazards: int = 0
	for c in level.get_node("Enemies").get_children():
		if c is BossHazard:
			hazards += 1
	_check(hazards == 3, "electro: three storm pillars (%d)" % hazards)
	await _shot("v4_electro_pillars.png", el)
	await _frames(90)
	_check(_hp(player) < hp1, "electro: a pillar strikes the hero (%d -> %d)" % [hp1, _hp(player)])
	el.queue_free()
	await _frames(20)


# --- Powers ---------------------------------------------------------------------------

func _test_powers() -> void:
	_heal_player()
	var pc: PowerController = PowerController.of(player)
	_check(pc != null, "powers: PowerController on the hero")
	if pc == null:
		return
	_check(not pc.activate("shield") or Progression.has_power("shield"), "powers: locked until a reliquary is found")
	pc.force_unlocked = true
	pc.resonance = PowerController.MAX_RESONANCE
	pc.power_denied.connect(func(id: String, why: String) -> void: print("  [power] denied ", id, ": ", why))

	# Echo Shield: eats one hit.
	_check(pc.activate("shield"), "shield: raised")
	var vh: VillainHitbox = _villain_hitbox(2)
	var hp0: int = _hp(player)
	(player.get_node("HurtboxComponent") as HurtboxComponent).receive_hit(vh)
	_check(_hp(player) == hp0 and not pc.is_active("shield"), "shield: the hit is eaten and the shield breaks")
	(player.get_node("HurtboxComponent") as HurtboxComponent).receive_hit(vh)
	_check(_hp(player) < hp0, "shield: only one hit")
	await _frames(10)

	# Iron Veil: a 2-damage hit costs 1.
	_heal_player()
	pc.resonance = PowerController.MAX_RESONANCE
	_check(pc.activate("armour"), "iron veil: suits up")
	await _frames(15)
	var hp1: int = _hp(player)
	var phc: HealthComponent = player.get_node("HealthComponent") as HealthComponent
	for i in 120:  # let the shield test's hurt i-frames run out
		if not phc.is_invulnerable:
			break
		await _frames(1)
	(player.get_node("HurtboxComponent") as HurtboxComponent).receive_hit(vh)
	_check(_hp(player) == hp1 - 1, "iron veil: 2 damage becomes 1 (%d -> %d)" % [hp1, _hp(player)])
	_check(PowerController.blocks_silent(player), "iron veil: no silent takedowns")
	await _shot("v4_power_armour.png", player)
	_check(not pc.activate("colossus"), "powers: one body power at a time")
	pc.active_left["armour"] = 0.01
	await _wait(0.1)
	_check(not pc.is_active("armour") and (player.get_node("Visual") as CanvasItem).visible, "iron veil: ends, hero sprite back")

	# Colossus: grows x2.2 and shrinks back.
	pc.resonance = PowerController.MAX_RESONANCE
	var cs: CollisionShape2D = player.get_node("CollisionShape2D") as CollisionShape2D
	var s0: Vector2 = cs.scale
	_check(pc.activate("colossus"), "colossus: grows")
	_check(is_equal_approx(cs.scale.x, s0.x * PowerController.GIANT_SCALE), "colossus: body x2.2")
	_check(PowerController.bonus_damage(player) == 1, "colossus: +1 weapon damage")
	await _frames(20)
	await _shot("v4_power_colossus.png", player)
	pc.active_left["colossus"] = 0.01
	await _wait(0.1)
	_check(cs.scale.is_equal_approx(s0), "colossus: shrinks back")
	vh.queue_free()

	# Arc Blaster: beam hits a foe in line for 3.
	await _frames(20)
	var dummy: EnemyBase = _spawn("electro", 160.0) as EnemyBase
	await _frames(20)
	(dummy.get_node("HealthComponent") as HealthComponent).invulnerability_duration = 0.0
	var motor: PlayerMotor = player.get("motor") as PlayerMotor
	if motor != null:
		motor.facing = 1 if dummy.global_position.x > player.global_position.x else -1
	var dhp: int = _hp(dummy)
	pc.resonance = PowerController.MAX_RESONANCE
	_check(pc.activate("blaster"), "blaster: reactor charges")
	await _wait(0.7)
	await _shot("v4_power_blaster.png", dummy)
	_check(_hp(dummy) <= dhp - 3, "blaster: beam deals 3 (%d -> %d)" % [dhp, _hp(dummy)])
	pc.resonance = 10.0
	_check(not pc.activate("shield"), "powers: denied without resonance")
	pc.force_unlocked = false


# --- The Last Listener ------------------------------------------------------------------

func _place(boss: BossListener, dx: float) -> void:
	boss.global_position = Vector2(player.global_position.x + dx, player.global_position.y - 50.0)
	boss.velocity = Vector2.ZERO
	boss.action = BossListener.Action.IDLE
	boss.cooldown = 99.0
	boss.modulate.a = 1.0
	await _frames(12)


func _damage_to(boss: BossListener, ratio: float) -> void:
	var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
	hc.take_damage(hc.current_health - int(floor(float(hc.max_health) * ratio)), Vector2.ZERO, &"test")


func _test_boss() -> void:
	_heal_player()
	player.global_position.x = 600.0
	await _frames(10)
	var boss: BossListener = _spawn("boss_listener", 120.0) as BossListener
	_check(boss != null, "listener: spawns via EntitySpawner")
	if boss == null:
		return
	await _frames(2)
	var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
	_check(boss.is_in_group(&"enemies") and boss.is_in_group(&"boss"), "listener: groups enemies + boss")
	_check(hc.max_health == 44, "listener: 44 HP (Leviathan 28, Curator 30)")
	_check(boss.sprite != null and boss.sprite.has_anim(&"talon") == false and boss.sprite.has_anim(&"slam"), "listener: Google Flow boss art loaded")
	await _wait(2.4)
	_check(boss.action != BossListener.Action.INTRO, "listener: intro ends")

	# Talon slam.
	await _place(boss, 70.0)
	var hp0: int = _hp(player)
	boss.start_attack("talon_slam")
	await _wait(0.95)
	await _shot("v4_listener_slam.png", boss)
	_check(_hp(player) < hp0, "listener: talon slam hurts (%d -> %d)" % [hp0, _hp(player)])
	await _frames(60)

	# Sound blade along the floor.
	_heal_player()
	await _place(boss, 260.0)
	var hp1: int = _hp(player)
	boss.start_attack("sound_blade")
	await _wait(0.7)
	var blades: int = 0
	for c in level.get_node("Enemies").get_children():
		if c is ManifestProjectile:
			blades += 1
	_check(blades >= 1, "listener: sound blade fired")
	await _shot("v4_listener_blade.png", boss)
	await _frames(70)
	_check(_hp(player) < hp1, "listener: the sound blade hits a grounded hero (%d -> %d)" % [hp1, _hp(player)])

	# Punishment Echo: a loud pulse is answered where it was made; a whisper is not.
	await _place(boss, 300.0)
	var echoes: Array = []
	boss.echo_punished.connect(func(p: Vector2) -> void: echoes.append(p))
	_hero_noise(player.global_position, NoiseEvent.NoiseType.PULSE, 43.0)
	_check(echoes.is_empty(), "listener: whispers go unpunished")
	_hero_noise(player.global_position, NoiseEvent.NoiseType.PULSE, 200.0)
	_check(echoes.size() == 1, "listener: Punishment Echo answers a loud pulse")
	var hp2: int = _hp(player)
	await _wait(1.0)
	_check(_hp(player) < hp2, "listener: standing where you pulsed hurts (%d -> %d)" % [hp2, _hp(player)])

	# Phase II: Dead Air + execution.
	_heal_player()
	_damage_to(boss, 0.66)
	await _frames(2)
	_check(boss.phase == 2, "listener: phase II at <= 66%")
	await _wait(1.6)
	await _place(boss, 200.0)
	boss.start_attack("dead_air")
	await _wait(0.8)
	_check(boss.is_jamming() and is_equal_approx(boss.jam_radius, BossListener.DEAD_AIR_RADIUS), "listener: Dead Air jams pulses (r 300)")
	var pcg: PulseCharger = player.get_node_or_null("PulseCharger") as PulseCharger
	if pcg != null:
		var failed: Array = [false]
		pcg.pulse_failed.connect(func() -> void: failed[0] = true, CONNECT_ONE_SHOT)
		pcg.cooldowns.clear()
		pcg.charge_time = 0.0
		pcg.call("_release_pulse")
		_check(failed[0], "listener: the hero's pulse dies in Dead Air")
	await _shot("v4_listener_dead_air.png", boss)
	await _place(boss, 220.0)
	var hp3: int = _hp(player)
	boss.start_attack("execution")
	await _frames(20)
	await _shot("v4_listener_tether.png", boss)
	await _frames(70)
	_check(_hp(player) < hp3, "listener: the Unheard Execution hits (%d -> %d)" % [hp3, _hp(player)])
	await _frames(60)

	# Phase III: False Death, reformed early by a pulse.
	_heal_player()
	_damage_to(boss, 0.33)
	await _frames(2)
	_check(boss.phase == 3 and boss.action == BossListener.Action.FALSE_DEATH, "listener: phase III opens with the False Death")
	_check(not boss.is_jamming(), "listener: Dead Air ends on the phase change")
	await _frames(20)
	_hero_noise(player.global_position, NoiseEvent.NoiseType.PULSE, 200.0)
	await _frames(4)
	_check(boss.action == BossListener.Action.TELEGRAPH and boss.attack.get("name", "") == "talon_slam",
			"listener: a pulse calls it back at once - behind you, slamming")
	await _shot("v4_listener_reform.png", boss)
	await _frames(90)

	# Stagger = double damage, then death.
	await _place(boss, 60.0)
	boss._on_staggered(2.0)
	var before: int = hc.current_health
	var hb: HitboxComponent = _hero_hitbox(2, 10.0)
	boss.intercept_hit(hb)
	_check(hc.current_health == before - 4, "listener: staggered hits deal double (%d -> %d)" % [before, hc.current_health])
	hb.queue_free()
	var defeated: Array = [false]
	boss.boss_defeated.connect(func() -> void: defeated[0] = true)
	hc.take_damage(hc.current_health, Vector2.ZERO, &"test")
	await _frames(3)
	_check(defeated[0], "listener: boss_defeated on death")


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_v4_overdrive: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_v4_overdrive: ", f)
		get_tree().quit(1)
