extends Node

## Live test for Zodiac Shadows Chapter IV "The Green Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch04.tscn
## Rooms load their villains; Sumokhan carry the Sumo brain (floor wave attack); the Dog
## seal opens to a Full Flash; Midori's Mountain Quake leaves him winded (staggered),
## phases call Sumokhan away from the hero, and his fall clears the chapter (40 %).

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
	for c in [1, 2, 3]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(4), "chapter IV starts after chapter III")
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

	host.load_room("zd4_r1_gate", "default")
	await _frames(8)
	var smk: Node = _living().filter(func(e: Node) -> bool: return String(e.get("kind")) == "sumokhan").front()
	var atk: Dictionary = (smk.get("state_machine").get_node("Attack") as StVillainAttack).find_attack("ground_wave")
	_check(not atk.is_empty(), "Sumokhan stomp a wave along the floor")
	_check(int((smk.get_node("HealthComponent") as HealthComponent).max_health) >= 9, "Sumokhan are tough (9+ HP)")

	host.load_room("zd4_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "dog", "the Dog stone waits on the terrace")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("dog"), "the Dog stone is collected")

	host.load_room("zd4_r5_arena", "default")
	await _frames(30)
	var boss: BossMidori = get_tree().get_first_node_in_group(&"zodiac_boss") as BossMidori
	_check(boss != null, "Midori waits in the ring")
	if boss != null:
		boss._on_player_spotted(_player().global_position)
		await _frames(4)
		_check(boss.quakes == 1, "first sight: the Mountain Quake")
		await _wait(1.6)
		_check(String(boss.state_machine.current.name) == "Stagger", "the quake leaves him winded (%s)" % boss.state_machine.current.name)
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.4), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 2 and boss.summoned.size() == 1, "66%%: a Sumokhan joins (%d)" % boss.summoned.size())
		var hx: float = _player().global_position.x
		var far: bool = boss.summoned.all(func(s: Node2D) -> bool: return absf(s.global_position.x - hx) > 200.0)
		_check(far, "summons land away from the hero")
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(4) and Zodiac.signal_percent() == 40, "Midori's fall clears chapter IV (signal 40 %)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch04: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch04: ", f)
		get_tree().quit(1)
