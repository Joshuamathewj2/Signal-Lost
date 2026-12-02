extends Node

## The hero's real jump in Zodiac rooms (no teleporting between steps), headless:
##   godot --headless --path . res://tests/live/test_zodiac_jumps.tscn
## Measures the apex, then climbs the generator's step types with real input:
##   - straight up THROUGH a one-way tier 2 tiles above (Torii Gate, floor -> row 16)
##   - tier to tier through the staircase up to the Lantern Hall high shelf (row 10)
##   - onto a 1-tile solid dais (Bell Courtyard)
## These are the moves tools/zodiac/core/roomkit.py allows.

const MAIN_SCENE: PackedScene = preload("res://scenes/main/main.tscn")
const T: float = 32.0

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


func _player() -> CharacterBody2D:
	return host._room_player(host.current_room) as CharacterBody2D


func _room(rid: String) -> CharacterBody2D:
	host.load_room(rid, "default")
	await _frames(10)
	for e in host.current_room.get("spawned_enemies"):
		if is_instance_valid(e):
			e.queue_free()
	(host.current_room as ZodiacRoom).waves = []
	await _frames(5)
	return _player()


## Feet row the hero stands on (tile row whose floor they rest on, minus one).
func _stand_row(p: Node2D) -> int:
	return int(floor((EnemyBase.feet_y(p) - 1.0) / T))


## Hold jump (and an optional direction) for a full jump, then wait to land.
func _jump(dir: int = 0, hold_dir_frames: int = 50) -> void:
	if dir != 0:
		Input.action_press(&"move_right" if dir > 0 else &"move_left")
	Input.action_press(&"jump")
	await _frames(22)
	Input.action_release(&"jump")
	await _frames(maxi(hold_dir_frames - 22, 0))
	if dir != 0:
		Input.action_release(&"move_right" if dir > 0 else &"move_left")
	await _frames(40)


func _place(p: Node2D, tile_x: float, stand_row: int) -> void:
	p.global_position = Vector2(tile_x * T, float(stand_row + 1) * T - 20.0)
	p.set("velocity", Vector2.ZERO)
	await _frames(25)


func _run() -> void:
	Zodiac.reset_progress()
	Zodiac.story_seen = true
	var main: Node = MAIN_SCENE.instantiate()
	main.name = "Main"
	get_tree().root.add_child.call_deferred(main)
	await _frames(10)
	SceneRouter.load_zodiac(1)
	await _frames(40)
	host = SceneRouter.current_level_root as ZodiacHost

	# Apex
	var p: CharacterBody2D = await _room("zd1_r1_torii")
	await _place(p, 3.5, 17)
	var start: float = EnemyBase.feet_y(p)
	Input.action_press(&"jump")
	var best: float = start
	for i in 50:
		await get_tree().physics_frame
		best = minf(best, EnemyBase.feet_y(p))
	Input.action_release(&"jump")
	await _frames(40)
	var apex: float = start - best
	_check(apex > 2.4 * T, "jump apex %.0f px (%.2f tiles)" % [apex, apex / T])

	# Torii: floor (17) -> up through the one-way tier (6..11 @16) -> tier 10..15 @14 -> 14..30 @12
	await _place(p, 8.5, 17)
	await _jump(0)
	_check(_stand_row(p) == 15, "floor -> up through a one-way tier 2 tiles above (row %d)" % _stand_row(p))
	await _place(p, 10.6, 15)
	await _jump(0)
	_check(_stand_row(p) == 13, "tier -> tier straight up (row %d)" % _stand_row(p))
	await _place(p, 14.6, 13)
	await _jump(0)
	_check(_stand_row(p) == 11, "tier -> top tier (row %d)" % _stand_row(p))

	# Lantern Hall: climb the whole staircase to the high shelf (row 9) with real jumps only.
	p = await _room("zd1_r2_lanterns")
	await _place(p, 6.6, 17)
	for step in [[6.6, 15], [10.6, 13], [15.6, 11], [20.6, 9]]:
		p.global_position.x = float(step[0]) * T
		await _frames(3)
		await _jump(0)
		_check(_stand_row(p) == int(step[1]), "Lantern Hall climb reaches row %d (at %d)" % [int(step[1]), _stand_row(p)])
		if _stand_row(p) != int(step[1]):
			break

	# Bell Courtyard: hop onto the 1-tile dais from the floor beside it.
	p = await _room("zd1_r3_court")
	await _place(p, 15.0, 17)
	await _jump(1, 26)
	_check(_stand_row(p) == 16, "floor -> 1-tile solid dais (row %d)" % _stand_row(p))
	_report()


func _report() -> void:
	for r in results:
		print("  ok  ", r)
	if failures.is_empty():
		print("PASS test_zodiac_jumps: %d checks" % results.size())
		get_tree().quit(0)
	else:
		for f in failures:
			print("FAIL test_zodiac_jumps: ", f)
		get_tree().quit(1)
