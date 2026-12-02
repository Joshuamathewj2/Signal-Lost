class_name BossAka
extends Mantiskhan

## AKA, the Mantiskhan Queen (Zodiac Shadows Chapter IX boss, the red flame mask).
## Mantiskhan pair-hunting on a boss body (data/zodiac/enemies/boss_aka.json):
##   ESCORT    on first sight she calls a Mantiskhan that becomes her flanker - the pair
##             pincers you whenever you stand between them. Kill the escort and she
##             calls another after ESCORT_RESPAWN s.
##   SWARM     at 50 % health a whole extra pair joins.
##   BALANCE   the Tiger talisman cracks her shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)

const ESCORT_RESPAWN: float = 6.0
const SUMMON_KIND: String = "mantiskhan"

var phase: int = 1
var opened: bool = false
var summoned: Array[Node2D] = []
var _escort_t: float = 0.0
var _echo_hit: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


func _pair() -> void:
	pass  # the Queen takes her own escort instead of pairing with a room Mantiskhan


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if not opened and not is_dead:
		opened = true
		call_escort()


## Summons a flanker and pairs with it. Public for tests.
func call_escort() -> Node2D:
	var m: Mantiskhan = _summon_one() as Mantiskhan
	if m == null:
		return null
	if m.partner != null and is_instance_valid(m.partner):
		m.partner.partner = null
	partner = m
	m.partner = self
	is_flanker = false
	m.is_flanker = true
	Ch3Style.banner(self, "THE QUEEN CALLS HER BLADE - ONE IN FRONT, ONE BEHIND")
	return m


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead or not opened:
		return
	if not _partner_ok():
		_escort_t += delta
		if _escort_t >= ESCORT_RESPAWN:
			_escort_t = 0.0
			call_escort()


func _summon_one() -> Node2D:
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
	var s: Node2D = EntitySpawner.spawn_villain(SUMMON_KIND, Vector2i(int(spots[0]), row), get_parent() as Node2D, graph)
	if s == null:
		return null
	summoned.append(s)
	if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
		s.call_deferred("alert_to", hero.global_position)
	return s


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
	if phase == 1 and frac <= 0.5:
		phase = 2
		phase_changed.emit(phase)
		var a: Mantiskhan = _summon_one() as Mantiskhan
		var b: Mantiskhan = _summon_one() as Mantiskhan
		if a != null and b != null:
			a.partner = b
			b.partner = a
			a.is_flanker = true
			b.is_flanker = false
		Ch3Style.banner(self, "THE SWARM ANSWERS THE QUEEN")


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
