extends Node

## Chapter III + background captures (run WITH a window, not headless):
##   godot --path . res://tests/capture_chapter3.tscn
## Saves qa/shots/v3/: each Cathedral room dark and after a Scream, close-ups of
## the gimmicks (dead zone, bells + gate, exposed ghost ledges, the Lung
## exhaling, the ringing bridge, shrine + caches), and a Chapter II room with
## the new megacity background.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OUT_DIR: String = "res://qa/shots/v3"
const JSON_PATH: String = "res://data/chapter3.json"

var host: PlaygroundHost = null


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


func _hero() -> Node2D:
	return host._room_player(host.current_room)


func _pulse(tier: StringName, at: Variant = null) -> void:
	var p: Node2D = _hero()
	var prof: PulseProfile = GameConfig.pulses.get(tier)
	var origin: Vector2 = (at as Vector2) if at != null else p.global_position
	var sonar: Node = get_tree().get_first_node_in_group(&"sonar_system")
	if sonar != null and prof != null:
		sonar.call("spawn", prof, origin)


func _put_hero(tile: Vector2i) -> void:
	var p: Node2D = _hero()
	p.global_position = Vector2((tile.x + 0.5) * 32.0, (tile.y + 1.0) * 32.0)
	if "velocity" in p:
		p.set("velocity", Vector2.ZERO)
	var rig: Node2D = host.current_room.get("camera_rig") as Node2D
	if rig != null:
		rig.global_position = p.global_position
		rig.set("target_y", p.global_position.y)


func _calm() -> void:
	# Villains out of frame so the shots show the room, not a fight.
	for e in host.current_room.get("spawned_enemies"):
		if is_instance_valid(e):
			(e as Node2D).process_mode = Node.PROCESS_MODE_DISABLED
			(e as Node2D).visible = false


func _props(kind: String) -> Array:
	var out: Array = []
	for p in host.current_room.get("spawned_props"):
		if is_instance_valid(p) and String(p.name).begins_with(kind + "_") and String(p.name).trim_prefix(kind + "_").is_valid_int():
			out.append(p)
	return out


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	# Fresh caches so the weapon stands are full (tests use the sandbox save).
	if Progression != null:
		Progression.reset_progress()
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(20)

	# Chapter II room with the new megacity background.
	SceneRouter.load_playground("room_01_hub")
	await _frames(60)
	host = SceneRouter.current_level_root as PlaygroundHost
	_calm()
	await _shot("ch2_hub_megacity_dark.png")
	_pulse(&"scream")
	await _frames(20)
	await _shot("ch2_hub_megacity_scream.png")
	host.load_room("room_04_catwalks", "default")
	await _frames(40)
	_calm()
	_pulse(&"normal")
	await _frames(20)
	await _shot("ch2_catwalks_megacity.png")

	# Chapter III
	SceneRouter.load_playground("ch3_room_01_nave", JSON_PATH)
	await _frames(60)
	host = SceneRouter.current_level_root as PlaygroundHost
	for rid in ["ch3_room_01_nave", "ch3_room_02_foundry", "ch3_room_03_corridor", "ch3_room_04_lung", "ch3_room_05_bridge", "ch3_room_06_sanctum"]:
		host.load_room(rid, "default")
		await _frames(40)
		_calm()
		await _shot("%s_dark.png" % rid)
		_pulse(&"scream")
		await _frames(22)
		await _shot("%s_scream.png" % rid)
		await _frames(150)

	# Gimmick close-ups.
	host.load_room("ch3_room_01_nave", "default")
	await _frames(30)
	_calm()
	_put_hero(Vector2i(22, 17))
	await _frames(20)
	var dz: Array = _props("dead_zone")
	if not dz.is_empty():
		(dz[0] as DeadZone).fail_burst(_hero().global_position)
	_pulse(&"whisper")
	await _frames(8)
	await _shot("ch3_nave_dead_zone_burst.png")
	_put_hero(Vector2i(6, 17))
	await _frames(30)
	await _shot("ch3_nave_shrine.png")

	host.load_room("ch3_room_02_foundry", "default")
	await _frames(30)
	_calm()
	_put_hero(Vector2i(20, 13))
	await _frames(20)
	var bells: Array = _props("bell")
	for b in bells:
		(b as Ch3Bell).ring()
		await _frames(6)
	await _frames(10)
	await _shot("ch3_foundry_bells_ringing.png")
	_put_hero(Vector2i(34, 19))
	await _frames(40)
	await _shot("ch3_foundry_gate_open_kusarigama.png")

	host.load_room("ch3_room_03_corridor", "default")
	await _frames(30)
	_calm()
	_put_hero(Vector2i(12, 27))
	await _frames(20)
	# Two Screams from two spots >= 128 px apart triangulate every ghost ledge.
	_pulse(&"scream", Vector2(5 * 32, 27 * 32))
	await _frames(30)
	_pulse(&"scream", Vector2(18 * 32, 27 * 32))
	await _frames(30)
	await _shot("ch3_corridor_ghosts_exposed.png")

	host.load_room("ch3_room_04_lung", "default")
	await _frames(30)
	_calm()
	_put_hero(Vector2i(22, 12))
	var vents: Array = _props("lung_vent")
	# Wait for the first vent's exhale.
	for i in range(400):
		if not vents.is_empty() and (vents[0] as LungVent).phase == &"exhale":
			break
		await _frames(1)
	await _frames(10)
	_pulse(&"normal")
	await _frames(14)
	await _shot("ch3_lung_exhale.png")
	for i in range(400):
		if not vents.is_empty() and (vents[0] as LungVent).phase == &"inhale":
			break
		await _frames(1)
	await _frames(40)
	await _shot("ch3_lung_inhale.png")

	host.load_room("ch3_room_05_bridge", "default")
	await _frames(30)
	_calm()
	_put_hero(Vector2i(10, 13))
	await _frames(20)
	for rp in _props("resonant_platform"):
		(rp as ResonantPlatform).activate(7.0)
	_pulse(&"normal")
	await _frames(20)
	await _shot("ch3_bridge_ringing.png")
	_put_hero(Vector2i(40, 13))
	await _frames(40)
	await _shot("ch3_bridge_far_bank_odachi.png")

	get_tree().paused = false
	get_tree().quit(0)
