class_name TestAdaptiveAi
extends RefCounted

## TestAdaptiveAi (v3 M4/M6 unit checks, docs/v3/V3_ENEMIES_AI.md)
## 1. AcousticMemory triangulation (<= 120 px, <= 8 s), log cap, expiry
## 2. A lure resets the pulse log; lure / hero-pulse classification
## 3. Chain telegraph x0.6 with a 0.3 s floor
## 4. Ricochet: N bounces then the arrow breaks
## 5. Curator Borrowed Rhythm: gap clamp 0.25-0.6 s, glyphs, 4-input log
## 6. A live villain: two pulses from one spot -> ◎ + Investigate at 1.25x;
##    following a lure counts a "mislead"
## 7. Generated data: difficulty pass, Ch II chains, Choir flags + halo

func _init() -> void:
	call_deferred(&"_run_standalone")


func _run_standalone() -> void:
	var failures: Array[String] = run()
	print("PASS test_adaptive_ai" if failures.is_empty() else "FAIL test_adaptive_ai: %s" % str(failures))
	var ml := Engine.get_main_loop()
	if ml != null and ml.has_method("quit"):
		ml.call("quit", 0 if failures.is_empty() else 1)


func run() -> Array[String]:
	var f: Array[String] = []
	_test_triangulation(f)
	_test_lure_reset(f)
	_test_chain_floor(f)
	_test_ricochet(f)
	_test_rhythm(f)
	_test_live_villain(f)
	_test_generated_data(f)
	return f


func _expect(f: Array[String], ok: bool, label: String) -> void:
	if not ok:
		f.append(label)


func _test_triangulation(f: Array[String]) -> void:
	var m := AcousticMemory.new()
	_expect(f, not m.push_pulse(Vector2(100.0, 0.0), 1.0), "first pulse alone must not triangulate")
	_expect(f, m.push_pulse(Vector2(200.0, 40.0), 3.0), "2nd pulse 108 px away within 8 s must triangulate")
	_expect(f, m.triangulated_at == Vector2(200.0, 40.0), "triangulated spot = the latest pulse origin")
	_expect(f, m.size() == 0, "matched evidence is consumed")

	var far := AcousticMemory.new()
	far.push_pulse(Vector2(0.0, 0.0), 0.0)
	_expect(f, not far.push_pulse(Vector2(130.0, 0.0), 1.0), "130 px apart must not triangulate")
	var late := AcousticMemory.new()
	late.push_pulse(Vector2(0.0, 0.0), 0.0)
	_expect(f, not late.push_pulse(Vector2(10.0, 0.0), 8.5), "pulses 8.5 s apart must not triangulate")
	_expect(f, late.size() == 1, "expired pulse leaves the log (size %d)" % late.size())

	var cap := AcousticMemory.new()
	for i in 6:
		cap.push_pulse(Vector2(float(i) * 500.0, 0.0), float(i) * 0.5)
	_expect(f, cap.size() == AcousticMemory.LOG_SIZE, "log keeps the last 4 pulses (size %d)" % cap.size())
	_expect(f, not cap.push_pulse(Vector2(10.0, 0.0), 3.5), "the oldest (evicted) pulse no longer counts")
	_expect(f, cap.push_pulse(Vector2(2490.0, 0.0), 3.6), "a remembered pulse still counts")


func _test_lure_reset(f: Array[String]) -> void:
	var m := AcousticMemory.new()
	m.push_pulse(Vector2(50.0, 0.0), 0.0)
	m.reset()  # a decoy was heard between the two pulses
	_expect(f, not m.push_pulse(Vector2(60.0, 0.0), 1.0), "a lure between two pulses must reset the log")

	var decoy := NoiseEvent.make(Vector2.ZERO, 200.0, 2.0, NoiseEvent.NoiseType.DECOY, null)
	var tagged := NoiseEvent.make(Vector2.ZERO, 200.0, 2.0, NoiseEvent.NoiseType.COMBAT, null)
	tagged.tag = &"lure"
	var plain := NoiseEvent.make(Vector2.ZERO, 200.0, 2.0, NoiseEvent.NoiseType.PULSE, null)
	_expect(f, AcousticMemory.is_lure(decoy) and AcousticMemory.is_lure(tagged), "DECOY type and tag lure are lures")
	_expect(f, not AcousticMemory.is_lure(plain), "a plain pulse is not a lure")
	_expect(f, not AcousticMemory.is_hero_pulse(plain), "a pulse without the hero as source is not the hero's")


