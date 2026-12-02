extends Node

## Live test for Zodiac Shadows Chapter VIII "The Hundred Legs", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch08.tscn
## Rooms load (with fish lures); a latched Minikhan drains the pulse battery and one
## blow knocks it off; a fish lure pulls every Minikhan off the hero; the Sheep seal;
## Mosugurin breeds (capped), drains light in its aura, stops to eat a fish (stagger),
## and its fall clears the chapter (80 %).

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
	for c in [1, 2, 3, 4, 5, 6, 7]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(8), "chapter VIII starts after chapter VII")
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
		_check(get_tree().get_nodes_in_group(&"fish_lures").size() == 1, "%s keeps a fish lure" % rid)

	host.load_room("zd8_r1_marsh", "default")
	await _frames(8)
	var p: CharacterBody2D = _player()
	var bat: Node = p.get_node("Battery")
	var minis: Array = _living().filter(func(e: Node) -> bool: return e is Minikhan)
	var m: Minikhan = minis[0] as Minikhan
	m.latch(p)
	bat.set("energy", 100.0)
	await _wait(1.0)
	_check(float(bat.get("energy")) < 92.0, "a latched Minikhan eats the battery (%.0f)" % float(bat.get("energy")))
	var m2: Minikhan = minis[1] as Minikhan
	m2.latch(p)
	var lure: Node = get_tree().get_first_node_in_group(&"fish_lures")
	(lure as Node2D).global_position = p.global_position + Vector2(-200, 0)
	_check(lure.call("bait"), "the fish lure baits")
	await _frames(3)
	_check(m.latched_to == null and m2.latched_to == null, "the fish pulls every Minikhan off the hero")
	var x0: float = m.global_position.x
	await _wait(0.6)
	_check(m.global_position.x < x0, "...and they run for the bait")
	_check(not lure.call("bait"), "the lure needs time to refill")
	var hc: HealthComponent = m.get_node("HealthComponent") as HealthComponent
	_check(hc.max_health <= 2, "one or two blows knock a Minikhan out (%d HP)" % hc.max_health)

	host.load_room("zd8_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "sheep", "the Sheep stone waits in the shrine")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("sheep"), "the Sheep stone is collected")

	host.load_room("zd8_r5_pit", "default")
	await _frames(30)
	var boss: BossMosugurin = get_tree().get_first_node_in_group(&"zodiac_boss") as BossMosugurin
	_check(boss != null, "Mosugurin waits in the pit")
	if boss != null:
		_check(boss.breed() == 3, "it breeds a clutch of three")
		for i in 4:
			boss.breed()
		_check(boss.brood.size() <= BossMosugurin.BROOD_CAP, "the brood is capped (%d)" % boss.brood.size())
		p = _player()
		bat = p.get_node("Battery")
		p.global_position = boss.global_position + Vector2(-120, 0)
		bat.set("energy", 100.0)
		await _wait(1.0)
		_check(float(bat.get("energy")) < 96.0, "its aura eats light (%.0f)" % float(bat.get("energy")))
		boss.on_fish_lure(boss.global_position, 7.0)
		await _frames(2)
		_check(String(boss.state_machine.current.name) == "Stagger", "a fish stops it to eat (stagger)")
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(8) and Zodiac.signal_percent() == 80, "the Hundred-Legs fall: chapter VIII cleared (signal 80 pct)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch08: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch08: ", f)
		get_tree().quit(1)
