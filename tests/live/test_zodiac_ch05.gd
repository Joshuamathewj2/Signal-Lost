extends Node

## Live test for Zodiac Shadows Chapter V "The Blue Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch05.tscn
## Rooms load; Samuraikhan guard from the front until light cracks them (Scream close,
## Normal closer; Whisper never); the Horse seal; Ikazuki takes half damage armoured,
## full damage once light shatters the armour; phases summon; his fall clears (50 %).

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
	for c in [1, 2, 3, 4]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(5), "chapter V starts after chapter IV")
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

	host.load_room("zd5_r1_moat", "default")
	await _frames(8)
	var sam: Samuraikhan = _living().filter(func(e: Node) -> bool: return e is Samuraikhan).front() as Samuraikhan
	_check(sam != null and sam._shield_raised(), "a Samuraikhan guards from the front")
	sam.on_wavefront(GameConfig.pulse_for_tier(0), sam.global_position)
	_check(sam.cracked_left <= 0.0, "a Whisper does not crack the armour")
	sam.on_wavefront(GameConfig.pulse_for_tier(1), sam.global_position + Vector2(300, 0))
	_check(sam.cracked_left <= 0.0, "a Normal pulse from afar does not crack it")
	sam.on_wavefront(GameConfig.pulse_for_tier(1), sam.global_position + Vector2(120, 0))
	_check(sam.cracked_left > 0.0 and not sam._shield_raised(), "a Normal pulse close by cracks it: no guard")
	await _wait(3.3)
	_check(sam._shield_raised(), "the guard returns after 3 s")

	host.load_room("zd5_r3_armoury", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "horse", "the Horse stone waits in the armoury")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("horse"), "the Horse stone is collected")

	host.load_room("zd5_r5_hall", "default")
	await _frames(30)
	var boss: BossIkazuki = get_tree().get_first_node_in_group(&"zodiac_boss") as BossIkazuki
	_check(boss != null, "Ikazuki waits in his hall")
	if boss != null:
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		var h0: int = bhc.current_health
		bhc.is_invulnerable = false
		bhc.take_damage(4, Vector2.ZERO, &"test")
		_check(h0 - bhc.current_health == 2, "armoured: a 4-damage blow lands as 2 (%d)" % (h0 - bhc.current_health))
		boss.on_wavefront(GameConfig.pulse_for_tier(2), boss.global_position + Vector2(200, 0))
		_check(not boss.armoured(), "a Scream shatters the Shogun's armour")
		var h1: int = bhc.current_health
		bhc.is_invulnerable = false
		bhc.take_damage(4, Vector2.ZERO, &"test")
		_check(h1 - bhc.current_health == 4, "shattered: full damage (%d)" % (h1 - bhc.current_health))
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.3), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase >= 2 and boss.summoned.size() >= 1, "phase II: the guard is called (%d)" % boss.summoned.size())
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(5) and Zodiac.signal_percent() == 50, "the Shogun's fall clears chapter V (signal 50 pct)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch05: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch05: ", f)
		get_tree().quit(1)
