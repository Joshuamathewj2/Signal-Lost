class_name TalismanFx
extends RefCounted

## TalismanFx: the small world pieces the talismans create (Zodiac Shadows).
## Placeholder visuals are drawn, unshaded so they read in total darkness; Flow art
## for auras / effects can replace each _draw later (assets/zodiac/fx/).

const UNIT_TILE: float = 32.0


static func unshaded() -> CanvasItemMaterial:
	var m := CanvasItemMaterial.new()
	m.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return m


## A pulse of light at `origin` through the room's SonarSystem (tier 0 whisper,
## 1 normal, 2 scream). noisy = also a NoiseEvent from the hero (fire, flashes).
static func light_burst(from: Node, origin: Vector2, tier: int, noisy: bool = true) -> void:
	if from == null or not from.is_inside_tree():
		return
	var profile: PulseProfile = GameConfig.pulse_for_tier(tier)
	var sonar: Node = from.get_tree().get_first_node_in_group(&"sonar_system")
	if sonar != null and profile != null and sonar.has_method("spawn"):
		sonar.call("spawn", profile, origin)
	if noisy and profile != null and NoiseBus != null:
		var hero: Node = from.get_tree().get_first_node_in_group(&"player")
		NoiseBus.emit_noise(NoiseEvent.make(origin, profile.noise_radius(), profile.loudness, NoiseEvent.NoiseType.PULSE, hero))


## The hero's drawn sprite (PlayerVisual.sprite), or null.
static func hero_sprite(hero: Node) -> Node2D:
	var vis: Node = hero.get_node_or_null("Visual") if hero != null else null
	return vis.get("sprite") as Node2D if vis != null and "sprite" in vis else null


## Rings in the colours of the running stones, around the hero.
class Aura extends Node2D:
	var controller: Node = null
	var _t: float = 0.0
	var _ghosted: bool = false
	var _drawn: bool = false

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 2
		position = Vector2(0, -16)

	func _process(delta: float) -> void:
		_t += delta
		var ok: bool = controller != null and is_instance_valid(controller)
		var hidden_now: bool = ok and (controller.is_active("snake") or controller.is_active("monkey"))
		# The inner sprite's self_modulate: the Visual's own modulate is reset by hurt flashes
		# and faded by the death animation (which we leave alone).
		var spr: CanvasItem = TalismanFx.hero_sprite(get_parent())
		if spr != null and (hidden_now or _ghosted):
			spr.self_modulate.a = 0.3 + 0.08 * sin(_t * 5.0) if hidden_now else 1.0
		_ghosted = hidden_now
		var any: bool = ok and not (controller.active_left as Dictionary).is_empty()
		if any or _drawn:
			queue_redraw()
		_drawn = any

	func _draw() -> void:
		if controller == null or not is_instance_valid(controller):
			return
		var i: int = 0
		for id in controller.active_left.keys():
			var col: Color = Zodiac.stone_color(Zodiac.stone(String(id))) if Zodiac != null else Color.WHITE
			var r: float = 22.0 + 5.0 * float(i) + 1.5 * sin(_t * 6.0 + float(i))
			var a: float = 0.35 + 0.2 * sin(_t * 4.0 + float(i))
			if String(id) == "dog":
				draw_circle(Vector2.ZERO, r, Color(col, 0.12))
			draw_arc(Vector2.ZERO, r, 0.0, TAU, 32, Color(col, a), 1.5)
			i += 1


