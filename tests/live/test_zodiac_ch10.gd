extends Node

## Live test for Zodiac Shadows Chapter X "The Masked King" (the finale), headless:
##   godot --headless --path . res://tests/live/test_zodiac_ch10.tscn
## Rooms load with mixed elites; the Tiger seal waits in room 4; Torudo's Shield of
## Nine turns two thirds of every blow until the Tiger runs (then blows land twice);
## he cycles all nine generals' powers, keeps summons capped, drains light, speeds up
## at 66 % / 33 %, and his fall takes his shadows with him and clears the campaign.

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
	for c in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	_check(SceneRouter.load_zodiac(10), "chapter X starts after chapter IX")
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost
	if host == null:
		_report()
		return
	var chapter: Dictionary = host.level_data
	var kinds: Dictionary = {}
	for rid in chapter["rooms"]:
		host.load_room(rid, "default")
		await _frames(8)
		var want: int = ((chapter["rooms"][rid] as Dictionary).get("enemies", []) as Array).size()
		_check(_living().size() == want, "%s spawns %d villains (%d)" % [rid, want, _living().size()])
		for en in (chapter["rooms"][rid] as Dictionary).get("enemies", []):
			kinds[str(en["type"])] = true
		for w in (chapter["rooms"][rid] as Dictionary).get("waves", []):
			for en in (w as Dictionary)["enemies"]:
				kinds[str(en["type"])] = true
	var every: Array = ["shadowkhan_elite", "razorkhan_elite", "batkhan", "sumokhan", "samuraikhan", "squidkhan",
			"crabkhan", "minikhan", "mantiskhan", "mantiskhan_spitter"]
	_check(every.all(func(k: String) -> bool: return kinds.has(k)), "every general's Shadowkhan returns in the finale")

	host.load_room("zd10_r4_stair", "default")
	await _frames(8)
	var seal: TalismanSeal = get_tree().get_first_node_in_group(&"talisman_seals") as TalismanSeal
	_check(seal != null and seal.stone_id == "tiger", "the Tiger stone waits on the stair")
	host.do_full_flash(_player().global_position)
	await _wait(2.4)
	if seal != null:
		seal.collect()
	_check(Zodiac.has_stone("tiger"), "the Tiger stone is collected")

	host.load_room("zd10_r5_throne", "default")
	await _frames(30)
	var boss: BossTorudo = get_tree().get_first_node_in_group(&"zodiac_boss") as BossTorudo
	_check(boss != null, "Torudo waits on his throne")
	if boss != null:
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.is_invulnerable = false
		Zodiac.effects.erase("tiger")
		_check(boss.shield_whole(), "the Shield of Nine is whole without the Tiger")
		var h0: int = bhc.current_health
		bhc.take_damage(6, Vector2.ZERO, &"test")
		_check(h0 - bhc.current_health == 2, "the shield turns two thirds of a blow (%d of 6)" % (h0 - bhc.current_health))
		bhc.is_invulnerable = false
		Zodiac.effects["tiger"] = true
		_check(not boss.shield_whole(), "the Tiger's balance shatters the shield")
		h0 = bhc.current_health
		bhc.take_damage(3, Vector2.ZERO, &"test")
		_check(h0 - bhc.current_health == 6, "with the Tiger every blow lands twice (%d of 3)" % (h0 - bhc.current_health))
		Zodiac.effects.erase("tiger")
		bhc.is_invulnerable = false

		var names: Array = []
		for i in 9:
			names.append(boss.use_power())
			await _frames(2)
		_check(names == BossTorudo.POWERS, "he cycles all nine generals' powers in turn")
		_check(boss.summoned.size() <= BossTorudo.SUMMON_CAP and boss.summoned.size() >= 3, "his summons stay capped (%d)" % boss.summoned.size())
		var puddles: int = boss.get_parent().get_children().filter(func(n: Node) -> bool:
			return n.get_script() != null and String((n.get_script() as Script).resource_path).ends_with("tear_puddle.gd")).size()
		_check(puddles >= 3, "the black tears fall (%d puddles)" % puddles)
		var p: CharacterBody2D = _player()
		var bat: Node = p.get_node("Battery")
		while boss.used.back() != "drain":
			boss.use_power()
		bat.set("energy", 100.0)
		await _wait(1.0)
		_check(float(bat.get("energy")) < 92.0, "the hungry dark eats his light (%.0f)" % float(bat.get("energy")))

		Zodiac.effects["tiger"] = true
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.current_health * 0.2), Vector2.ZERO, &"test")
		await _frames(2)
		_check(boss.phase == 2, "at two thirds he roars (phase %d)" % boss.phase)
		bhc.is_invulnerable = false
		bhc.take_damage(int(bhc.max_health * 0.2), Vector2.ZERO, &"test")
		await _frames(2)
		_check(boss.phase == 3, "at one third every shadow is loosed (phase %d)" % boss.phase)
		var minions: Array = boss.summoned.duplicate()
		bhc.is_invulnerable = false
		bhc.take_damage(bhc.current_health, Vector2.ZERO, &"test")
		await _wait(0.5)
		Zodiac.effects.erase("tiger")
		_check(minions.all(func(s: Node) -> bool: return not is_instance_valid(s) or bool(s.get("is_dead"))), "his shadows fall with him")
		_check(host.completed and Zodiac.is_chapter_cleared(10) and Zodiac.signal_percent() == 100, "the Masked King falls: signal restored (100 pct)")
		_check(Zodiac.ending_due() and (Zodiac.campaign.get("ending", []) as Array).size() >= 3, "the ending story is due once")
		Zodiac.mark_ending_seen()
		_check(not Zodiac.ending_due(), "...and only once")
	SceneRouter.return_to_main_menu()
	await _frames(4)
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_ch10: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_ch10: ", f)
		get_tree().quit(1)
