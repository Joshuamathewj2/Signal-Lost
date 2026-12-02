class_name BossKuro
extends Crabkhan

## KURO, the Crabkhan Colossus (Zodiac Shadows Chapter VII boss, the black mask).
## Crabkhan rules on a boss body (data/zodiac/enemies/boss_kuro.json): a shell that turns
## every frontal blow (an Ox-heavy blow cracks it), so the fight is about getting behind.
##   TEAR RAIN  every RAIN_EVERY s it weeps RAIN_PUDDLES tear puddles across the arena:
##              the floor gets slower and slower to cross.
##   PHASES     at 66 % and 33 % it calls Crabkhan.
##   BALANCE    the Tiger talisman cracks its shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)
signal tear_rain

const PHASES: Array = [0.66, 0.33]
const SUMMON: Array = [1, 2]
const RAIN_EVERY: float = 8.0
const RAIN_PUDDLES: int = 3
const SUMMON_KIND: String = "crabkhan"

var phase: int = 1
var opened: bool = false
var summoned: Array[Node2D] = []
var rains: int = 0
var _rain_t: float = 0.0
var _echo_hit: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if not opened and not is_dead:
		opened = true
		rain()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not opened:
		return
	_rain_t += delta
	if _rain_t >= RAIN_EVERY:
		rain()


## Tear puddles across the arena (away from the hero's feet). Public for tests.
func rain() -> void:
	_rain_t = 0.0
	rains += 1
	tear_rain.emit()
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var floor_y: float = EnemyBase.feet_y(self)
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	for i in RAIN_PUDDLES:
		var x: float = randf_range(96.0, float(bounds.size.x) - 96.0)
		if hero != null and absf(x - hero.global_position.x) < 60.0:
			x += 120.0 * (1.0 if randf() < 0.5 else -1.0)
		var puddle: Node2D = (load("res://scenes/zodiac/props/tear_puddle.gd") as GDScript).new() as Node2D
		puddle.set("lifetime", 12.0)
		puddle.set("width_px", 72.0)
		puddle.global_position = Vector2(x, floor_y)
		get_parent().add_child(puddle)
	Ch3Style.banner(self, "THE BLACK MASK WEEPS - THE FLOOR TURNS TO TEARS" if rains == 1 else "TEAR RAIN")


func _on_boss_damaged(amount: int, _kb: Vector2) -> void:
	if is_dead or health_component == null:
		return
	if Zodiac != null and Zodiac.effect("tiger") and not _echo_hit and amount > 0:
		_echo_hit = true
		health_component.current_health = maxi(0, health_component.current_health - amount)
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
		_echo_hit = false
	if not health_component.is_alive():
		return
	opened = true
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	while phase - 1 < PHASES.size() and frac <= float(PHASES[phase - 1]):
		_summon(int(SUMMON[phase - 1]))
		phase += 1
		phase_changed.emit(phase)
		Ch3Style.banner(self, "THE COLOSSUS CALLS ITS SHELLS")


func _summon(n: int) -> void:
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var cols: int = int(bounds.size.x / 32)
	var row: int = int(floor((EnemyBase.feet_y(self) - 1.0) / 32.0))
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var hero_tile: float = hero.global_position.x / 32.0 if hero != null else 0.0
	var spots: Array = [3, cols - 4, cols / 2]
	spots.sort_custom(func(a: int, b: int) -> bool: return absf(float(a) - hero_tile) > absf(float(b) - hero_tile))
	for x in spots.slice(0, n):
		var s: Node2D = EntitySpawner.spawn_villain(SUMMON_KIND, Vector2i(int(x), row), get_parent() as Node2D, graph)
		if s == null:
			continue
		summoned.append(s)
		if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
			s.call_deferred("alert_to", hero.global_position)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	for s in summoned:
		if is_instance_valid(s):
			var hc: HealthComponent = s.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null and hc.is_alive():
				hc.is_invulnerable = false
				hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	summoned.clear()
	boss_defeated.emit()
