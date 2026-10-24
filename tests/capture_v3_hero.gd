extends Node2D

## v3 lane A visual capture (run WITH a window, not headless):
##   godot --path . res://tests/capture_v3_hero.tscn
## Saves qa/shots/v3/hero_<weapon>.png (carried + striking, lit), the Armory,
## the Awards screen and the main menu.

const LEVEL_ROOT: PackedScene = preload("res://scenes/level/level_root.tscn")
const MAIN_MENU: PackedScene = preload("res://scenes/ui/main_menu.tscn")
const OUT_DIR: String = "res://qa/shots/v3"

var level: Node2D = null


func _ready() -> void:
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await _frames(4)
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(OUT_DIR + "/" + file)
		print("[CAPTURE] ", OUT_DIR, "/", file)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	level = LEVEL_ROOT.instantiate() as Node2D
	level.set("level_path", "res://levels/test_villain_gallery.txt")
	add_child(level)
	await _frames(6)
	var cm: CanvasModulate = level.get_node_or_null("CanvasModulate") as CanvasModulate
	if cm != null:
		cm.color = Color(0.55, 0.55, 0.55)
	var player: Player = get_tree().get_first_node_in_group(&"player") as Player
	player.global_position = Vector2(400, 311)
	var cam := Camera2D.new()
	cam.zoom = Vector2(9.0, 9.0)
	cam.global_position = Vector2(402, 296)
	add_child(cam)
	cam.make_current()
	var swap: WeaponSwapManager = player.get_node("WeaponSwapManager") as WeaponSwapManager
	var vis: PlayerVisual = player.get_node("Visual") as PlayerVisual
	for id in WeaponSwapManager.WEAPON_IDS:
		swap.set_weapon_id(id)
		vis.set_pose(&"idle")
		await _shot("hero_%s_carried.png" % id)
		vis.set_pose(&"attack_1")
		await _shot("hero_%s_strike.png" % id)

	# Overlays
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	var armory := ArmoryMenu.new()
	armory.from_shrine = true
	layer.add_child(armory)
	await _frames(10)
	await _shot("armory_shrine.png")
	armory.queue_free()
	var awards := AwardsMenu.new()
	layer.add_child(awards)
	await _frames(6)
	await _shot("awards.png")
	awards.queue_free()
	level.queue_free()
	var menu: Control = MAIN_MENU.instantiate() as Control
	layer.add_child(menu)
	await _frames(90)
	await _shot("main_menu.png")
	get_tree().quit(0)
