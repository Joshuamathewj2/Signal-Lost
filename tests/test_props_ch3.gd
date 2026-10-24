class_name TestPropsCh3
extends RefCounted

## Unit tests for the Chapter III props (scenes/props/ch3): bell chord window,
## ghost-platform exposure, resonant timing, lung cycle phases, dead-zone tiers,
## and PropSpawner coordinate mapping. Pure logic only (no scene tree).

func run() -> Array[String]:
	var failures: Array[String] = []
	_test_bell_chord(failures)
	_test_ghost(failures)
	_test_resonant(failures)
	_test_lung(failures)
	_test_dead_zone(failures)
	_test_spawner(failures)
	return failures


func _check(failures: Array[String], cond: bool, msg: String) -> void:
	if not cond:
		failures.append(msg)


func _profile(id: StringName) -> PulseProfile:
	var p := PulseProfile.new()
	p.id = id
	return p


func _test_bell_chord(failures: Array[String]) -> void:
	_check(failures, Ch3BellGate.chord_complete([0.0, 2.0, 5.5], 5.5, 6.0, 3), "chord: 3 bells within 5.5 s should open a 6 s window")
	_check(failures, not Ch3BellGate.chord_complete([0.0, 2.0, 6.5], 6.5, 6.0, 3), "chord: first ring 6.5 s ago is outside the 6 s window")
	_check(failures, not Ch3BellGate.chord_complete([1.0, 2.0], 2.0, 6.0, 3), "chord: two bells are not enough for 3")
	_check(failures, Ch3BellGate.chord_complete([3.0, 3.0, 3.0], 3.0, 6.0, 3), "chord: one Scream ringing all 3 at once should open")

	var gate := Ch3BellGate.new()
	gate.bells_required = 3
	gate.window = 6.0
	gate.clock = 0.0
	gate.note_ring(1)
	gate.clock = 4.0
	gate.note_ring(2)
	gate.clock = 7.0
	gate.note_ring(3)   # bell 1 rang 7 s ago: no chord yet
	_check(failures, not gate.is_open, "gate: opened although bell 1 was outside the window")
	gate.clock = 8.0
	gate.note_ring(1)   # re-ring bell 1: 2, 3, 1 within 4 s
	_check(failures, gate.is_open, "gate: did not open after a re-ring completed the chord")
	gate.free()


func _test_ghost(failures: Array[String]) -> void:
	var hist: Array = [[0.0, Vector2(0, 0)]]
	_check(failures, not GhostPlatform.should_expose(hist, Vector2(100, 0), 2.0), "ghost: 100 px apart must not expose (needs >= 128)")
	_check(failures, GhostPlatform.should_expose(hist, Vector2(128, 0), 2.0), "ghost: 128 px apart within 10 s must expose")
	_check(failures, not GhostPlatform.should_expose(hist, Vector2(300, 0), 10.5), "ghost: second pulse after 10 s must not expose")
	_check(failures, not GhostPlatform.should_expose([], Vector2(300, 0), 1.0), "ghost: a single pulse never exposes")

	var g := GhostPlatform.new()
	g.note_pulse(Vector2(0, 0))
	_check(failures, not g.is_exposed(), "ghost: exposed after one pulse")
	g.clock = 3.0
	g.note_pulse(Vector2(10, 0))
	_check(failures, not g.is_exposed(), "ghost: exposed by two pulses from the same spot")
	g.clock = 5.0
	g.note_pulse(Vector2(200, 50))
	_check(failures, g.is_exposed(), "ghost: not exposed by two pulses from different spots")
	_check(failures, is_equal_approx(g.exposed_left, GhostPlatform.EXPOSE_TIME), "ghost: exposure should last 8 s")
	g.free()


func _test_resonant(failures: Array[String]) -> void:
	_check(failures, is_equal_approx(ResonantPlatform.ring_duration(0), 4.0), "resonant: whisper rings 4 s")
	_check(failures, is_equal_approx(ResonantPlatform.ring_duration(1), 4.0), "resonant: normal rings 4 s")
	_check(failures, is_equal_approx(ResonantPlatform.ring_duration(2), 7.0), "resonant: scream rings 7 s")

	var rp := ResonantPlatform.new()
	rp.width = 128.0
	rp._ready()
	_check(failures, not rp.is_solid(), "resonant: solid before any pulse")
	rp.on_wavefront(_profile(&"whisper"), Vector2.ZERO)
	_check(failures, rp.is_solid(), "resonant: not solid after a whisper")
	rp.tick(3.9)
	_check(failures, rp.is_solid(), "resonant: silent before 4 s")
	rp.tick(0.2)
	_check(failures, not rp.is_solid(), "resonant: still solid after 4 s")
	rp.on_wavefront(_profile(&"scream"), Vector2.ZERO)
	rp.tick(6.5)
	_check(failures, rp.is_solid(), "resonant: scream ring ended before 7 s")
	rp.on_wavefront(_profile(&"whisper"), Vector2.ZERO)   # must not shorten 0.5 s -> but extends to 4 s
	_check(failures, is_equal_approx(rp.ring_left, 4.0), "resonant: a whisper during a ring should extend to 4 s")
	rp.free()


