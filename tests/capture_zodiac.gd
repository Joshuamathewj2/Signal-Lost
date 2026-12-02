extends Node

## Screenshots of the Zodiac Shadows slice (windowed only):
##   godot --path . res://tests/capture_zodiac.tscn
## Writes qa/shots/zodiac/*.png: menu, story, map, card, torii room, full flash,
## lantern hall seal, boss split.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OUT: String = "res://qa/shots/zodiac/"


func _ready() -> void:
	call_deferred(&"_run")


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))
	print("shot ", name)


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _run() -> void:
	Zodiac.reset_progress()
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _wait(1.0)
	await _shot("01_menu")
	var menu: Node = get_tree().get_first_node_in_group(&"main_menu")
	menu.call("open_zodiac_map")
	await _wait(2.5)
	await _shot("02_story_panel1")
	var map: ZodiacMap = get_tree().get_first_node_in_group(&"zodiac_map") as ZodiacMap
	var sp: Array = map.find_children("*", "StoryPlayer", true, false)
	if not sp.is_empty():
		(sp[0] as StoryPlayer).advance()
		(sp[0] as StoryPlayer).advance()
		(sp[0] as StoryPlayer).advance()
		await _wait(1.5)
		await _shot("03_story_panel3")
		(sp[0] as StoryPlayer).skip()
	await _wait(0.6)
	await _shot("04_map")
	var card := ZodiacCard.new()
	card.chapter_id = 1
	map.add_child(card)
	await _wait(1.2)
	await _shot("05_intro_card")
	card.close()
	SceneRouter.load_zodiac(1)
	# Wait for the host itself (the first frames after a load can be slow on some GPUs).
	for i in 200:
		if SceneRouter.current_level_root is ZodiacHost:
			break
		await _wait(0.1)
	await _wait(1.0)
	var host: ZodiacHost = SceneRouter.current_level_root as ZodiacHost
	var p: Node2D = host._room_player(host.current_room)
	await _shot("06_torii")
	host.do_full_flash(p.global_position)
	await _wait(0.5)
	await _shot("07_full_flash")
	host.load_room("zd1_r2_lanterns", "default")
	await _wait(0.5)
	p = host._room_player(host.current_room)
	host.do_full_flash(p.global_position)
	await _wait(2.4)
	var seal: Node2D = get_tree().get_first_node_in_group(&"talisman_seals") as Node2D
	if seal != null:
		p.global_position = seal.global_position + Vector2(-60, -10)
	await _wait(0.6)
	await _shot("08_unsealed_rooster")
	var tc: TalismanController = TalismanController.of(p)
	tc.force_owned = true
	tc.activate("ox")
	tc.activate("pig")
	await _wait(0.3)
	await _shot("09_stones_active")
	host.load_room("zd1_r5_sanctum", "default")
	await _wait(0.8)
	var boss: BossRairakku = get_tree().get_first_node_in_group(&"zodiac_boss") as BossRairakku
	p = host._room_player(host.current_room)
	if boss != null:
		boss._shadow_split()
	TalismanFx.light_burst(p, p.global_position + Vector2(200, -20), 2, false)
	await _wait(0.7)
	await _shot("10_boss_split")
	host._on_boss_defeated("zd1_r5_sanctum")
	await _wait(5.0)
	await _shot("11_outro")
	get_tree().quit(0)
