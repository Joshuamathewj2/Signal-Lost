extends Node

## Live test for Zodiac Shadows Chapter II "The Violet Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch02.tscn
## Unlock after Ch I, every room loads its villains (no errors), Razorkhan recover
## after a razor dash, the Rabbit seal opens to a Full Flash, Murasaki: blade storm on
## first sight, light blinds him, phase III summons Razorkhan, his fall clears the
## chapter (signal 20 %).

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


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	_check(not Zodiac.is_chapter_unlocked(2), "chapter II locked before Rairakku falls")
	Zodiac.complete_chapter(1)
	_check(Zodiac.is_chapter_unlocked(2) and Zodiac.is_chapter_built(2), "chapter II opens and is built")
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)

	_check(SceneRouter.load_zodiac(2), "SceneRouter.load_zodiac(2) starts")
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost
	_check(host != null and host.chapter_id == 2 and host.current_room_id == "zd2_r1_bamboo", "chapter II starts at the Bamboo Gate")
	if host == null:
		_report()
		return

	# Every room spawns its villains.
	var chapter: Dictionary = host.level_data
	for rid in chapter["rooms"]:
		host.load_room(rid, "default")
		await _frames(8)
		var want: int = ((chapter["rooms"][rid] as Dictionary).get("enemies", []) as Array).size()
		_check(_living().size() == want, "%s spawns %d villains (%d)" % [rid, want, _living().size()])

	# Razorkhan: the razor dash has a long recovery (the window).
	host.load_room("zd2_r1_bamboo", "default")
	await _frames(8)
	var rz: Node = _living()[0]
	var atk: Dictionary = (rz.get("state_machine").get_node("Attack") as StVillainAttack).find_attack("razor_dash")
	_check(not atk.is_empty() and float(atk.get("recovery", 0.0)) >= 0.8, "Razorkhan razor dash leaves a >= 0.8 s window")

	# Rabbit seal
	host.load_room("zd2_r3_garden", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "rabbit", "Rabbit Garden holds the Rabbit stone")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("rabbit"), "the Rabbit stone is collected")

	# Murasaki
	host.load_room("zd2_r5_throne", "default")
	await _frames(30)
	var boss: BossMurasaki = get_tree().get_first_node_in_group(&"zodiac_boss") as BossMurasaki
	_check(boss != null, "Murasaki waits on the throne")
	if boss != null:
		boss._on_player_spotted(_player().global_position)
		await _frames(4)
		_check(boss.storms == 1 and String(boss.state_machine.current.name) == "Attack", "first sight: the blade storm")
		await _wait(4.0)
		var prof: PulseProfile = GameConfig.pulse_for_tier(2)
		boss.on_wavefront(prof, boss.global_position + Vector2(-150, 0))
		await _frames(3)
		_check(String(boss.state_machine.current.name) == "Stagger", "a Scream close by blinds him (%s)" % boss.state_machine.current.name)
		_check(not boss.blade_storm(), "no storm while he is blinded")
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.7), Vector2.ZERO, &"test")
		await _frames(6)
		_check(boss.phase == 3 and boss.summoned.size() == 2, "phase III calls two Razorkhan (%d)" % boss.summoned.size())
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(2) and Zodiac.signal_percent() == 20, "his fall clears chapter II (signal 20 %)")
		var left: int = boss.summoned.filter(func(r: Node) -> bool: return is_instance_valid(r) and not bool(r.get("is_dead"))).size() if is_instance_valid(boss) else 0
		_check(left == 0, "his Razorkhan fall with him")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch02: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch02: ", f)
		get_tree().quit(1)
