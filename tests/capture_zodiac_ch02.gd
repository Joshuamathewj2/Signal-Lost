extends Node

## Screenshots of Zodiac Chapter II (windowed): godot --path . res://tests/capture_zodiac_ch02.tscn
## qa/shots/zodiac/ch02_*.png: Razorkhan pack lit by a pulse, Murasaki and his summons.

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


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	Zodiac.complete_chapter(1)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _wait(1.0)
	SceneRouter.load_zodiac(2)
	await _wait(1.5)
	var host: ZodiacHost = SceneRouter.current_level_root as ZodiacHost
	var p: Node2D = host._room_player(host.current_room)
	p.global_position.x = 14.0 * 32.0
	await _wait(0.4)
	TalismanFx.light_burst(p, p.global_position + Vector2(200, -40), 2, false)
	await _wait(0.6)
	await _shot("ch02_razorkhan")
	host.load_room("zd2_r5_throne", "default")
	await _wait(0.8)
	p = host._room_player(host.current_room)
	var boss: BossMurasaki = get_tree().get_first_node_in_group(&"zodiac_boss") as BossMurasaki
	if boss != null:
		var hc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		hc.take_damage(int(hc.max_health * 0.7), Vector2.ZERO, &"shot")
	TalismanFx.light_burst(p, p.global_position + Vector2(300, -40), 2, false)
	await _wait(0.7)
	await _shot("ch02_murasaki")
	get_tree().quit(0)