func _test_chain_floor(f: Array[String]) -> void:
	_expect(f, is_equal_approx(StVillainAttack.chain_telegraph(1.0), 0.6), "chain telegraph = 60 % (1.0 -> 0.6)")
	_expect(f, is_equal_approx(StVillainAttack.chain_telegraph(0.4), 0.3), "chain telegraph floor 0.3 s (0.4 -> 0.3)")
	_expect(f, is_equal_approx(StVillainAttack.chain_telegraph(0.1), 0.3), "chain telegraph never < 0.3 s")


func _test_ricochet(f: Array[String]) -> void:
	var p := ManifestProjectile.new()
	p.ricochet = 2
	p.direction = Vector2(1.0, 0.0)
	_expect(f, p.try_ricochet(Vector2.LEFT), "1st wall bounce")
	_expect(f, p.direction.is_equal_approx(Vector2(-1.0, 0.0)), "bounce reflects the arrow (%s)" % str(p.direction))
	_expect(f, p.try_ricochet(Vector2.RIGHT), "2nd wall bounce")
	_expect(f, not p.try_ricochet(Vector2.LEFT), "no 3rd bounce with ricochet 2")
	_expect(f, p.bounces == 2 and p.ricochet == 0, "bounce count 2 (got %d)" % p.bounces)
	var none := ManifestProjectile.new()
	_expect(f, not none.try_ricochet(Vector2.LEFT), "ricochet 0 never bounces")
	p.free()
	none.free()


func _test_rhythm(f: Array[String]) -> void:
	var gaps: Array[float] = BossCurator.replay_gaps([10.0, 10.1, 11.5, 11.9])
	_expect(f, gaps.size() == 4 and is_equal_approx(gaps[0], 0.0), "first replayed input plays at once")
	_expect(f, is_equal_approx(gaps[1], 0.25), "gap clamps up to 0.25 s (got %.2f)" % gaps[1])
	_expect(f, is_equal_approx(gaps[2], 0.6), "gap clamps down to 0.6 s (got %.2f)" % gaps[2])
	_expect(f, is_equal_approx(gaps[3], 0.4), "an in-range gap keeps the hero's timing (got %.2f)" % gaps[3])
	_expect(f, BossCurator.glyphs_for(["light", "heavy", "dash"]) == "◇ ◆ »", "glyphs ◇ ◆ »")


