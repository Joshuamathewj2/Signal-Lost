class_name BossIkazuki
extends Samuraikhan

## IKAZUKI, the Samuraikhan Shogun (Zodiac Shadows Chapter V boss, the blue mask).
## Samuraikhan rules, on a boss body (data/zodiac/enemies/boss_ikazuki.json):
##   ARMOUR     while whole, blows land at half strength (rounded down, min 1 kept).
##   SHATTER    light (Scream / Full Flash within SHATTER_RANGE, or a Normal pulse within
##              Samuraikhan.NORMAL_RANGE) shatters it for SHATTER_TIME s: a stagger, no
##              guard, full damage. It re-forms; light it again.
##   IAIDO      every IAIDO_EVERY s (phase-scaled) a forced lightning dash-cut.
##   PHASES     at 66 % and 33 % he calls Samuraikhan.
##   BALANCE    the Tiger talisman cracks his shield too: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)
signal armour_shattered

const SHATTER_RANGE: float = 320.0
const SHATTER_TIME: float = 4.0
const PHASES: Array = [0.66, 0.33]
const SUMMON: Array = [1, 2]
const IAIDO_EVERY: Array = [0.0, 8.0, 6.5, 5.0]
const SUMMON_KIND: String = "samuraikhan"

var phase: int = 1
var opened: bool = false
var summoned: Array[Node2D] = []
var _iaido_t: float = 0.0
var _adjusting: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


func armoured() -> bool:
	return cracked_left <= 0.0


func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if is_dead or profile == null:
		return
	var reach: float = SHATTER_RANGE if profile.id == &"scream" else (NORMAL_RANGE if profile.id == &"normal" else 0.0)
	if reach > 0.0 and origin.distance_to(global_position) <= reach:
		shatter()


## Public for tests.
func shatter() -> void:
	cracked_left = SHATTER_TIME
	stagger(1.5)
	_show_tell("✶", 0.8)
	armour_shattered.emit()
	Ch3Style.banner(self, "THE SHOGUN'S ARMOUR SHATTERS - STRIKE")


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if not opened and not is_dead:
		opened = true
		iaido()


func iaido() -> bool:
	if is_dead or not is_inside_tree():
		return false
	if state_machine != null and state_machine.current != null and String(state_machine.current.name) in ["Attack", "Stagger"]:
		return false
	if not _force_attack("iaido", 0.55):
		return false
	_iaido_t = 0.0
	return true


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not opened:
		return
	var every: float = float(IAIDO_EVERY[clampi(phase, 0, IAIDO_EVERY.size() - 1)])
	_iaido_t += delta
	if every > 0.0 and _iaido_t >= every and not iaido():
		_iaido_t = every - 0.5


func _on_boss_damaged(amount: int, _kb: Vector2) -> void:
	if is_dead or health_component == null or _adjusting:
		return
	_adjusting = true
	if armoured() and amount > 1:
		# Whole armour: half the blow comes back.
		health_component.current_health = mini(health_component.max_health, health_component.current_health + amount / 2)
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	if Zodiac != null and Zodiac.effect("tiger") and amount > 0:
		health_component.current_health = maxi(0, health_component.current_health - amount)
		health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	_adjusting = false
	if not health_component.is_alive():
		return
	opened = true
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	while phase - 1 < PHASES.size() and frac <= float(PHASES[phase - 1]):
		_summon(int(SUMMON[phase - 1]))
		phase += 1
		phase_changed.emit(phase)
		Ch3Style.banner(self, "THE SHOGUN CALLS HIS GUARD")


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
