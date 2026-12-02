class_name BossMosugurin
extends EnemyBase

## MOSUGURIN, the Hundred-Legs (Zodiac Shadows Chapter VIII boss, the olive one-horn mask).
## Brain and blows: data/zodiac/enemies/boss_mosugurin.json. This script adds:
##   BROOD      every BROOD_EVERY s (phase-scaled) it breeds BROOD_SIZE Minikhan around
##              itself, never more than BROOD_CAP alive at once.
##   LIGHT-EATER an aura: within AURA px the hero's pulse battery drains AURA_DRAIN / s.
##   FISH       its weakness, as the card says: a fish lure in range makes it stop and eat
##              (FISH_STUN s of stagger) while its brood swarms the bait.
##   BALANCE    the Tiger talisman cracks its shield: hits land twice.

signal boss_defeated
signal phase_changed(new_phase: int)
signal brooded(count: int)
signal ate_fish

const PHASES: Array = [0.66, 0.33]
const BROOD_EVERY: Array = [0.0, 7.0, 5.5, 4.0]
const BROOD_SIZE: int = 3
const BROOD_CAP: int = 8
const AURA: float = 220.0
const AURA_DRAIN: float = 8.0
const FISH_STUN: float = 3.0
const BROOD_KIND: String = "minikhan"

var phase: int = 1
var opened: bool = false
var brood: Array[Node2D] = []
var _brood_t: float = 0.0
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
		breed()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if hero != null and hero.global_position.distance_to(global_position) <= AURA:
		var bat: Node = hero.get_node_or_null("Battery")
		if bat != null:
			bat.set("energy", maxf(0.0, float(bat.get("energy")) - AURA_DRAIN * delta))
	if not opened:
		return
	var every: float = float(BROOD_EVERY[clampi(phase, 0, BROOD_EVERY.size() - 1)])
	_brood_t += delta
	if every > 0.0 and _brood_t >= every:
		breed()


## Breeds a clutch of Minikhan around it. Public for tests.
func breed() -> int:
	_brood_t = 0.0
	brood = brood.filter(func(m: Node2D) -> bool: return is_instance_valid(m) and not bool(m.get("is_dead")))
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var row: int = int(floor((EnemyBase.feet_y(self) - 1.0) / 32.0))
	var col: int = int(global_position.x / 32.0)
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var made: int = 0
	for i in BROOD_SIZE:
		if brood.size() >= BROOD_CAP:
			break
		var m: Node2D = EntitySpawner.spawn_villain(BROOD_KIND, Vector2i(col + (i - 1) * 2, row), get_parent() as Node2D, graph)
		if m == null:
			continue
		brood.append(m)
		made += 1
		if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
			m.call_deferred("alert_to", hero.global_position)
	if made > 0:
		brooded.emit(made)
	return made


## Fish lure in range: it stops to eat. Called by scenes/zodiac/props/fish_lure.gd.
func on_fish_lure(_pos: Vector2, _duration: float) -> void:
	if is_dead:
		return
	stagger(FISH_STUN)
	_show_tell("♥", FISH_STUN)
	ate_fish.emit()
	Ch3Style.banner(self, "MOSUGURIN CANNOT RESIST THE FISH - STRIKE")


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
		phase += 1
		phase_changed.emit(phase)
		breed()
		Ch3Style.banner(self, "THE HUNDRED LEGS BREED FASTER")


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	for m in brood:
		if is_instance_valid(m):
			var hc: HealthComponent = m.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null and hc.is_alive():
				hc.is_invulnerable = false
				hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	brood.clear()
	boss_defeated.emit()
