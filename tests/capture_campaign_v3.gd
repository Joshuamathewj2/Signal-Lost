extends Node

## Campaign captures after the tri-color recolour (run WITH a window):
##   godot --path . res://tests/capture_campaign_v3.tscn
## For campaign levels 2, 3 and 8: moves the hero next to the first keycard
## door / keycard / pressure plate / vent / trap, fires a Scream and saves
## qa/shots/v3/campaign_level0N_<prop>.png (plus one shot at the spawn).

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OUT_DIR: String = "res://qa/shots/v3"
## level -> prop scripts to frame, in order of preference.
const PLAN: Dictionary = {
	# Levels 2 / 3: spawn shots only (their doors are too small to read in a close-up).
	2: [],
	3: [],
	8: ["pressure_plate.gd", "vent.gd", "door.gd", "trap_base.gd"],
}


func _ready() -> void:
	call_deferred(&"_run")


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _shot(file: String) -> void:
	await _frames(3)
	var img: Image = get_viewport().get_texture().get_image()
	if img != null:
		img.save_png(OUT_DIR + "/" + file)
		print("[CAPTURE] ", file)


func _scream(at: Vector2) -> void:
	var sonar: Node = get_tree().get_first_node_in_group(&"sonar_system")
	if sonar != null:
		sonar.call("spawn", GameConfig.pulses.get(&"scream"), at)


## First node under root whose script (or a base script) file ends with `file`.
func _find_prop(root: Node, file: String) -> Node2D:
	for n in root.find_children("*", "Node2D", true, false):
		var s: Script = n.get_script() as Script
		while s != null:
			if s.resource_path.ends_with("/" + file):
				return n as Node2D
			s = s.get_base_script()
	return null


func _calm(root: Node) -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		(e as Node).process_mode = Node.PROCESS_MODE_DISABLED
		(e as CanvasItem).visible = false


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(20)
	for lvl in PLAN:
		SceneRouter.load_level(lvl)
		await _frames(60)
		var root: Node = SceneRouter.current_level_root
		var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		if root == null or hero == null:
			continue
		_calm(root)
		_scream(hero.global_position)
		await _frames(24)
		await _shot("campaign_level%02d_spawn.png" % lvl)
		await _frames(120)
		for file in PLAN[lvl]:
			var prop: Node2D = _find_prop(root, file)
			if prop == null:
				continue
			# Cache the spot: pickups (keycard) free themselves when touched.
			var at: Vector2 = prop.global_position
			hero.global_position = at + Vector2(-80.0, -8.0)
			if "velocity" in hero:
				hero.set("velocity", Vector2.ZERO)
			await _frames(30)
			_scream(at + Vector2(-40.0, -20.0))
			await _frames(50)   # let the reveal reach full radius
			await _shot("campaign_level%02d_%s.png" % [lvl, file.get_basename()])
			await _frames(120)
	get_tree().paused = false
	get_tree().quit(0)
