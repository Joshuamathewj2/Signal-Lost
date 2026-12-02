extends Node

## End-to-end Chapter III "Cathedral of Silence" on the real Main scene:
##   godot --headless --path . res://tests/live/test_chapter3.tscn
## 1. SceneRouter.load_playground(room, "res://data/chapter3.json") boots the host
## 2. Every room spawns its JSON props (PropSpawner) and the cathedral background
## 3. Gimmicks: the Nave's dead zone blocks loud pulses; 3 bells in one chord open
##    the Foundry gate (+bell_chords); caches pay out once (+10 ◈, weapon unlock)
## 4. The Bridge -> Sanctum door is sealed until 5 seals; clearing R1-R5 opens it
##    and pays Progression (seal ◈, kills)
## 5. The Sanctum binds "THE LAST LISTENER" (v4; it replaced the Curator) to the
##    boss bar; its death completes the chapter
## The player's real save file is restored afterwards. Exit 0 = all checks pass.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const JSON_PATH: String = "res://data/chapter3.json"
const SAVE_PATH: String = "user://save.cfg"
const SEAL_ROOMS: PackedStringArray = ["ch3_room_01_nave", "ch3_room_02_foundry", "ch3_room_03_corridor", "ch3_room_04_lung", "ch3_room_05_bridge"]

var host: PlaygroundHost = null
var results: Array[String] = []
var failures: Array[String] = []
var notes: Array[String] = []
var _save_backup: PackedByteArray = PackedByteArray()
var _had_save: bool = false
var _chapter: Dictionary = {}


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


func _player() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D


func _props_of(kind: String) -> Array:
	var out: Array = []
	for p in host.current_room.get("spawned_props"):
		if is_instance_valid(p) and String(p.name).begins_with(kind + "_") and String(p.name).trim_prefix(kind + "_").is_valid_int():
			out.append(p)
	return out


func _kill_room() -> void:
	for e in host.current_room.get("spawned_enemies"):
		if is_instance_valid(e):
			DamageInfo.make(99, null, DamageInfo.Faction.PLAYER).apply_to(e)
	await _frames(30)


func _door_to(room: Node, target: String) -> DoorTransition:
	var doors: Node = room.get_node_or_null("Doors")
	if doors == null:
		return null
	for d in doors.get_children():
		if (d as DoorTransition).target_room == target:
			return d as DoorTransition
	return null


func _backup_save() -> void:
	_had_save = FileAccess.file_exists(SAVE_PATH)
	if _had_save:
		_save_backup = FileAccess.get_file_as_bytes(SAVE_PATH)


func _restore_save() -> void:
	if _had_save:
		var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
		if f != null:
			f.store_buffer(_save_backup)
			f.close()
	elif FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	if SaveData != null and SaveData.has_method("load_data"):
		SaveData.load_data()
	if Progression != null:
		Progression.load_state()


