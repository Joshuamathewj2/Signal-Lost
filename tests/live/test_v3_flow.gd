extends Node

## Live test (v3 lane A, integration): boots the real main scene and drives
## the player-facing flow: main menu -> CHAPTER III button -> the Nave loads
## with hero, HUD echo counter and props; a shrine request opens the Armory
## (pauses the tree, Esc is owned by it, closing unpauses); weapon swap works.
##   godot --headless --path . res://tests/live/test_v3_flow.tscn
## Exit 0 = all checks pass.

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
		await get_tree().process_frame


func _run() -> void:
	var main: Node = (load("res://scenes/main/main.tscn") as PackedScene).instantiate()
	main.name = "Main"
	get_tree().root.add_child(main)
	await _frames(10)

	var menu: MainMenu = get_tree().get_first_node_in_group(&"main_menu") as MainMenu
	_check(menu != null, "main menu is shown")
	if menu != null:
		var group: Node = menu.get_node("CenterContainer/VBoxContainer/ButtonGroup")
		_check(group.get_node_or_null("AtlasButton") == null and group.get_node_or_null("ArenaButton") == null, "dev tools are gone from the menu")
		for b in ["Chapter3Button", "ArmoryButton", "AwardsButton"]:
			_check(group.get_node_or_null(b) != null, "menu has %s" % b)
		(group.get_node("Chapter3Button") as Button).pressed.emit()
	for i in 120:
		await get_tree().process_frame
		if get_tree().get_first_node_in_group(&"player") != null and get_tree().get_first_node_in_group(&"chapter_host") != null:
			break
	await _frames(20)

	var host: Node = get_tree().get_first_node_in_group(&"chapter_host")
	_check(host != null and str(host.get("current_room_id")) == "ch3_room_01_nave", "CHAPTER III starts in the Nave (%s)" % (str(host.get("current_room_id")) if host != null else "no host"))
	var player: Node = get_tree().get_first_node_in_group(&"player")
	_check(player != null, "hero spawned")
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	_check(hud != null and hud.get("echo_label") != null, "HUD shows the echo counter")
	_check(get_tree().get_nodes_in_group(&"enemies").size() >= 2, "Nave villains spawned (%d)" % get_tree().get_nodes_in_group(&"enemies").size())

	# Weapon swap through the real input path.
	if player != null:
		var swap: WeaponSwapManager = player.get_node("WeaponSwapManager") as WeaponSwapManager
		var before: String = swap.get_weapon_id()
		var ev := InputEventAction.new()
		ev.action = &"weapon_swap"
		ev.pressed = true
		Input.parse_input_event(ev)
		await _frames(3)
		_check(swap.get_weapon_id() != before, "Q swaps weapon (%s -> %s)" % [before, swap.get_weapon_id()])

	# Shrine -> Armory overlay.
	Progression.open_armory(true)
	await _frames(5)
	var armory: Node = get_tree().get_first_node_in_group(&"modal_overlay")
	_check(armory is ArmoryMenu, "shrine opens the Armory")
	_check(get_tree().paused, "the Armory pauses the game")
	var pause_menu: Node = get_tree().root.find_child("PauseMenu", true, false)
	var esc := InputEventAction.new()
	esc.action = &"pause"
	esc.pressed = true
	Input.parse_input_event(esc)
	await _frames(5)
	_check(get_tree().get_first_node_in_group(&"modal_overlay") == null, "Esc closes the Armory")
	_check(pause_menu == null or not bool(pause_menu.get("is_paused")), "Esc did not also open the pause menu")
	_check(not get_tree().paused, "closing the Armory unpauses")

	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_v3_flow: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_v3_flow: ", f)
		get_tree().quit(1)
