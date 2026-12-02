extends Node

## Regression checks for the agy core review (agy/review/T1_core_review.md), headless:
##   godot --headless --path . res://tests/live/test_zodiac_core_fixes.tscn
## One check (or more) per fixed finding; the number is the review's finding id.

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


func _kill(n: Node) -> void:
	var hc: HealthComponent = n.get_node_or_null("HealthComponent") as HealthComponent
	if hc != null and hc.is_alive():
		hc.is_invulnerable = false
		hc.take_damage(hc.current_health, Vector2.ZERO, &"test")


func _living() -> Array:
	return (host.current_room.get("spawned_enemies") as Array).filter(func(e: Node) -> bool:
		return is_instance_valid(e) and not bool(e.get("is_dead")))


func _boot() -> void:
	SceneRouter.load_zodiac(1)
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost


func _run() -> void:
	# 1. Corrupt [zodiac] values load safely and keep the starting stone.
	var cfg := ConfigFile.new()
	cfg.load(Zodiac.save_path)
	cfg.set_value("zodiac", "stones", 5)
	cfg.set_value("zodiac", "cleared", "oops")
	cfg.save(Zodiac.save_path)
	Zodiac.load_state()
	_check(Zodiac.stones == ["ox"] and Zodiac.cleared.is_empty(), "#1 corrupt save values load as defaults (Ox kept)")
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	if Progression != null:
		Progression.reset_progress()
	var echoes0: int = Progression.echoes if Progression != null else 0

	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)

	# 5. Reloading a chapter while one runs keeps the new run active.
	await _boot()
	SceneRouter.load_zodiac(1)
	await _wait(0.6)
	host = SceneRouter.current_level_root as ZodiacHost
	_check(host != null and Zodiac.active, "#5 a reloaded chapter keeps Zodiac.active")

	# 6. Chi carries through a door exactly; the bar keeps its name.
	var tc: TalismanController = TalismanController.of(_player())
	tc.activate("ox")
	var chi_before: float = tc.chi
	host.load_room("zd1_r2_lanterns", "from_torii")
	await _frames(4)
	var tc2: TalismanController = TalismanController.of(_player())
	_check(tc2 != null and absf(tc2.chi - chi_before) < 1.0, "#6 Chi carries through the door (%.1f -> %.1f)" % [chi_before, tc2.chi if tc2 != null else -1.0])
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	_check(hud.get_node_or_null("StoneBar") != null, "#6 the new room's bar is named StoneBar")
	_check(not Zodiac.effect("ox"), "#6 stones end at the door")

	# 8. Reinforcements hunt; 9. one wave per trigger.
	host.load_room("zd1_r3_court", "default")
	await _frames(10)
	var room: ZodiacRoom = host.current_room as ZodiacRoom
	_check(int((room.room_data.get("grid_size", [0])[0])) <= 48, "out-of-scope: Bell Courtyard fits the 48-wide validator")
	var alive: Array = _living()
	while alive.size() > 3:
		_kill(alive.pop_back())
		await _frames(2)
	alive = _living()
	_kill(alive[0])
	_kill(alive[1])
	await _frames(6)
	_check(room.next_wave == 1, "#9 two kills in one frame call one wave (next_wave %d)" % room.next_wave)
	var hunting: int = 0
	for e in _living():
		var st: Node = (e.get("state_machine") as StateMachine).current
		if st != null and String(st.name) != "Patrol":
			hunting += 1
	_check(hunting >= 3, "#8 the wave arrives hunting (%d not patrolling)" % hunting)

	# 7. Pausing stops the room and the talisman clock.
	tc = TalismanController.of(_player())
	tc.force_owned = true
	tc.chi = tc.chi_max
	tc.activate("rabbit")
	var cd0: float = tc.cooldown_left("rabbit")
	get_tree().paused = true
	await _wait(0.5)
	_check(not room.can_process(), "#7 the room pauses with the tree")
	_check(absf(tc.cooldown_left("rabbit") - cd0) < 0.05, "#7 talisman cooldowns stop while paused")
	get_tree().paused = false

	# 16. Rabbit + Monkey overlap restores correctly.
	var st0: FighterStats = tc._stats()
	var base_run: float = float(tc._base_stats.get("run_speed", st0.run_speed))
	tc.chi = tc.chi_max
	tc.activate("monkey")
	tc.end("monkey")
	_check(is_equal_approx(st0.run_speed, base_run * 1.8), "#16 Monkey ending keeps Rabbit's speed")
	tc.end("rabbit")
	_check(is_equal_approx(st0.run_speed, base_run), "#16 back to base speed")

	# 15. Dog survives a dash's short i-frames.
	tc.chi = tc.chi_max
	tc.ready_at.clear()
	tc.activate("dog")
	var phc: HealthComponent = _player().get_node("HealthComponent") as HealthComponent
	phc.start_invulnerability(0.2)
	await _wait(0.4)
	_check(_player().intercept_hit(Area2D.new()), "#15 Dog still turns blows aside after a dash")
	tc.end("dog")

	# 20. An unowned number key is denied, not swallowed by the v4 powers.
	tc.force_owned = false
	var denied: Array = []
	tc.stone_denied.connect(func(id: String, _r: String) -> void: denied.append(id))
	var key := InputEventKey.new()
	key.physical_keycode = KEY_5
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	key.pressed = false
	Input.parse_input_event(key)
	_check(denied.has("sheep"), "#20 pressing an unowned stone's key says NOT FOUND YET")

	# 11 / 13 / 14. Boss: hit before seeing you splits; Tiger kills once; clones in i-frames die with him.
	host.load_room("zd1_r5_sanctum", "default")
	await _frames(30)
	var boss: BossRairakku = get_tree().get_first_node_in_group(&"zodiac_boss") as BossRairakku
	var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
	bhc.take_damage(1, Vector2.ZERO, &"test")
	await _frames(4)
	_check(boss.phase >= 1 and boss.clones.size() > 0, "#11 hitting an unaware Rairakku still splits him")
	var clone: Node = boss.clones[0]
	var chc: HealthComponent = clone.get_node("HealthComponent") as HealthComponent
	chc.take_damage(1, Vector2.ZERO, &"test")
	_check(chc.is_invulnerable, "clone is in i-frames")
	var deaths: Array = []
	bhc.died.connect(func(c: StringName) -> void: deaths.append(c))
	tc = TalismanController.of(_player())
	tc.force_owned = true
	tc.chi = tc.chi_max
	tc.ready_at.clear()
	tc.activate("tiger")
	bhc.is_invulnerable = false
	bhc.current_health = 2
	bhc.take_damage(1, Vector2.ZERO, &"blade")
	await _frames(3)
	_check(deaths.size() == 1 and deaths[0] == &"blade", "#14 Tiger's double hit kills once, cause kept (%s)" % str(deaths))
	_check(not is_instance_valid(clone) or bool(clone.get("is_dead")), "#13 a clone in i-frames dies with Rairakku")

	# 24. Zodiac pays nothing into Classic Echoes.
	_check(Progression == null or Progression.echoes == echoes0, "#24 no Classic Echoes earned in Zodiac (%d -> %d)" % [echoes0, Progression.echoes if Progression != null else 0])

	# 4. Quitting mid-room never clears it.
	await _wait(3.5)
	var cards: Array = host.find_children("*", "ZodiacCard", true, false)
	if not cards.is_empty():
		(cards[0] as ZodiacCard).close()
	await _frames(12)
	await _boot()
	var cleared: Array = []
	host.seal_broken.connect(func(r: String, _n: int) -> void: cleared.append(r))
	host.current_room.connect("room_cleared", func(r: String) -> void: cleared.append(r))
	SceneRouter.return_to_main_menu()
	await _frames(6)
	_check(cleared.is_empty(), "#4 quitting to the menu does not clear the room")

	# 23. The map frees itself if the router refuses.
	var menu: Node = get_tree().get_first_node_in_group(&"main_menu")
	menu.call("open_zodiac_map")
	await _frames(4)
	var map: ZodiacMap = get_tree().get_first_node_in_group(&"zodiac_map") as ZodiacMap
	Zodiac.mark_intro_seen(1)
	SceneRouter.is_transitioning = true
	map.start_chapter(1)
	for c in map.find_children("*", "ZodiacCard", true, false):
		(c as ZodiacCard).close()   # the chapter / loading card
	SceneRouter.is_transitioning = false
	_check(not map._busy, "#23 the map is not stuck busy when the router refuses")
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_core_fixes: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_core_fixes: ", f)
		get_tree().quit(1)