func _test_live_villain(f: Array[String]) -> void:
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null:
		return
	var hero := Node2D.new()
	hero.add_to_group(&"player")
	tree.root.add_child(hero)
	var v: EnemyBase = (load("res://scenes/enemies/echo_phantom.tscn") as PackedScene).instantiate() as EnemyBase
	tree.root.add_child(v)
	v.global_position = Vector2(400.0, 0.0)
	_expect(f, v.acoustic != null, "Fighter villains own an AcousticMemory")
	_expect(f, v.profile != null and v.profile.accepted_types.has(NoiseEvent.NoiseType.PULSE), "Choir villains hear pulses (JSON hears)")

	var spots: Array[Vector2] = []
	v.triangulated.connect(func(s: Vector2) -> void: spots.append(s))
	var p1 := NoiseEvent.make(Vector2(100.0, 0.0), 300.0, 2.0, NoiseEvent.NoiseType.PULSE, hero)
	var p2 := NoiseEvent.make(Vector2(150.0, 0.0), 300.0, 2.0, NoiseEvent.NoiseType.PULSE, hero)
	v._on_heard(p1, 0.8)
	_expect(f, spots.is_empty(), "one pulse is not enough")
	v._on_heard(p2, 0.8)
	_expect(f, spots == [Vector2(150.0, 0.0)], "two pulses from one spot triangulate (%s)" % str(spots))
	_expect(f, v.awareness != null and is_equal_approx(v.awareness.value, 1.0), "triangulation raises awareness to max")
	var st: State = v.state_machine.current
	_expect(f, st != null and st.name == &"Investigate", "triangulation sends it to investigate")
	if st is StInvestigate:
		_expect(f, is_equal_approx((st as StInvestigate).speed_mult, 1.25), "investigates at 1.25x")
		_expect(f, (st as StInvestigate).target_pos == Vector2(150.0, 0.0), "investigates that exact spot")

	# A lure: the log resets and following it counts one mislead.
	var prog: Node = tree.root.get_node_or_null("Progression")
	var before: int = int(prog.call("get_stat", "misleads")) if prog != null else 0
	v._on_heard(p1, 0.8)
	var lure := NoiseEvent.make(Vector2(600.0, 0.0), 300.0, 2.0, NoiseEvent.NoiseType.DECOY, null)
	v._on_heard(lure, 0.8)
	_expect(f, v.acoustic.size() == 0, "a heard lure wipes the pulse log")
	v.state_machine.change_state(&"Investigate", {"pos": lure.position, "lure": true, "force": true})
	if prog != null:
		var now1: int = int(prog.call("get_stat", "misleads"))
		_expect(f, now1 == before + 1, "investigating a lure bumps misleads (%d -> %d)" % [before, now1])
	v.state_machine.change_state(&"Investigate", {"pos": lure.position, "lure": true, "force": true})
	if prog != null:
		_expect(f, int(prog.call("get_stat", "misleads")) == before + 2, "each new walk to a lure counts once")

	v.free()
	hero.free()


func _test_generated_data(f: Array[String]) -> void:
	var ph: Dictionary = DataLoader.load_json("res://data/enemies/phantom.json")
	_expect(f, int(ph.get("health", 0)) == 4 and int(ph.get("poise", 0)) == 42, "phantom passed: 4 HP / 42 poise")
	var slash: Dictionary = {}
	for a in ph.get("attacks", []):
		if str(a.get("name", "")) == "slash":
			slash = a
	_expect(f, str(slash.get("chain", "")) == "dash_slash", "phantom chain slash -> dash_slash")
	_expect(f, is_equal_approx(float(slash.get("cooldown", 0.0)), 0.51), "cooldowns x0.85 (slash 0.6 -> 0.51)")
	for kind in ["echo_phantom", "bell_warden", "cantor", "seismic_monk", "silent_executioner"]:
		var d: Dictionary = DataLoader.load_json("res://data/enemies/%s.json" % kind)
		_expect(f, bool(d.get("halo", false)), "%s has the red halo flag" % kind)
		_expect(f, ResourceLoader.exists(String(EntitySpawner.VILLAIN_SCENES.get(kind, ""))), "%s registered in VILLAIN_SCENES" % kind)
		for a in d.get("attacks", []):
			_expect(f, float(a.get("telegraph", 0.0)) >= 0.3 or not bool(a.get("tint", true)),
					"%s.%s keeps a >= 0.3 s red telegraph" % [kind, str(a.get("name", ""))])
	_expect(f, str(DataLoader.load_json("res://data/enemies/echo_phantom.json").get("manifest", "")) == "phantom", "echo_phantom uses the phantom art")
	_expect(f, bool(DataLoader.load_json("res://data/enemies/echo_phantom.json").get("counter_dash", false)), "echo_phantom counter_dash")
	_expect(f, bool(DataLoader.load_json("res://data/enemies/seismic_monk.json").get("seismic", false)), "seismic_monk seismic")
	var cantor: Dictionary = DataLoader.load_json("res://data/enemies/cantor.json")
	for a in cantor.get("attacks", []):
		if str(a.get("type", "")) == "projectile":
			_expect(f, int(a.get("ricochet", 0)) == 1, "cantor %s ricochet 1" % str(a.get("name", "")))
	_expect(f, ResourceLoader.exists(String(EntitySpawner.VILLAIN_SCENES.get("boss_curator", ""))), "boss_curator registered")
