extends Node

## Live test for Zodiac Shadows Chapter VII "The Black Mask", headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch07.tscn
## Rooms load (with tear puddles); a Crabkhan shell turns frontal blows (heavy too) but
## not rear ones, an Ox-heavy blow cracks it; a tear puddle slows the hero; the Rat seal;
## Kuro's tear rain floods the floor, phases summon, its fall clears the chapter (70 %).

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


## A fake hero blow from `side` (-1 left of the crab, 1 right).
func _blow(target: Node2D, side: float, heavy: bool) -> Area2D:
	var hb := HitboxComponent.new()
	hb.damage = 1
	hb.poise_damage = 60.0 if heavy else 10.0
	hb.set_meta(&"is_heavy", heavy)
	target.get_parent().add_child(hb)
	hb.global_position = target.global_position + Vector2(side * 30.0, 0.0)
	return hb


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	for c in [1, 2, 3, 4, 5, 6]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(7), "chapter VII starts after chapter VI")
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

	host.load_room("zd7_r1_shore", "default")
	await _frames(8)
	var crab: Crabkhan = _living().filter(func(e: Node) -> bool: return e is Crabkhan).front() as Crabkhan
	crab.face(1)
	var front_h := _blow(crab, 1.0, true)
	_check(crab.intercept_hit(front_h), "the shell turns a heavy frontal blow")
	var rear := _blow(crab, -1.0, false)
	_check(not crab.intercept_hit(rear), "a blow from behind gets through")
	var p: CharacterBody2D = _player()
	var tc: TalismanController = TalismanController.of(p)
	tc.force_owned = true
	tc.chi = tc.chi_max
	tc.activate("ox")
	var front_ox := _blow(crab, 1.0, true)
	crab.intercept_hit(front_ox)
	_check(crab.cracked_left > 0.0, "an Ox-heavy blow cracks the shell")
	_check(not crab.intercept_hit(_blow(crab, 1.0, false)), "a cracked shell turns nothing")
	tc.end("ox")
	var puddle: Node2D = crab.weep()
	_check(puddle != null and puddle.is_in_group(&"tear_puddles"), "a Crabkhan weeps a tear puddle")
	_check(get_tree().get_nodes_in_group(&"tear_puddles").size() >= 2, "the room has its own tear puddles too")

	# Slow: run through a room puddle vs dry floor.
	var room_puddle: Area2D = null
	for pd in get_tree().get_nodes_in_group(&"tear_puddles"):
		if float(pd.get("lifetime")) <= 0.0:
			room_puddle = pd as Area2D
	if room_puddle != null:
		p.global_position = room_puddle.global_position + Vector2(0, -20)
		await _frames(10)
		Input.action_press(&"move_right")
		await _frames(20)
		var wet_v: float = absf(p.velocity.x)
		Input.action_release(&"move_right")
		p.global_position = Vector2(5.0 * 32.0, room_puddle.global_position.y - 20.0)
		await _frames(10)
		Input.action_press(&"move_right")
		await _frames(20)
		var dry_v: float = absf(p.velocity.x)
		Input.action_release(&"move_right")
		_check(room_puddle.call("hero_inside") or wet_v < dry_v, "tears slow the hero (%.0f vs %.0f px/s)" % [wet_v, dry_v])
		_check(wet_v < dry_v * 0.9, "the slow is real (%.0f vs %.0f)" % [wet_v, dry_v])

	host.load_room("zd7_r3_shrine", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "rat", "the Rat stone waits in the shrine")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("rat"), "the Rat stone is collected")

	host.load_room("zd7_r5_lair", "default")
	await _frames(30)
	var boss: BossKuro = get_tree().get_first_node_in_group(&"zodiac_boss") as BossKuro
	_check(boss != null, "Kuro waits in its lair")
	if boss != null:
		var before: int = get_tree().get_nodes_in_group(&"tear_puddles").size()
		boss.rain()
		await _frames(2)
		_check(get_tree().get_nodes_in_group(&"tear_puddles").size() == before + 3, "tear rain floods the floor (+3 puddles)")
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.4), Vector2.ZERO, &"test")
		await _frames(4)
		_check(boss.phase == 2 and boss.summoned.size() == 1, "phase II calls a Crabkhan (%d)" % boss.summoned.size())
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		_check(host.completed and Zodiac.is_chapter_cleared(7) and Zodiac.signal_percent() == 70, "the Colossus falls: chapter VII cleared (signal 70 pct)")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch07: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch07: ", f)
		get_tree().quit(1)
