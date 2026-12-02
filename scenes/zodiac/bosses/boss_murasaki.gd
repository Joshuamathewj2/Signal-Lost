class_name BossMurasaki
extends EnemyBase

## MURASAKI, Razorkhan Prime (Zodiac Shadows Chapter II boss, the violet mask).
## Brain and attacks: data/zodiac/enemies/boss_murasaki.json on the shared EnemyBase.
## This script adds:
##   BLADE STORM   three chained razor dashes across the arena (storm_1 > 2 > 3), the
##                 showpiece on first sight, then every STORM_EVERY s from phase II. The
##                 last dash ends in a long recovery: that is the punish window.
##   PHASE III     two Razorkhan join the duel (always outnumbered).
##   WEAKNESS      light blinds him: a Scream or Full Flash wavefront reaching him within
##                 BLIND_RANGE px staggers him (BLIND_TIME s, once per BLIND_COOLDOWN s).
##   BALANCE       the Tiger talisman cracks his shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)
signal blinded
signal storm_started

const PHASES: Array = [0.66, 0.33]
const STORM_EVERY: Array = [0.0, 0.0, 9.0, 6.5]   ## by phase (phase I: only the opening storm)
const BLIND_RANGE: float = 320.0
const BLIND_TIME: float = 1.4
const BLIND_COOLDOWN: float = 5.0
const SUMMON_KIND: String = "razorkhan"

var phase: int = 1
var opened: bool = false
var summoned: Array[Node2D] = []
var storms: int = 0
var _storm_t: float = 0.0
var _blind_ready_at: float = 0.0
var _echo_hit: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	add_to_group(&"wave_reactive")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if not opened and not is_dead:
		opened = true
		blade_storm()


## The storm: three chained razor dashes. Public for tests.
func blade_storm() -> bool:
	if is_dead or not is_inside_tree():
		return false
	# Never break the hero's window (stagger) or an attack already under way.
	if poise_component != null and poise_component.is_staggered:
		return false
	if state_machine != null and state_machine.current != null and String(state_machine.current.name) in ["Attack", "Stagger"]:
		return false
	var ok: bool = _force_attack("storm_1", 0.6)
	if ok:
		storms += 1
		_storm_t = 0.0
		storm_started.emit()
		Ch3Style.banner(self, "BLADE STORM" if storms > 1 else "MURASAKI - THE BLADE STORM. Wait for the last dash.")
	return ok


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not opened:
		return
	var every: float = float(STORM_EVERY[clampi(phase, 0, STORM_EVERY.size() - 1)])
	if every <= 0.0:
		return
	_storm_t += delta
	if _storm_t >= every:
		if not blade_storm():
			_storm_t = every - 0.5   # busy (staggered / mid-attack): try again shortly


## SonarSystem wavefront (group wave_reactive): a big light close by blinds him.
func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if is_dead or profile == null or profile.id != &"scream":
		return
	if origin.distance_to(global_position) > BLIND_RANGE:
		return
	var now: float = float(Time.get_ticks_msec()) / 1000.0
	if now < _blind_ready_at:
		return
	_blind_ready_at = now + BLIND_COOLDOWN
	stagger(BLIND_TIME)
	blinded.emit()
	Ch3Style.banner(self, "THE LIGHT BLINDS MURASAKI - STRIKE")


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
	if not opened:
		opened = true
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	while phase - 1 < PHASES.size() and frac <= float(PHASES[phase - 1]):
		phase += 1
		phase_changed.emit(phase)
		_storm_t = 0.0
		if phase == 3:
			_summon()
		Ch3Style.banner(self, "MURASAKI SHARPENS" if phase == 2 else "RAZORKHAN, TO ME")


func _summon() -> void:
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var row: int = int(floor((EnemyBase.feet_y(self) - 1.0) / 32.0))
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	# The two spots farthest from the hero: never drop a Razorkhan on top of them.
	var cols: int = int(bounds.size.x / 32)
	var spots: Array = [3, cols / 2, cols - 4]
	var hero_tile: float = hero.global_position.x / 32.0 if hero != null else 0.0
	spots.sort_custom(func(a: int, b: int) -> bool: return absf(float(a) - hero_tile) > absf(float(b) - hero_tile))
	for x_tile in spots.slice(0, 2):
		var r: Node2D = EntitySpawner.spawn_villain(SUMMON_KIND, Vector2i(x_tile, row), get_parent() as Node2D, graph)
		if r == null:
			continue
		summoned.append(r)
		ParticlesFactory.spawn_landing_dust(get_parent(), r.global_position)
		if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
			r.call_deferred("alert_to", hero.global_position)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	for r in summoned:
		if is_instance_valid(r):
			var hc: HealthComponent = r.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null and hc.is_alive():
				hc.is_invulnerable = false
				hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	summoned.clear()
	boss_defeated.emit()
