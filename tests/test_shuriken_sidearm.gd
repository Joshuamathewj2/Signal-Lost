class_name TestShurikenSidearm
extends RefCounted

## TestShurikenSidearm
## The G-key shuriken sidearm: ammo stack, throw cooldown, recharge, soft aim,
## and hits routed through the enemy hurtbox (damage + poise, i-frames honoured).

func run() -> Array[String]:
	var failures: Array[String] = []
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		failures.append("No SceneTree root")
		return failures

	var arena := Node2D.new()
	tree.root.add_child(arena)
	var cc := CombatController.new()
	arena.add_child(cc)

	# 1. Ammo stack and cooldown
	if cc.shuriken_ammo != CombatController.SHURIKEN_MAX:
		failures.append("Expected full stack %d, got %d" % [CombatController.SHURIKEN_MAX, cc.shuriken_ammo])
	if not cc.try_throw_shuriken():
		failures.append("First throw should succeed")
	if cc.try_throw_shuriken():
		failures.append("Second throw inside the cooldown should be refused")
	cc._tick_shuriken(CombatController.SHURIKEN_COOLDOWN + 0.01)
	if not cc.try_throw_shuriken():
		failures.append("Throw after the cooldown should succeed")
	if cc.shuriken_ammo != CombatController.SHURIKEN_MAX - 2:
		failures.append("Expected %d stars left, got %d" % [CombatController.SHURIKEN_MAX - 2, cc.shuriken_ammo])

	# 2. Empty stack refuses, recharge restores one star per interval
	cc.shuriken_ammo = 0
	cc._tick_shuriken(1.0)
	if cc.try_throw_shuriken():
		failures.append("Empty stack should refuse to throw")
	if cc.shuriken_recharge_progress() <= 0.0 or cc.shuriken_recharge_progress() >= 1.0:
		failures.append("Recharge progress should be mid-way, got %f" % cc.shuriken_recharge_progress())
	cc._tick_shuriken(CombatController.SHURIKEN_RECHARGE)
	if cc.shuriken_ammo != 1:
		failures.append("Expected one recharged star, got %d" % cc.shuriken_ammo)

	# 3. Soft aim: locks onto an enemy ahead, ignores one behind
	# (enemies left in the group by earlier suites would steal the lock)
	var strays: Array[Node] = tree.get_nodes_in_group(&"enemies")
	for s in strays:
		s.remove_from_group(&"enemies")
	var enemy_scene: PackedScene = load("res://scenes/enemies/enemy_base.tscn")
	var enemy: Node2D = enemy_scene.instantiate() as Node2D
	arena.add_child(enemy)
	enemy.add_to_group(&"enemies")
	enemy.global_position = Vector2(300.0, -60.0)
	var aim: Vector2 = cc.shuriken_aim(Vector2.ZERO, 1.0)
	if aim.y >= 0.0 or aim.x <= 0.0:
		failures.append("Aim should tilt up-right toward the enemy, got %s" % str(aim))
	var aim_back: Vector2 = cc.shuriken_aim(Vector2.ZERO, -1.0)
	if not aim_back.is_equal_approx(Vector2.LEFT):
		failures.append("Enemy behind should be ignored, got %s" % str(aim_back))

	# 4. Impact: damage + poise through the hurtbox; i-frames block HP, not poise
	var hc: HealthComponent = enemy.get_node("HealthComponent") as HealthComponent
	var pc: PoiseComponent = enemy.get_node("PoiseComponent") as PoiseComponent
	var hp0: int = hc.current_health
	var poise0: float = pc.current_poise
	var star := Shuriken.new()
	arena.add_child(star)
	star._handle_impact(enemy)
	if hc.current_health != hp0 - 1:
		failures.append("Shuriken should deal 1 damage, HP %d -> %d" % [hp0, hc.current_health])
	if pc.current_poise >= poise0:
		failures.append("Shuriken should chip poise, %f -> %f" % [poise0, pc.current_poise])
	var poise1: float = pc.current_poise
	var star2 := Shuriken.new()
	arena.add_child(star2)
	star2._handle_impact(enemy)
	if hc.current_health != hp0 - 1:
		failures.append("Second star inside i-frames should not cost HP")
	if pc.current_poise >= poise1 and not pc.is_staggered:
		failures.append("Second star should still chip poise through i-frames")

	arena.queue_free()
	for s in strays:
		if is_instance_valid(s):
			s.add_to_group(&"enemies")
	return failures
