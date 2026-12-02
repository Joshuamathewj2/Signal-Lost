extends Node

## Live test for Zodiac Shadows Chapter IX "The Mantis Tribe", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch09.tscn
## Rooms load; Mantiskhan pair up (one flanker each pair); a pair on opposite sides of
## the hero snaps a pincer together; the Dragon seal; Aka calls an escort that pairs
## with her and replaces it, a pair joins at 50 %, her fall clears the chapter (90 %).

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
	for c in [1, 2, 3, 4, 5, 6, 7, 8]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(9), "chapter IX starts after chapter VIII")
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

	host.load_room("zd9_r1_forest", "default")
	await _frames(10)
	var mants: Array = _living().filter(func(e: Node) -> bool: return e is Mantiskhan)
	_check(mants.size() >= 2, "Mantiskhan in the forest (%d)" % mants.size())
	var a: Mantiskhan = mants[0] as Mantiskhan
	var b: Mantiskhan = a.partner
	_check(b != null and b.partner == a and a.is_flanker != b.is_flanker, "they pair up: one flanker, one front")
	if b != null:
		var p: CharacterBody2D = _player()
		a.global_position = p.global_position + Vector2(-70, 0)
		b.global_position = p.global_position + Vector2(70, 0)
		var flanker: Mantiskhan = a if a.is_flanker else b
		_check(flanker._flanking(p), "a pair on both sides of the hero is flanking")
		var fired: Array = []
		flanker.pincer.connect(func() -> void: fired.append(true))
		(a.get("awareness") as Node).set("value", 1.0)
		(b.get("awareness") as Node).set("value", 1.0)
		a._pincer_cd = 0.0
		b._pincer_cd = 0.0
		await _frames(3)
		_check(not fired.is_empty(), "the pair snaps a pincer")
		_check(String(a.state_machine.current.name) == "Attack" and String(b.state_machine.current.name) == "Attack", "both strike at once")

	host.load_room("zd9_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "dragon", "the Dragon stone waits in the shrine")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("dragon"), "the Dragon stone is collected")

	host.load_room("zd9_r5_court", "default")
	await _frames(30)
	var boss: BossAka = get_tree().get_first_node_in_group(&"zodiac_boss") as BossAka
	_check(boss != null, "Aka waits in her court")
	if boss != null:
		var esc: Node2D = boss.call_escort()
		await _frames(3)
		_check(esc != null and boss.partner == esc and (esc as Mantiskhan).is_flanker, "she calls a flanking escort")
		var ehc: HealthComponent = esc.get_node("HealthComponent") as HealthComponent
		ehc.is_invulnerable = false
		ehc.take_damage(ehc.current_health, Vector2.ZERO, &"test")
		boss.opened = true
		boss._escort_t = BossAka.ESCORT_RESPAWN
		await _frames(4)
		_check(boss.partner != null and boss.partner != esc and is_instance_valid(boss.partner), "a fallen escort is replaced")
		var n0: int = boss.summoned.size()
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.6), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 2 and boss.summoned.size() == n0 + 2, "at half health a pair joins")
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(9) and Zodiac.signal_percent() == 90, "the Queen falls: chapter IX cleared (signal 90 pct)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch09: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch09: ", f)
		get_tree().quit(1)
