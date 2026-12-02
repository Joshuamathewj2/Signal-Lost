extends Node

## v4 "Overdrive" captures (run WITH a window, not headless):
##   godot --path . res://tests/capture_v4.tscn
## Saves qa/shots/v4/: the title screen turntable at three angles, each new
## villain in its Chapter III room under a Scream, a Power Reliquary, the four
## powers in use, and the Last Listener in the Sanctum (intro, phase II Dead Air
## + tether, phase III).

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const OUT_DIR: String = "res://qa/shots/v4"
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


## Freeze every villain except `keep` kinds where they stand (pose shots).
func _freeze(except_kind: String = "") -> Array[Node2D]:
	var kept: Array[Node2D] = []
	for e in host.current_room.get("spawned_enemies"):
		if not is_instance_valid(e):
			continue
		var n: Node2D = e as Node2D
		var k: String = str(n.get("kind")) if n.get("kind") != null else ""
		if except_kind != "" and k == except_kind:
			kept.append(n)
			n.process_mode = Node.PROCESS_MODE_DISABLED
			continue
		n.process_mode = Node.PROCESS_MODE_DISABLED
		n.visible = false
	return kept


func _villain_shot(room: String, kind: String, hero_dx: int, file: String) -> void:
	host.load_room(room, "default")
	await _frames(40)
	var kept: Array[Node2D] = _freeze(kind)
	if not kept.is_empty():
		var v: Node2D = kept[0]
		var tile := Vector2i(int(v.global_position.x / 32.0) + hero_dx, int(EnemyBase.feet_y(v) / 32.0) - 1)
		_put_hero(tile)
		var vis: ManifestVisual = v.get_node_or_null("Visual") as ManifestVisual
		if vis != null:
			vis.process_mode = Node.PROCESS_MODE_ALWAYS
	await _frames(20)
	_pulse(&"scream")
	await _frames(24)
	await _shot(file)


func _run() -> void:
	DirAccess.make_dir_recursive_absolute(OUT_DIR)
	if Progression != null:
		Progression.reset_progress()
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(40)
	await _shot("title_turntable_a.png")
	var tt: HeroTurntable = get_tree().root.find_child("HeroTurntable", true, false) as HeroTurntable
	if tt != null:
		tt.angle = 85.0
		await _frames(2)
		await _shot("title_turntable_b.png")
		tt.angle = 175.0
		await _frames(2)
		await _shot("title_turntable_c.png")

	SceneRouter.load_playground("ch3_room_01_nave", JSON_PATH)
	await _frames(60)
	host = SceneRouter.current_level_root as PlaygroundHost

	await _villain_shot("ch3_room_01_nave", "speedster", -4, "villain_speedster_nave.png")
	await _villain_shot("ch3_room_02_foundry", "sumo", -5, "villain_sumo_foundry.png")
	await _villain_shot("ch3_room_03_corridor", "blade", 4, "villain_blade_corridor.png")
	await _villain_shot("ch3_room_04_lung", "electro", -5, "villain_electro_lung.png")

	# Reliquary close-up (Nave, collapsed floor).
	host.load_room("ch3_room_01_nave", "default")
	await _frames(30)
	_freeze("none")
	_put_hero(Vector2i(13, 17))
	await _frames(30)
	_pulse(&"normal")
	await _frames(20)
	await _shot("reliquary_shield_nave.png")

	# Powers in use (Sanctum floor, boss frozen out of frame).
	host.load_room("ch3_room_06_sanctum", "default")
	await _frames(40)
	_freeze("none")
	_put_hero(Vector2i(10, 19))
	await _frames(20)
	var pc: PowerController = PowerController.of(_hero())
	if pc != null:
		pc.force_unlocked = true
		pc._attach_bar()
		for id in ["shield", "armour", "colossus", "blaster"]:
			pc.resonance = PowerController.MAX_RESONANCE
			pc.ready_at.clear()
			pc.activate(id)
			if id == "blaster":
				await _frames(37)  # 0.6 s charge, then the beam is on screen
			else:
				await _frames(18)
				_pulse(&"normal")
				await _frames(10)
			await _shot("power_%s.png" % id)
			for k in pc.active_left.keys():
				pc.active_left[k] = 0.01
			await _frames(10)

	# The Last Listener.
	host.load_room("ch3_room_06_sanctum", "default")
	await _frames(20)
	_put_hero(Vector2i(24, 19))
	var boss: BossListener = get_tree().get_first_node_in_group(&"boss") as BossListener
	await _frames(70)
	_pulse(&"scream")
	await _frames(20)
	await _shot("listener_intro.png")
	if boss != null:
		var hc: HealthComponent = _hero().get_node("HealthComponent") as HealthComponent
		hc.max_health = 99
		hc.current_health = 99
		boss.start_attack("talon_slam")
		await _frames(30)
		_pulse(&"scream")
		await _frames(12)
		await _shot("listener_windup.png")
		await _frames(90)
		var bhc: HealthComponent = boss.get_node("HealthComponent") as HealthComponent
		bhc.take_damage(bhc.current_health - int(bhc.max_health * 0.6), Vector2.ZERO, &"capture")
		await _frames(110)
		boss.action = BossListener.Action.IDLE
		boss.start_attack("dead_air")
		await _frames(50)
		boss.start_attack("execution")
		await _frames(30)
		_pulse(&"scream")
		await _frames(10)
		await _shot("listener_p2_dead_air_tether.png")
		await _frames(120)
		bhc.take_damage(bhc.current_health - int(bhc.max_health * 0.3), Vector2.ZERO, &"capture")
		await _frames(150)
		_pulse(&"scream")
		await _frames(16)
		await _shot("listener_p3_enraged.png")
	get_tree().quit(0)
