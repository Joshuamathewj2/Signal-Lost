class_name BossRairakku
extends EnemyBase

## RAIRAKKU, the crimson Oni (Zodiac Shadows Chapter I boss, docs/zodiac/ZODIAC_DESIGN.md §6).
## Brain, attacks and senses come from data/enemies/boss_rairakku.json on the shared
## EnemyBase; this script only adds the mask's power:
##   SHADOW SPLIT  on first sight (the showpiece), then at 66 % and 33 % health, the
##                 Oni vanishes in smoke and returns among 3 / 3 / 4 shadow clones that
##                 look exactly like it (rairakku_clone, 2 HP).
##   THE TELL      only the real Rairakku's eyes catch the light: two red glints, drawn
##                 only where a pulse (or Full Flash) actually lights its face.
##   PUNISHMENT    echo_sprint (JSON): a loud pulse pulls it to where you stood.
##   BALANCE       the Tiger talisman cracks its shield: hits land twice.
## When it falls, every clone dissolves with it.

signal boss_defeated
signal phase_changed(new_phase: int)
signal split(clone_count: int)

const CLONE_KIND: String = "rairakku_clone"
const SPLITS: Array = [
	{"at": 1.01, "clones": 3},   # first sight: the showpiece
	{"at": 0.66, "clones": 3},
	{"at": 0.33, "clones": 4},
]
const CLONE_SPACING: float = 84.0
const EYE_OFFSET: Vector2 = Vector2(20.0, -55.0)

var phase: int = 0
var clones: Array[Node2D] = []
var _eyes: Node2D = null
var _echo_hit: bool = false
## A split that had nowhere to land (airborne, cramped ledge) waits for solid floor.
var _split_pending: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)
	_eyes = _EyeGlint.new()
	_eyes.name = "EyeGlint"
	_eyes.position = EYE_OFFSET
	add_child(_eyes)


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if phase == 0 and not is_dead:
		_shadow_split()


func face(dir: int) -> void:
	super.face(dir)
	if _eyes != null:
		_eyes.position.x = absf(EYE_OFFSET.x) * float(dir)


func _on_boss_damaged(amount: int, _kb: Vector2) -> void:
	if is_dead or health_component == null:
		return
	# Tiger (spiritual balance): the mask's shield cracks, every hit lands twice.
	# (take_damage emits `died` itself right after this returns if health hit 0.)
	if Zodiac != null and Zodiac.effect("tiger") and not _echo_hit and amount > 0:
		_echo_hit = true
		health_component.current_health = maxi(0, health_component.current_health - amount)
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		_echo_hit = false
	if is_dead or not health_component.is_alive():
		return
	# Struck before he ever saw you (phase 0): the showpiece split happens now.
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	if phase < SPLITS.size() and frac <= float(SPLITS[phase]["at"]):
		_shadow_split()


## Vanish in smoke and return among clones. Public for tests.
func _shadow_split() -> void:
	if phase >= SPLITS.size() or not is_inside_tree():
		return
	if not is_on_floor():
		_split_pending = true
		return
	_split_pending = false
	var n: int = int(SPLITS[phase]["clones"])
	phase += 1
	phase_changed.emit(phase)
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("play_anim"):
		vis.call("play_anim", &"split")
	_prune_clones()
	var room: Node = _room()
	var parent: Node2D = get_parent() as Node2D
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var feet: float = EnemyBase.feet_y(self)
	var row: int = int(floor((feet - 1.0) / 32.0))
	# Slots left and right of the Oni; the real one takes a random slot too.
	var slots: Array[float] = [global_position.x]
	for i in range(1, n + 1):
		var side: float = -1.0 if i % 2 == 1 else 1.0
		slots.append(global_position.x + side * CLONE_SPACING * float((i + 1) / 2))
	slots = slots.filter(func(x: float) -> bool: return _standable(x, feet))
	slots.shuffle()
	_smoke(global_position)
	if not slots.is_empty():
		global_position.x = slots.pop_back()
		_smoke(global_position)
	var made: int = 0
	for x in slots:
		if made >= n:
			break
		var c: Node2D = EntitySpawner.spawn_villain(CLONE_KIND, Vector2i(int(floor(x / 32.0)), row), parent, graph)
		if c == null:
			continue
		c.global_position.x = x
		clones.append(c)
		made += 1
		_smoke(c.global_position)
	split.emit(made)
	var host: Node = get_tree().get_first_node_in_group(&"chapter_host")
	if host != null and host.has_method("_prompt"):
		host.call("_prompt", "RAIRAKKU SPLITS INTO SHADOWS - ONLY THE REAL EYES CATCH THE LIGHT" if phase == 1 else "MORE SHADOWS")
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.35)


## True when an x on our floor row is open air above solid ground.
func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if _split_pending and not is_dead and is_on_floor():
		_shadow_split()


func _standable(x: float, feet: float) -> bool:
	var space: PhysicsDirectSpaceState2D = get_world_2d().direct_space_state
	var q := PhysicsPointQueryParameters2D.new()
	q.collision_mask = 1
	q.position = Vector2(x, feet - 16.0)
	if not space.intersect_point(q, 1).is_empty():
		return false
	q.position = Vector2(x, feet + 8.0)
	q.collision_mask = 1 | 2  # one-way platforms count as floor
	return not space.intersect_point(q, 1).is_empty()


func _room() -> Node:
	var n: Node = get_parent()
	while n != null and not ("platform_graph" in n):
		n = n.get_parent()
	return n


func _prune_clones() -> void:
	clones = clones.filter(func(c: Node2D) -> bool: return is_instance_valid(c) and not bool(c.get("is_dead")))


func _smoke(at: Vector2) -> void:
	if get_parent() != null:
		ParticlesFactory.spawn_landing_dust(get_parent(), at)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	_prune_clones()
	for c in clones:
		var hc: HealthComponent = c.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null and hc.is_alive():
			hc.is_invulnerable = false
			hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	clones.clear()
	if _eyes != null:
		_eyes.visible = false
	boss_defeated.emit()


## Two red eye glints, only where light actually reaches the face.
class _EyeGlint extends Node2D:
	var _t: float = 0.0
	var _lit: float = 0.0

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
		z_index = 5

	func _process(delta: float) -> void:
		_t += delta
		var want: float = 0.0
		if PulseRegistry != null and PulseRegistry.reveal_at(global_position) > 0.08:
			want = 1.0
		_lit = move_toward(_lit, want, delta * 6.0)
		visible = _lit > 0.01
		if visible:
			queue_redraw()

	func _draw() -> void:
		var flick: float = 0.75 + 0.25 * sin(_t * 17.0)
		for x in [-5.0, 5.0]:
			draw_circle(Vector2(x, 0.0), 6.0, Color(1.0, 0.0, 0.0, 0.25 * _lit * flick))
			draw_circle(Vector2(x, 0.0), 2.4, Color(1.0, 0.15, 0.1, _lit * flick))
			draw_line(Vector2(x - 7.0, 0.0), Vector2(x + 7.0, 0.0), Color(1.0, 0.6, 0.5, 0.6 * _lit * flick), 1.0)
