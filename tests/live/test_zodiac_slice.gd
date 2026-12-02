extends Node

## Live test for the Zodiac Shadows Chapter I vertical slice (docs/zodiac/), headless:
##   godot --headless --path . res://tests/live/test_zodiac_slice.tscn
## Checks: menu entry + campaign map + opening story (skip, remembered); ZodiacHost
## boot (Zodiac.active, talismans on the hero, v4 powers inert, stone bar on the HUD);
## Ox piercing stars; Snake hides the hero from a lit villain; Rooster hover and
## restore; all 12 stones fire; Full Flash unseals + collects the Rooster stone;
## reinforcement waves gate the room clear; Rairakku splits into clones and his fall
## clears the chapter (signal 10 %); leaving ends the run. Saves go to save_tests.cfg.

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


func _run() -> void:
	Zodiac.reset_progress()
	if Progression != null:
		Progression.reset_progress()
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)

	# 1. Menu + map + story
	var menu: Node = get_tree().get_first_node_in_group(&"main_menu")
	var zbtn: Button = menu.get_node_or_null("CenterContainer/VBoxContainer/ButtonGroup/ZodiacButton") as Button if menu != null else null
	_check(zbtn != null and zbtn.visible, "main menu shows ZODIAC SHADOWS")
	_check(menu.get_node_or_null("CenterContainer/VBoxContainer/ButtonGroup/Chapter3Button") != null, "classic Chapter III entry still there")
	menu.call("open_zodiac_map")
	await _frames(6)
	var map: ZodiacMap = get_tree().get_first_node_in_group(&"zodiac_map") as ZodiacMap
	_check(map != null and map._nodes.size() == 10, "campaign map has 10 mask nodes")
	var story: StoryPlayer = map.find_children("*", "StoryPlayer", true, false).front() as StoryPlayer if map != null and not map.find_children("*", "StoryPlayer", true, false).is_empty() else null
	_check(story != null, "opening story plays on the first visit")
	if story != null:
		story.advance()
		story.advance()
		story.skip()
		await _frames(3)
	_check(Zodiac.story_seen, "skipping the story remembers it as seen")
	_check(map.status(1) == "open" and map.status(2) == "locked", "chapter I open, chapter II locked")

	# 2. Boot chapter I
	SceneRouter.load_zodiac(1)
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost
	_check(host != null, "SceneRouter.load_zodiac boots a ZodiacHost")
	if host == null:
		_report()
		return
	_check(Zodiac.active and Zodiac.chapter == 1, "Zodiac run is active")
	_check(host.current_room_id == "zd1_r1_torii", "chapter starts at the Torii Gate")
	var p: CharacterBody2D = _player()
	var tc: TalismanController = TalismanController.of(p)
	_check(tc != null and tc.owned() == ["ox"], "hero carries the talisman controller with only the Ox")
	var pc: PowerController = PowerController.of(p)
	_check(pc != null and not pc.has_power("shield"), "v4 hidden powers are inert in Zodiac runs")
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	_check(hud != null and hud.find_child("StoneBar", true, false) != null, "stone bar is on the HUD")
	_check(_living().size() == 3, "torii pack of 3 Shadowkhan")

	# 3. Ox
	_check(tc.activate("ox") and Zodiac.effect("ox"), "Ox activates")
	var star := Shuriken.new()
	p.get_parent().add_child(star)
	_check(star.pierce == 3 and star.damage == 2, "Ox stars pierce 3 and hit for 2")
	star.queue_free()
	_check(PowerController.bonus_damage(p) >= 1, "Ox adds blade damage")
	_check(not tc.activate("ox"), "Ox cannot be re-used while recharging")
	tc.end("ox")

	# 3b. Real key presses reach the stones (keys 1-4 are also the v4 power actions)
	tc.ready_at.clear()
	tc.chi = tc.chi_max
	var key := InputEventKey.new()
	key.physical_keycode = KEY_1
	key.pressed = true
	Input.parse_input_event(key)
	await _frames(3)
	var key_up := key.duplicate() as InputEventKey
	key_up.pressed = false
	Input.parse_input_event(key_up)
	_check(tc.is_active("ox"), "pressing 1 fires the Ox talisman")
	tc.end("ox")

	# 4. Snake hides a lit hero
	tc.force_owned = true
	var sk: Node2D = _living()[0]
	sk.global_position = p.global_position + Vector2(60, 0)
	var vis: VisionComponent = sk.get("vision") as VisionComponent
	tc.chi = tc.chi_max
	_check(tc.activate("snake") and Zodiac.hero_hidden(), "Snake hides the hero")
	if vis != null:
		vis.is_spotted = false
		vis.close_sense = 200.0
		vis._check_vision()
		_check(not vis.is_spotted, "a villain at arm's length does not see the hidden hero")
	tc.end("snake")
	_check(not Zodiac.hero_hidden(), "the hero shows again when Snake ends")

	# 5. Rooster
	var st: FighterStats = tc._stats()
	var g0: float = st.gravity if st != null else 0.0
	tc.chi = tc.chi_max
	_check(tc.activate("rooster") and st != null and st.gravity < g0 * 0.2, "Rooster lowers gravity")
	tc.end("rooster")
	_check(st != null and is_equal_approx(st.gravity, g0), "gravity restored after Rooster")

	# 5b. Snake ghosts the sprite (and survives a hurt flash); Monkey shrinks and restores; Sheep snaps back on a hit
	var spr: Node2D = TalismanFx.hero_sprite(p)
	tc.chi = tc.chi_max
	tc.ready_at.clear()
	tc.activate("snake")
	await _frames(4)
	_check(spr != null and spr.self_modulate.a < 0.5, "Snake ghosts the hero sprite")
	tc.end("snake")
	await _frames(4)
	_check(spr != null and is_equal_approx(spr.self_modulate.a, 1.0), "the sprite is solid again after Snake")
	var sc0: Vector2 = spr.scale if spr != null else Vector2.ONE
	tc.chi = tc.chi_max
	tc.activate("monkey")
	_check(spr != null and spr.scale.x < sc0.x, "Monkey shrinks the hero")
	tc.end("monkey")
	_check(spr != null and spr.scale.is_equal_approx(sc0), "Monkey restores the hero's size")
	await _frames(20)
	tc.chi = tc.chi_max
	tc.ready_at.clear()
	if tc.activate("sheep"):
		var phc: HealthComponent = p.get_node("HealthComponent") as HealthComponent
		phc.is_invulnerable = false
		phc.take_damage(1, Vector2.ZERO, &"test")
		phc.heal(1)
		_check(not tc.is_active("sheep") and bool((p.get("motor") as Node).get("input_enabled")), "a hit on the body ends Sheep and frees the hero")
	else:
		_check(false, "Sheep could not start for the snap-back check")

	# 6. All twelve fire
	var fired: int = 0
	for id in Zodiac.stone_order:
		tc.chi = tc.chi_max
		tc.ready_at.clear()
		if id == "sheep" and not p.is_on_floor():
			await _frames(20)
		if tc.activate(id):
			fired += 1
		await _frames(2)
		tc.end(id)
	_check(fired == 12, "all 12 stones activate (%d)" % fired)
	_check(Zodiac.effects.is_empty(), "no effect left running")
	tc.force_owned = false

	# 7. Waves gate the clear
	var room: ZodiacRoom = host.current_room as ZodiacRoom
	var cleared: Array = [false]
	room.room_cleared.connect(func(_r: String) -> void: cleared[0] = true)
	for e in _living():
		_kill(e)
	await _frames(10)
	_check(room.next_wave == 1 and not cleared[0], "the reinforcement wave arrives before the room clears")
	for e in _living():
		_kill(e)
	await _frames(10)
	_check(cleared[0], "torii clears once the wave falls")

	# 8. Full Flash unseals the Rooster
	host.load_room("zd1_r2_lanterns", "default")
	await _frames(10)
	p = _player()
	var seals: Array = get_tree().get_nodes_in_group(&"talisman_seals")
	var seal: TalismanSeal = seals.front() as TalismanSeal if not seals.is_empty() else null
	_check(seal != null and seal.state == TalismanSeal.SealState.SEALED, "Lantern Hall holds a sealed talisman")
	host.do_full_flash(p.global_position)
	await _wait(2.6)
	_check(seal != null and seal.state == TalismanSeal.SealState.UNSEALED, "Full Flash unseals it")
	var alerted: int = 0
	for e in _living():
		if (e.get("vision") as VisionComponent) != null and float((e.get("awareness") as Node).get("value")) > 0.5:
			alerted += 1
	_check(alerted > 0, "the flash exposed the hero (%d villains alerted)" % alerted)
	if seal != null:
		p.global_position = seal.global_position + Vector2(0, -20)
		await _frames(10)
		seal.collect()
	_check(Zodiac.has_stone("rooster"), "the Rooster stone is collected and saved")
	var cfg := ConfigFile.new()
	cfg.load(Zodiac.save_path)
	_check((cfg.get_value("zodiac", "stones", []) as Array).has("rooster") and int(cfg.get_value("zodiac", "version", 0)) == 1, "[zodiac] save section written")
	_check(ZodiacHost.flash_threshold() > GameConfig.data.charge_full_time, "Full Flash needs a hold past full charge")

	# 9. Boss
	host.load_room("zd1_r5_sanctum", "default")
	await _frames(20)
	var boss: BossRairakku = get_tree().get_first_node_in_group(&"zodiac_boss") as BossRairakku
	_check(boss != null, "Rairakku waits in the sanctum")
	if boss != null:
		boss._shadow_split()
		await _frames(10)
		_check(boss.clones.size() >= 2, "Rairakku splits into shadow clones (%d)" % boss.clones.size())
		_kill(boss)
		await _wait(0.5)
		_check(host.completed, "his fall completes the chapter")
		_check(Zodiac.is_chapter_cleared(1) and Zodiac.signal_percent() == 10, "chapter I cleared, signal 10 %")
		var alive_clones: int = boss.clones.filter(func(c: Node) -> bool: return is_instance_valid(c) and not bool(c.get("is_dead"))).size() if is_instance_valid(boss) else 0
		_check(alive_clones == 0, "every clone dissolves with him")
	_check(map == null or not is_instance_valid(map) or map.status(2) != "open", "chapter II stays sealed until it is built")

	# 10. Outro card -> CONTINUE -> back on the campaign map (run ended)
	await _wait(3.2)
	var cards: Array = host.find_children("*", "ZodiacCard", true, false) if is_instance_valid(host) else []
	_check(cards.size() == 1 and (cards[0] as ZodiacCard).mode == "outro", "the outro card shows after the boss falls")
	if not cards.is_empty():
		(cards[0] as ZodiacCard).close()
	await _frames(12)
	_check(get_tree().get_first_node_in_group(&"zodiac_map") != null, "CONTINUE returns to the campaign map")
	_check(not Zodiac.active and Zodiac.effects.is_empty(), "leaving the chapter ends the Zodiac run")
	var map2: ZodiacMap = get_tree().get_first_node_in_group(&"zodiac_map") as ZodiacMap
	_check(map2 != null and map2.status(1) == "cleared", "the map shows chapter I broken")
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_slice: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_slice: ", f)
		get_tree().quit(1)
