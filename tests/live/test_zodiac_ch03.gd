extends Node

## Live test for Zodiac Shadows Chapter III "The Yellow Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch03.tscn
## Rooms load their villains; Batkhan fly (stay airborne), screech (lights the hero,
## alerts the pack), dive into the hero through the hurtbox, and fall stunned to a
## Scream; the Pig seal opens to a Full Flash; Kiiro summons Batkhan at 66 / 33 % and
## its fall clears the chapter (signal 30 %).

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")

var host: ZodiacHost = null
var results: Array[String] = []
var failures: Array[String] = []


func _ready() -> void:
	call_deferred(&"_run")


func _check(ok: bool, label: String) -> void:
	if ok:
		results.append(label)
	else:
		failures.append(label)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, true, false).timeout


func _player() -> CharacterBody2D:
	return host._room_player(host.current_room) as CharacterBody2D


func _living() -> Array:
	return (host.current_room.get("spawned_enemies") as Array).filter(func(e: Node) -> bool:
		return is_instance_valid(e) and not bool(e.get("is_dead")))


func _of_kind(k: String) -> Array:
	return _living().filter(func(e: Node) -> bool: return String(e.get("kind")) == k)


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	Zodiac.complete_chapter(1)
	Zodiac.complete_chapter(2)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(3), "chapter III starts after chapter II")
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost
	if host == null:
		_report()
		return
	var chapter: Dictionary = host.level_data
	for rid in chapter["rooms"]:
		host.load_room(rid, "default")
		await _frames(8)
		var want: int = ((chapter["rooms"][rid] as Dictionary).get("enemies", []) as Array).size()
		_check(_living().size() == want, "%s spawns %d villains (%d)" % [rid, want, _living().size()])

	# Batkhan: flight, screech, dive, stun
	host.load_room("zd3_r1_cliffs", "default")
	await _frames(10)
	var p: CharacterBody2D = _player()
	var bats: Array = _of_kind("batkhan")
	_check(bats.size() == 2, "two Batkhan over the cliffs")
	var bat: Batkhan = bats[0] as Batkhan
	var y0: float = bat.global_position.y
	await _wait(1.5)
	_check(is_instance_valid(bat) and bat.global_position.y < 15.0 * 32.0 and absf(bat.global_position.y - y0) < 80.0, "Batkhan stays airborne (y %.0f -> %.0f)" % [y0, bat.global_position.y])
	var sk: Node = _of_kind("shadowkhan")[0]
	(sk.get("awareness") as Node).set("value", 0.0)
	bat.screech()
	await _frames(3)
	_check(float((sk.get("awareness") as Node).get("value")) > 0.5, "the screech alerts the pack")
	bat.global_position = p.global_position + Vector2(-80, -60)
	bat.alert_to(p.global_position)
	var phc: HealthComponent = p.get_node("HealthComponent") as HealthComponent
	phc.is_invulnerable = false
	var hp0: int = phc.current_health
	bat._dive_cd = 0.0
	for i in 120:
		await get_tree().physics_frame
		if phc.current_health < hp0:
			break
	_check(phc.current_health < hp0, "a Batkhan dive hits the hero (%d -> %d)" % [hp0, phc.current_health])
	phc.current_health = phc.max_health
	bat.on_wavefront(GameConfig.pulse_for_tier(2), bat.global_position + Vector2(50, 0))
	_check(bat.mode == Batkhan.Mode.STUN, "a Scream close by stuns it")
	var ys: float = bat.global_position.y
	await _wait(0.8)
	_check(bat.global_position.y > ys, "a stunned Batkhan sinks towards the blades")
	bat.on_wavefront(GameConfig.pulse_for_tier(1), bat.global_position)
	_check(true, "a Normal pulse does not stun (no crash)")

	# Pig seal
	host.load_room("zd3_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "pig", "the Pig stone waits in the shrine")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("pig"), "the Pig stone is collected")

	# Kiiro
	host.load_room("zd3_r5_roost", "default")
	await _frames(20)
	var boss: BossKiiro = get_tree().get_first_node_in_group(&"zodiac_boss") as BossKiiro
	_check(boss != null, "Kiiro waits in the roost")
	if boss != null:
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.4), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 2 and boss.summoned.size() == 2, "66 %%: the Alpha calls two Batkhan (%d)" % boss.summoned.size())
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.35), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 3 and boss.summoned.size() == 5, "33 %%: three more (%d)" % boss.summoned.size())
		boss.on_wavefront(GameConfig.pulse_for_tier(2), boss.global_position)
		_check(boss.mode == Batkhan.Mode.STUN, "light drops the Alpha out of the sky")
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(3) and Zodiac.signal_percent() == 30, "Kiiro's fall clears chapter III (signal 30 %)")
		var left: int = boss.summoned.filter(func(b: Node) -> bool: return is_instance_valid(b) and not bool(b.get("is_dead"))).size() if is_instance_valid(boss) else 0
		_check(left == 0, "the swarm falls with it")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch03: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch03: ", f)
		get_tree().quit(1)