func _run() -> void:
	_backup_save()
	if Progression != null:
		Progression.reset_progress()
	_chapter = JSON.parse_string(FileAccess.get_file_as_string(JSON_PATH)) as Dictionary
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)

	# 1. Boot
	SceneRouter.load_playground("ch3_room_01_nave", JSON_PATH)
	await _frames(40)
	host = SceneRouter.current_level_root as PlaygroundHost
	_check(host != null and host.level_json_path == JSON_PATH, "SceneRouter boots the host on chapter3.json")
	if host == null:
		_report()
		return
	_check(host.current_room_id == "ch3_room_01_nave", "chapter starts in the Nave")
	_check(host.seal_count() == 0 and host.seals_required() == 5, "0 / 5 seals at start")

	# 2. Props + background in every room
	for rid in _chapter["rooms"]:
		host.load_room(rid, "default")
		await _frames(6)
		var want: int = ((_chapter["rooms"][rid] as Dictionary).get("props", []) as Array).size()
		var got: int = (host.current_room.get("spawned_props") as Array).size()
		_check(got == want, "%s spawns its %d props (%d)" % [rid, want, got])
		var bg: Node = host.current_room.get_node_or_null("BackgroundRoot")
		_check(bg != null and bg.find_child("Cathedral*", true, false) != null, "%s builds the cathedral background" % rid)

	# 3a. Nave: the dead frequency
	host.load_room("ch3_room_01_nave", "default")
	await _frames(6)
	var dz: Array = _props_of("dead_zone")
	_check(dz.size() == 1, "the Nave has a dead zone")
	if dz.size() == 1:
		var mid: Vector2 = (dz[0] as DeadZone).rect_global().get_center()
		_check(PulseCharger.dead_zone_blocking(get_tree(), mid, 1) != null, "a Normal pulse fails inside the dead zone")
		_check(PulseCharger.dead_zone_blocking(get_tree(), mid, 0) == null, "a Whisper still works inside the dead zone")
		_check(PulseCharger.dead_zone_blocking(get_tree(), Vector2(64, 560), 2) == null, "a Scream works outside the dead zone")
	_check(_props_of("shrine").size() == 1, "the Nave has a shrine")
	var ec: Array = _props_of("echo_cache")
	if ec.size() == 1:
		var e0: int = Progression.echoes
		(ec[0] as EchoCache).collect()
		(ec[0] as EchoCache).set("taken", false)
		(ec[0] as EchoCache).collect()   # already in the save: must not pay twice
		_check(Progression.echoes == e0 + 10, "echo cache pays +10 once (%d -> %d)" % [e0, Progression.echoes])
		_check(Progression.is_cache_taken("ch3:ch3_room_01_nave:c1"), "echo cache saved as taken")

	# 3b. Foundry: one chord of three bells opens the gate
	host.load_room("ch3_room_02_foundry", "from_nave")
	await _frames(6)
	var bells: Array = _props_of("bell")
	var gates: Array = _props_of("bell_gate")
	_check(bells.size() == 3 and gates.size() == 1, "the Foundry has 3 bells and a gate")
	if bells.size() == 3 and gates.size() == 1:
		var gate: Ch3BellGate = gates[0] as Ch3BellGate
		var chords0: int = Progression.get_stat("bell_chords")
		(bells[0] as Ch3Bell).ring()
		(bells[1] as Ch3Bell).ring()
		await _frames(4)
		_check(not gate.is_open, "two bells do not open the gate")
		(bells[2] as Ch3Bell).ring()
		await _frames(4)
		_check(gate.is_open, "three bells in one chord open the gate")
		_check(Progression.get_stat("bell_chords") == chords0 + 1, "bell_chords stat bumped")
	var wc: Array = _props_of("weapon_cache")
	if wc.size() == 1:
		(wc[0] as WeaponCache).collect()
		_check(Progression.has_weapon("kusarigama") and Progression.equipped == "kusarigama", "weapon cache unlocks + equips the Kusarigama")
		_check(Progression.is_cache_taken("ch3:ch3_room_02_foundry:weapon"), "weapon cache saved as taken")

	# 3c. Corridor: ghosts have no collision; Bridge: resonant segments ring
	host.load_room("ch3_room_03_corridor", "from_nave")
	await _frames(6)
	var ghosts: Array = _props_of("ghost_platform")
	_check(ghosts.size() == 6, "the False Corridor has 6 ghost ledges")
	var has_body: bool = false
	for g in ghosts:
		if not g.find_children("*", "CollisionObject2D", true, false).is_empty():
			has_body = true
	_check(not has_body, "ghost ledges have no collision")
	host.load_room("ch3_room_05_bridge", "from_lung")
	await _frames(6)
	var res: Array = _props_of("resonant_platform")
	_check(res.size() == 4, "the Bridge has 4 resonant segments")
	if res.size() == 4:
		var rp: ResonantPlatform = res[0] as ResonantPlatform
		_check(not rp.is_solid(), "a silent segment is not solid")
		rp.on_wavefront(GameConfig.pulse_for_tier(0), rp.global_position)
		await _frames(3)
		_check(rp.is_solid(), "a whisper makes the segment solid")

	# 4. Sealed sanctum door
	var door: DoorTransition = _door_to(host.current_room, "ch3_room_06_sanctum")
	_check(door != null and door.is_locked(), "Bridge -> Sanctum door is sealed at 0 seals")
	var echoes0: int = Progression.echoes
	var kills0: int = Progression.get_stat("kills")
	for rid in SEAL_ROOMS:
		host.load_room(rid, "default")
		await _frames(10)
		var before: int = host.seal_count()
		var n: int = (host.current_room.get("spawned_enemies") as Array).size()
		await _kill_room()
		_check(n > 0 and host.seal_count() == before + 1, "clearing %s (%d villains) breaks a seal (%d)" % [rid, n, host.seal_count()])
	_check(Progression.echoes >= echoes0 + 5 * 5, "seals and kills pay Echo Fragments (%d -> %d)" % [echoes0, Progression.echoes])
	_check(Progression.get_stat("kills") > kills0, "chapter kills reach Progression (%d)" % Progression.get_stat("kills"))
	host.load_room("ch3_room_05_bridge", "from_corridor")
	await _frames(6)
	door = _door_to(host.current_room, "ch3_room_06_sanctum")
	await _frames(2)
	_check(door != null and not door.is_locked(), "Sanctum door opens at 5 / 5 seals")

	# 5. The Last Listener (v4)
	host.load_room("ch3_room_06_sanctum", "from_bridge")
	await _frames(20)
	_check(host.boss_title() == "THE LAST LISTENER" and host.boss_id() == "listener", "host reads boss_title / boss id from chapter3.json")
	var boss: Node = get_tree().get_first_node_in_group(&"boss")
	_check(boss is BossListener, "the Sanctum spawns the Last Listener")
	if boss == null:
		notes.append("no boss in the Sanctum: boss fight checks skipped")
	else:
		var bar: Node = get_tree().get_first_node_in_group(&"hud").find_child("BossHealthBar", true, false)
		var title: Label = bar.get_node_or_null("TitleLabel") as Label if bar != null else null
		_check(title != null and title.text == "THE LAST LISTENER", "boss bar titled THE LAST LISTENER")
		var hc: HealthComponent = boss.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			for i in range(40):
				if not is_instance_valid(boss) or host.completed:
					break
				hc.take_damage(99, Vector2.ZERO, &"test")
				await _frames(20)
		await _frames(60 * 4)
		_check(host.completed, "chapter III complete on the Last Listener's death")
		_check(Progression.has_award("listener_slain") or not Progression.award_defs.has("listener_slain"), "listener_slain award unlocked")
		_check(Progression.has_award("cathedral_cleared") or not Progression.award_defs.has("cathedral_cleared"), "cathedral_cleared award unlocked")
	get_tree().paused = false
	_report()


func _report() -> void:
	_restore_save()
	for r in results:
		print("  ok  ", r)
	for n in notes:
		print("  note ", n)
	if failures.is_empty():
		print("PASS test_chapter3: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_chapter3: ", f)
		get_tree().quit(1)
