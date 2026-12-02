extends Node

## Screenshots of the Zodiac finale (windowed): godot --path . res://tests/capture_zodiac_finale.tscn
## qa/shots/zodiac/ch*_*.png: Minikhan swarm, a Mantiskhan pair, Torudo and his summons.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OUT: String = "res://qa/shots/zodiac/"


func _ready() -> void:
	call_deferred(&"_run")


func _wait(sec: float) -> void:
	await get_tree().create_timer(sec, true, false, true).timeout


func _shot(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path(OUT + name + ".png"))


func _lit(host: ZodiacHost, room: String, x: float, name: String) -> void:
	host.load_room(room, "default")
	await _wait(0.8)
	var p: Node2D = host._room_player(host.current_room)
	p.global_position.x = x * 32.0
	await _wait(0.3)
	TalismanFx.light_burst(p, p.global_position + Vector2(260, -40), 2, false)
	await _wait(0.6)
	await _shot(name)


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	for c in [1, 2, 3, 4, 5, 6, 7, 8, 9]:
		Zodiac.complete_chapter(c)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _wait(1.0)
	SceneRouter.load_zodiac(10)
	await _wait(1.5)
	var host: ZodiacHost = SceneRouter.current_level_root as ZodiacHost
	await _lit(host, "zd10_r3_hall", 14.0, "ch10_hall")
	await _lit(host, "zd10_r1_gate", 22.0, "ch10_gate")
	host.load_room("zd10_r5_throne", "default")
	await _wait(0.8)
	var p: Node2D = host._room_player(host.current_room)
	p.global_position.x = 16.0 * 32.0
	var boss: BossTorudo = get_tree().get_first_node_in_group(&"zodiac_boss") as BossTorudo
	if boss != null:
		boss.use_power()
		boss.use_power()
	TalismanFx.light_burst(p, p.global_position + Vector2(300, -40), 2, false)
	await _wait(0.8)
	await _shot("ch10_torudo")
	get_tree().quit(0)
