class_name BossKiiro
extends Batkhan

## KIIRO, the Batkhan Alpha (Zodiac Shadows Chapter III boss, the yellow mask).
## The Batkhan flight (batkhan.gd) on a boss body: data/zodiac/enemies/boss_kiiro.json
## makes it faster, harder-hitting and quicker to screech. This script adds:
##   OPENING   it screeches the moment it sees you (the hero is lit for the whole room).
##   PHASES    at 66 % and 33 % health it calls SUMMON Batkhan out of the dark.
##   WEAKNESS  light: a Scream / Full Flash wavefront within LIGHT_RANGE drops it out of
##             the sky for a long stun (flight "stun_time") - the window to strike.
##   BALANCE   the Tiger talisman cracks its shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)

const PHASES: Array = [0.66, 0.33]
const SUMMON: Array = [2, 3]
const SUMMON_KIND: String = "batkhan"

var phase: int = 1
var summoned: Array[Node2D] = []
var _echo_hit: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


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
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	while phase - 1 < PHASES.size() and frac <= float(PHASES[phase - 1]):
		_summon(int(SUMMON[phase - 1]))
		phase += 1
		phase_changed.emit(phase)
		Ch3Style.banner(self, "THE ALPHA CALLS ITS SWARM")


func _summon(n: int) -> void:
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var hero: Node2D = _hero()
	var cols: int = int(bounds.size.x / 32)
	var hero_tile: int = int(hero.global_position.x / 32.0) if hero != null else cols / 2
	for i in n:
		# Far from the hero, high up: they come out of the dark, not on top of you.
		var x: int = 4 + (i * (cols - 8)) / maxi(n - 1, 1)
		if absi(x - hero_tile) < 6:
			x = clampi(x + (8 if x >= hero_tile else -8), 3, cols - 4)
		var b: Node2D = EntitySpawner.spawn_villain(SUMMON_KIND, Vector2i(x, 6), get_parent() as Node2D, graph)
		if b == null:
			continue
		summoned.append(b)
		if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
			b.call_deferred("alert_to", hero.global_position)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	for b in summoned:
		if is_instance_valid(b):
			var hc: HealthComponent = b.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null and hc.is_alive():
				hc.is_invulnerable = false
				hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	summoned.clear()
	boss_defeated.emit()
