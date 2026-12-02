class_name BossMidori
extends EnemyBase

## MIDORI, the Sumokhan Titan (Zodiac Shadows Chapter IV boss, the green mask).
## Brain and attacks: data/zodiac/enemies/boss_midori.json (the Sumo brain, bigger).
## This script adds:
##   MOUNTAIN QUAKE  every QUAKE_EVERY s (phase-scaled) a forced arena-wide shockwave with
##                   a long wind-up: jump it, or hover over it with the Rooster.
##   WINDED          the quake costs him: WINDED_TIME s of stagger right after - the window.
##   PHASES          at 66 % and 33 % health he calls Sumokhan.
##   BALANCE         the Tiger talisman cracks his shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)
signal quaked

const PHASES: Array = [0.66, 0.33]
const SUMMON: Array = [1, 2]
const QUAKE_EVERY: Array = [0.0, 10.0, 8.0, 6.5]
const WINDED_TIME: float = 2.0
const SUMMON_KIND: String = "sumokhan"

var phase: int = 1
var quakes: int = 0
var summoned: Array[Node2D] = []
var opened: bool = false
var _quake_t: float = 0.0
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
		mountain_quake()


## The quake, then winded. Public for tests.
func mountain_quake() -> bool:
	if is_dead or not is_inside_tree():
		return false
	if state_machine != null and state_machine.current != null and String(state_machine.current.name) in ["Attack", "Stagger"]:
		return false
	if not _force_attack("quake", 0.9):
		return false
	quakes += 1
	_quake_t = 0.0
	quaked.emit()
	Ch3Style.banner(self, "MOUNTAIN QUAKE - GET OFF THE GROUND" if quakes == 1 else "MOUNTAIN QUAKE")
	get_tree().create_timer(1.25, false).timeout.connect(func() -> void:
		if is_instance_valid(self) and not is_dead:
			stagger(WINDED_TIME)
			_show_tell("~", WINDED_TIME))
	return true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not opened:
		return
	var every: float = float(QUAKE_EVERY[clampi(phase, 0, QUAKE_EVERY.size() - 1)])
	if every <= 0.0:
		return
	_quake_t += delta
	if _quake_t >= every and not mountain_quake():
		_quake_t = every - 0.5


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
		Ch3Style.banner(self, "THE TITAN CALLS HIS MOUNTAINS")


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
		ParticlesFactory.spawn_landing_dust(get_parent(), s.global_position)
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