## Pig: heat silhouettes of every villain nearby, through any darkness.
class Thermal extends Node2D:
	const HEAT: Array[Color] = [Color(0.9, 0.1, 0.05, 0.25), Color(1.0, 0.45, 0.05, 0.35), Color(1.0, 0.9, 0.3, 0.55)]
	var _t: float = 0.0

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 40

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
		if hero == null:
			return
		for e in get_tree().get_nodes_in_group(&"enemies"):
			var n: Node2D = e as Node2D
			if n == null or bool(n.get("is_dead")) or n.global_position.distance_to(hero.global_position) > 900.0:
				continue
			var p: Vector2 = to_local(n.global_position)
			var tall: float = 34.0 if not n.is_in_group(&"boss") else 110.0
			var flick: float = 0.8 + 0.2 * sin(_t * 9.0 + p.x)
			for k in range(3):
				var w: float = (10.0 + tall * 0.18) * (1.0 - 0.28 * float(k))
				var col: Color = HEAT[k]
				col.a *= flick
				draw_circle(p + Vector2(0, -tall * 0.25), w, col)
				draw_circle(p + Vector2(0, tall * 0.2), w * 0.85, col)


## Sheep: the spirit double. Flies with the move keys; Pulse lights silently.
class Spirit extends Node2D:
	var controller: Node = null
	var speed: float = 240.0
	var _t: float = 0.0
	var _pulse_cd: float = 0.0
	const LEASH: float = 640.0

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 30
		add_to_group(&"zodiac_spirit")

	func _process(delta: float) -> void:
		_t += delta
		_pulse_cd = maxf(0.0, _pulse_cd - delta)
		var v := Vector2(Input.get_axis(&"move_left", &"move_right"), 0.0)
		if Input.is_action_pressed(&"jump"):
			v.y -= 1.0
		if Input.is_action_pressed(&"sneak"):
			v.y += 1.0
		global_position += v.normalized() * speed * delta if v != Vector2.ZERO else Vector2.ZERO
		var hero: Node2D = controller.get("player") as Node2D if controller != null and is_instance_valid(controller) else null
		if hero != null and global_position.distance_to(hero.global_position) > LEASH:
			global_position = hero.global_position + (global_position - hero.global_position).limit_length(LEASH)
		if Input.is_action_just_pressed(&"pulse") and _pulse_cd <= 0.0 and controller != null:
			_pulse_cd = 0.9
			controller.call("spirit_pulse", global_position)
		queue_redraw()

	func _draw() -> void:
		var col := Color(0.13, 0.83, 0.71)
		var bob: float = sin(_t * 3.0) * 2.0
		draw_circle(Vector2(0, -14 + bob), 6.0, Color(col, 0.7))
		draw_line(Vector2(0, -8 + bob), Vector2(0, 8 + bob), Color(col, 0.6), 4.0)
		draw_arc(Vector2(0, bob), 18.0 + sin(_t * 5.0) * 2.0, 0.0, TAU, 24, Color(col, 0.3), 1.0)