func _test_lung(failures: Array[String]) -> void:
	_check(failures, LungVent.phase_at(0.0, 6.0, 0.0) == &"inhale", "lung: t=0 inhale")
	_check(failures, LungVent.phase_at(2.9, 6.0, 0.0) == &"inhale", "lung: t=2.9 inhale")
	_check(failures, LungVent.phase_at(3.1, 6.0, 0.0) == &"warn", "lung: t=3.1 warn")
	_check(failures, LungVent.phase_at(3.7, 6.0, 0.0) == &"exhale", "lung: t=3.7 exhale")
	_check(failures, LungVent.phase_at(4.9, 6.0, 0.0) == &"rest", "lung: t=4.9 rest")
	_check(failures, LungVent.phase_at(6.1, 6.0, 0.0) == &"inhale", "lung: wraps to inhale")
	_check(failures, LungVent.phase_at(0.0, 6.0, 3.0) == &"warn", "lung: offset 3 starts in warn")
	_check(failures, LungVent.phase_at(1.0, 6.0, 3.0) == &"exhale", "lung: offset 3 at t=1 is exhale")

	var v := LungVent.new()
	v.dir = 1
	v.length_tiles = 10
	v.period = 6.0
	v.position = Vector2(100, 500)
	var ev := NoiseEvent.make(Vector2(150, 480), 200.0, 2.0)
	v.phase = &"inhale"
	_check(failures, is_equal_approx(v.dampen(ev), 0.15), "lung: inhale should damp nearby noise x0.15")
	_check(failures, v.stored_noise > 0.0, "lung: damped noise should be stored")
	var far := NoiseEvent.make(Vector2(1200, 100), 200.0, 2.0)
	_check(failures, is_equal_approx(v.dampen(far), 1.0), "lung: far noise must not be damped")
	v.phase = &"exhale"
	_check(failures, is_equal_approx(v.dampen(ev), 1.0), "lung: exhale must not damp")
	v.free()


func _test_dead_zone(failures: Array[String]) -> void:
	_check(failures, DeadZone.tier_allowed(0, 0), "dead zone: whisper allowed at max_tier 0")
	_check(failures, not DeadZone.tier_allowed(1, 0), "dead zone: normal blocked at max_tier 0")
	_check(failures, not DeadZone.tier_allowed(2, 1), "dead zone: scream blocked at max_tier 1")
	var dz := DeadZone.new()
	dz.position = Vector2(384, 96)
	dz.size = Vector2(768, 480)
	dz.max_tier = 0
	_check(failures, dz.contains(Vector2(500, 300)), "dead zone: point inside not contained")
	_check(failures, not dz.contains(Vector2(100, 300)), "dead zone: point outside contained")
	_check(failures, dz.allows(0) and not dz.allows(1), "dead zone: allows() wrong")
	dz.free()


func _test_spawner(failures: Array[String]) -> void:
	var g: Node2D = PropSpawner.make_prop({"type": "ghost_platform", "from": [21, 22], "len": 4}, "r")
	_check(failures, g is GhostPlatform and g.position == Vector2(21 * 32 + 64, 22 * 32), "spawner: ghost platform position wrong")
	var dz: Node2D = PropSpawner.make_prop({"type": "dead_zone", "rect": [12, 3, 24, 15], "max_tier": 0}, "r")
	_check(failures, dz is DeadZone and dz.position == Vector2(384, 96) and dz.get("size") == Vector2(768, 480), "spawner: dead zone rect wrong")
	var ec: Node2D = PropSpawner.make_prop({"type": "echo_cache", "pos": [31, 18], "id": "c1"}, "ch3_room_01_nave")
	_check(failures, ec is EchoCache and ec.call("cache_key") == "ch3:ch3_room_01_nave:c1", "spawner: echo cache key wrong")
	var wc: Node2D = PropSpawner.make_prop({"type": "weapon_cache", "pos": [40, 19], "weapon": "kusarigama"}, "ch3_room_02_foundry")
	_check(failures, wc is WeaponCache and wc.call("cache_key") == "ch3:ch3_room_02_foundry:weapon", "spawner: weapon cache key wrong")
	_check(failures, PropSpawner.make_prop({"type": "nope"}, "r") == null, "spawner: unknown type should return null")
	for n in [g, dz, ec, wc]:
		if n != null:
			n.free()
