class_name Mantiskhan
extends EnemyBase

## MANTISKHAN (Zodiac Shadows Chapter IX, Aka's mask): insect blades that hunt in pairs.
##   PAIRS    each Mantiskhan takes the nearest free one in the room as its partner.
##   FLANK    while the pair hunts, the flanker keeps heading for a point behind the
##            hero (FLANK_DIST px past their back) - one in front, one behind.
##   PINCER   when both partners are within PINCER_RANGE on opposite sides of the hero,
##            both force their "pincer" attack at once (tell "><"). Step out of the
##            middle, or take one down first.
## A lone Mantiskhan (partner dead) simply fights.

signal pincer

const FLANK_DIST: float = 90.0
const PINCER_RANGE: float = 110.0
const PINCER_COOLDOWN: float = 4.0
const FLANK_EVERY: float = 1.2

var partner: Mantiskhan = null
var is_flanker: bool = false
var _flank_t: float = 0.0
var _pincer_cd: float = 2.0


func _ready() -> void:
	super._ready()
	add_to_group(&"mantiskhan")
	_pair.call_deferred()


func _pair() -> void:
	if not is_inside_tree() or partner != null:
		return
	var best: Mantiskhan = null
	var best_d: float = INF
	for n in get_tree().get_nodes_in_group(&"mantiskhan"):
		var m: Mantiskhan = n as Mantiskhan
		if m == null or m == self or m.partner != null or m.is_dead:
			continue
		var d: float = m.global_position.distance_to(global_position)
		if d < best_d:
			best_d = d
			best = m
	if best != null:
		partner = best
		best.partner = self
		is_flanker = get_instance_id() < best.get_instance_id()
		best.is_flanker = not is_flanker


func _partner_ok() -> bool:
	return partner != null and is_instance_valid(partner) and not partner.is_dead


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	_pincer_cd = maxf(0.0, _pincer_cd - delta)
	if not _partner_ok():
		return
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if hero == null or (Zodiac != null and Zodiac.hero_hidden()):
		return
	var hunting: bool = awareness != null and float(awareness.get("value")) > 0.5
	if not hunting:
		return
	# Flanker: circle to the hero's back.
	if is_flanker:
		_flank_t -= delta
		if _flank_t <= 0.0:
			_flank_t = FLANK_EVERY
			var back: float = -float(EnemyBase.hero_facing(hero))
			if String(state_machine.current.name) in ["Patrol", "Return", "Search", "Investigate"]:
				state_machine.transition_to(&"Investigate", {"pos": hero.global_position + Vector2(back * FLANK_DIST, 0.0), "speed_mult": 1.5, "force": true})
	# Pincer: the flanker calls it so the pair fires once.
	if is_flanker and _pincer_cd <= 0.0 and _flanking(hero):
		_pincer_cd = PINCER_COOLDOWN
		partner._pincer_cd = PINCER_COOLDOWN
		strike_pincer()
		partner.strike_pincer()
		pincer.emit()


## True when the pair stands on opposite sides of the hero, both close.
func _flanking(hero: Node2D) -> bool:
	var a: float = global_position.x - hero.global_position.x
	var b: float = partner.global_position.x - hero.global_position.x
	return signf(a) != signf(b) and absf(a) <= PINCER_RANGE and absf(b) <= PINCER_RANGE \
			and absf(global_position.y - hero.global_position.y) < 50.0 and absf(partner.global_position.y - hero.global_position.y) < 50.0


## Public for tests.
func strike_pincer() -> bool:
	var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	if hero != null:
		face(1 if hero.global_position.x >= global_position.x else -1)
	_show_tell("><", 0.5)
	return _force_attack("pincer", 0.5)