## Rat: a temple guardian brought to life for the stone's duration. Walks to the nearest
## villain and strikes; villains ignore it (it is stone: it cannot be hurt).
class Guardian extends CharacterBody2D:
	var damage: int = 1
	var _scan: float = 0.0
	var _target: Node2D = null
	var _cd: float = 0.0
	var _t: float = 0.0
	var _dying: float = -1.0
	const SPEED: float = 110.0
	const REACH: float = 38.0

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 3
		collision_layer = 0
		collision_mask = 1 | 2
		var cs := CollisionShape2D.new()
		var sh := RectangleShape2D.new()
		sh.size = Vector2(18, 30)
		cs.shape = sh
		add_child(cs)

	func crumble() -> void:
		_dying = 0.5

	func _physics_process(delta: float) -> void:
		_t += delta
		if _dying >= 0.0:
			_dying -= delta
			modulate.a = maxf(_dying * 2.0, 0.0)
			if _dying <= 0.0:
				queue_free()
			queue_redraw()
			return
		velocity.y = minf(velocity.y + 1800.0 * delta, 900.0)
		# Re-pick a target 5 times a second, not every physics tick.
		_scan -= delta
		if _scan <= 0.0 or _target == null or not is_instance_valid(_target) or bool(_target.get("is_dead")):
			_scan = 0.2
			_target = null
			var near: float = 420.0
			for e in get_tree().get_nodes_in_group(&"enemies"):
				var n: Node2D = e as Node2D
				if n == null or bool(n.get("is_dead")):
					continue
				var d0: float = n.global_position.distance_to(global_position)
				if d0 < near:
					near = d0
					_target = n
		var target: Node2D = _target if _target != null and is_instance_valid(_target) else null
		var best: float = target.global_position.distance_to(global_position) if target != null else 9999.0
		_cd = maxf(0.0, _cd - delta)
		velocity.x = 0.0
		if target != null:
			var dx: float = target.global_position.x - global_position.x
			if absf(dx) > REACH * 0.8:
				velocity.x = signf(dx) * SPEED
			elif _cd <= 0.0 and best <= REACH * 1.6:
				_cd = 0.9
				var hc: HealthComponent = target.get_node_or_null("HealthComponent") as HealthComponent
				if hc != null:
					hc.take_damage(damage, Vector2(signf(dx) * 220.0, -60.0), &"guardian")
				var pc: Node = target.get_node_or_null("PoiseComponent")
				if pc != null and pc.has_method("damage_poise"):
					pc.call("damage_poise", 25.0)
		move_and_slide()
		queue_redraw()

	func _draw() -> void:
		var stone := Color(0.55, 0.55, 0.6)
		draw_rect(Rect2(-9, -15, 18, 30), Color(stone, 0.9))
		draw_rect(Rect2(-12, -22, 24, 8), Color(stone.darkened(0.3), 0.95))
		var glow: float = 0.6 + 0.4 * sin(_t * 5.0)
		draw_circle(Vector2(0, -6), 4.0, Color(1.0, 0.75, 0.3, glow))
		draw_circle(Vector2(0, -6), 9.0, Color(1.0, 0.6, 0.2, 0.2 * glow))
		if _cd > 0.6:
			draw_arc(Vector2(0, -4), 26.0, -0.8, 0.8, 10, Color(1, 1, 1, 0.6), 2.0)


## An expanding ring (Dragon fire, Tiger balance).
class Burst extends Node2D:
	var color: Color = Color.WHITE
	var radius: float = 110.0
	var yin_yang: bool = false
	var _t: float = 0.0
	const LIFE: float = 0.6

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 25

	func _process(delta: float) -> void:
		_t += delta
		if _t >= LIFE:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var k: float = _t / LIFE
		var r: float = radius * (0.3 + 0.7 * k)
		draw_circle(Vector2.ZERO, r, Color(color, 0.18 * (1.0 - k)))
		draw_arc(Vector2.ZERO, r, 0.0, TAU, 48, Color(color, 0.9 * (1.0 - k)), 3.0)
		if yin_yang:
			var s: float = 26.0
			draw_circle(Vector2.ZERO, s, Color(1, 1, 1, 1.0 - k))
			draw_arc(Vector2.ZERO, s, PI * 0.5, PI * 1.5, 24, Color(0, 0, 0, 1.0 - k), s)
			draw_circle(Vector2(0, -s * 0.5), s * 0.5, Color(0, 0, 0, 1.0 - k))
			draw_circle(Vector2(0, s * 0.5), s * 0.5, Color(1, 1, 1, 1.0 - k))


## Pig's eye-beam: a fading heat line.
class Beam extends Node2D:
	var length: float = 260.0
	var _t: float = 0.0

	func _ready() -> void:
		material = TalismanFx.unshaded()
		z_index = 25

	func _process(delta: float) -> void:
		_t += delta
		if _t >= 0.35:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var a: float = 1.0 - _t / 0.35
		draw_line(Vector2.ZERO, Vector2(length, 0), Color(1.0, 0.35, 0.6, 0.35 * a), 9.0)
		draw_line(Vector2.ZERO, Vector2(length, 0), Color(1.0, 0.85, 0.9, a), 2.5)
