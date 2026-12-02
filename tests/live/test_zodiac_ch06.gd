extends Node

## Live test for Zodiac Shadows Chapter VI "The Orange Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch06.tscn
## Rooms load; a Squidkhan grab holds the hero (no movement, squeeze damage) and light
## breaks it (recoil + stagger); hidden or immortal heroes cannot be grabbed; the Monkey
## seal; Orenji grabs from far, phases summon, its fall clears the chapter (60 %).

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
	for c in [1, 2, 3, 4, 5]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(6), "chapter VI starts after chapter V")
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

	host.load_room("zd6_r1_cove", "default")
	await _frames(8)
	var p: CharacterBody2D = _player()
	var sq: Squidkhan = _living().filter(func(e: Node) -> bool: return e is Squidkhan).front() as Squidkhan
	sq.global_position = p.global_position + Vector2(70, 0)
	await _frames(2)
	sq.grab(p)
	var motor: Node = p.get("motor") as Node
	_check(sq.holding == p and not bool(motor.get("input_enabled")), "a Squidkhan grab holds the hero")
	var hc: HealthComponent = p.get_node("HealthComponent") as HealthComponent
	var hp0: int = hc.current_health
	await _wait(0.9)
	_check(hc.current_health < hp0, "the squeeze hurts (%d -> %d)" % [hp0, hc.current_health])
	hc.current_health = hc.max_health
	sq.on_wavefront(GameConfig.pulse_for_tier(1), p.global_position)
	_check(sq.holding == null and bool(motor.get("input_enabled")), "light makes it let go: the hero moves again")
	_check(String(sq.state_machine.current.name) == "Stagger", "...and it recoils (stagger)")
	var tc: TalismanController = TalismanController.of(p)
	tc.force_owned = true
	tc.chi = tc.chi_max
	tc.activate("snake")
	_check(not sq._grabbable(p), "a hidden hero cannot be grabbed")
	tc.end("snake")
	tc.chi = tc.chi_max
	tc.ready_at.clear()
	tc.activate("dog")
	_check(not sq._grabbable(p), "an immortal hero cannot be grabbed")
	tc.end("dog")

	host.load_room("zd6_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "monkey", "the Monkey stone waits in the shrine")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("monkey"), "the Monkey stone is collected")

	host.load_room("zd6_r5_abyss", "default")
	await _frames(30)
	var boss: BossOrenji = get_tree().get_first_node_in_group(&"zodiac_boss") as BossOrenji
	_check(boss != null and boss.grab_range > 150.0, "Orenji reaches far (%.0f px)" % (boss.grab_range if boss else 0.0))
	if boss != null:
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.4), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 2 and boss.summoned.size() == 1, "phase II calls a Squidkhan (%d)" % boss.summoned.size())
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(6) and Zodiac.signal_percent() == 60, "the Elder's fall clears chapter VI (signal 60 pct)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch06: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch06: ", f)
		get_tree().quit(1)
