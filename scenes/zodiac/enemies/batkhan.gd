class_name Batkhan
extends EnemyBase

## BATKHAN (Zodiac Shadows Chapter III, Kiiro's mask): a flying Shadowkhan.
## Keeps EnemyBase's senses (vision in pulse light, hearing, awareness), health and
## hurtbox, but flies instead of walking: the ground Fighter and the walking state
## machine are switched off and this script steers the body.
##   PATROL   hovers around its roost, bobbing.
##   HUNT     once aware of the hero: holds a point above them (HOVER_ABOVE px).
##   SCREECH  on first sight and every SCREECH_EVERY s: lights the hero up (a pulse
##            of light at the hero, unless a talisman hides them) and alerts every
##            villain in SCREECH_RANGE. The hero is found without using their own light.
##   DIVE     a 0.45 s wind-up (wings flare), then a straight dive at where the hero
##            was; contact = one hit through the normal VillainHitbox / hurtbox path
##            (parry and guard work). Then it climbs back up.
##   WEAKNESS a Scream / Full Flash wavefront within LIGHT_RANGE px stuns it: it drops
##            towards the floor for STUN_TIME s, open to blades.
## Tuning: data/zodiac/enemies/batkhan.json "flight" block.

enum Mode { PATROL, HUNT, WINDUP, DIVE, RISE, STUN, DEAD }

const SCREECH_RANGE: float = 520.0
const LIGHT_RANGE: float = 300.0

var mode: Mode = Mode.PATROL
var roost: Vector2 = Vector2.ZERO
var flight: Dictionary = {}
var screeches: int = 0
var _t: float = 0.0
var _mode_t: float = 0.0
var _dive_target: Vector2 = Vector2.ZERO
var _dive_cd: float = 1.5
var _screech_cd: float = 0.0
var _hit_done: bool = false
var _seen_once: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"zodiac_flyers")
	add_to_group(&"wave_reactive")
	flight = enemy_data.get("flight", {}) if enemy_data is Dictionary else {}
	if fighter != null:
		fighter.auto_step = false
	if state_machine != null:
		state_machine.process_mode = Node.PROCESS_MODE_DISABLED
	has_gravity = false
	roost = global_position + Vector2(0.0, -float(flight.get("roost_lift", 40.0)))
	_play(&"hover")


func _f(key: String, def: float) -> float:
	return float(flight.get(key, def))


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


func _play(anim: StringName) -> void:
	var vis: Node = get_node_or_null("Visual")
	if vis != null and vis.has_method("play_anim"):
		vis.call("play_anim", anim)


func _set_mode(m: Mode) -> void:
	mode = m
	_mode_t = 0.0


func _aware() -> bool:
	if Zodiac != null and Zodiac.hero_hidden():
		return false
	if vision != null and vision.is_spotted:
		return true
	return awareness != null and float(awareness.get("value")) >= 0.6


func _physics_process(delta: float) -> void:
	_t += delta
	_mode_t += delta
	if is_dead:
		velocity.x = move_toward(velocity.x, 0.0, 400.0 * delta)
		velocity.y = minf(velocity.y + 1400.0 * delta, 700.0)
		move_and_slide()
		return
	_dive_cd = maxf(0.0, _dive_cd - delta)
	_screech_cd = maxf(0.0, _screech_cd - delta)
	var hero: Node2D = _hero()
	match mode:
		Mode.PATROL:
			var target := roost + Vector2(sin(_t * 0.8) * _f("patrol_range", 70.0), sin(_t * 2.4) * 6.0)
			_steer(target, _f("patrol_speed", 70.0), delta)
			if _aware():
				_set_mode(Mode.HUNT)
				if not _seen_once:
					_seen_once = true
					screech()
		Mode.HUNT:
			if hero == null or not _aware() and _mode_t > 4.0:
				_set_mode(Mode.PATROL)
				_play(&"hover")
				return
			var above := Vector2(hero.global_position.x - float(signi(int(hero.global_position.x - global_position.x))) * 40.0,
					hero.global_position.y - _f("hover_above", 110.0) + sin(_t * 2.4) * 8.0)
			_steer(above, _f("hunt_speed", 140.0), delta)
			_play(&"glide" if absf(velocity.x) > 40.0 else &"hover")
			if _screech_cd <= 0.0 and screeches > 0:
				screech()
			elif _dive_cd <= 0.0 and global_position.distance_to(hero.global_position) < _f("dive_range", 260.0):
				_dive_target = hero.global_position
				_set_mode(Mode.WINDUP)
				velocity = Vector2.ZERO
				_play(&"screech")
				_show_tell("!", 0.45)
		Mode.WINDUP:
			velocity = velocity.move_toward(Vector2.ZERO, 600.0 * delta)
			if _mode_t >= _f("dive_telegraph", 0.45):
				_set_mode(Mode.DIVE)
				_hit_done = false
				face(1 if _dive_target.x >= global_position.x else -1)
				velocity = (_dive_target - global_position).normalized() * _f("dive_speed", 430.0)
				_play(&"dive")
		Mode.DIVE:
			if not _hit_done and hero != null and global_position.distance_to(hero.global_position) < _f("contact", 30.0):
				_strike(hero)
			if _mode_t >= 0.6 or is_on_floor() or is_on_wall():
				_set_mode(Mode.RISE)
				_dive_cd = _f("dive_cooldown", 2.6)
				_play(&"rise")
		Mode.RISE:
			var up := Vector2(global_position.x, (hero.global_position.y if hero != null else roost.y) - _f("hover_above", 110.0))
			_steer(up, _f("hunt_speed", 140.0) * 1.2, delta)
			if _mode_t > 0.9:
				_set_mode(Mode.HUNT)
		Mode.STUN:
			velocity.x = move_toward(velocity.x, 0.0, 300.0 * delta)
			velocity.y = minf(velocity.y + 500.0 * delta, 160.0)
			if _mode_t >= _f("stun_time", 1.6):
				_set_mode(Mode.RISE)
				_play(&"rise")
	move_and_slide()


func _steer(target: Vector2, speed: float, delta: float) -> void:
	var want: Vector2 = (target - global_position)
	var v: Vector2 = want.limit_length(speed) if want.length() > 4.0 else Vector2.ZERO
	velocity = velocity.move_toward(v, speed * 3.0 * delta)
	if absf(velocity.x) > 10.0:
		face(1 if velocity.x > 0.0 else -1)


func _strike(hero: Node2D) -> void:
	_hit_done = true
	var hurt: Node = hero.get_node_or_null("HurtboxComponent")
	if hurt == null or hitbox == null:
		return
	(hitbox as VillainHitbox).configure({"damage": int(_f("damage", 1)), "poise": 25.0, "knockback": 220.0})
	hitbox.global_position = global_position
	hurt.call("receive_hit", hitbox)
	_play(&"claw")


## Flyers have no walking states: being alerted means hunting the hero now.
func alert_to(pos: Vector2) -> void:
	if is_dead:
		return
	_on_player_spotted(pos)
	_seen_once = true
	if mode == Mode.PATROL:
		_set_mode(Mode.HUNT)


## Lights the hero up and calls the pack. Public for tests.
func screech() -> void:
	if is_dead or not is_inside_tree():
		return
	screeches += 1
	_screech_cd = _f("screech_every", 7.0)
	_play(&"screech")
	ParticlesFactory.spawn_landing_dust(get_parent(), global_position)
	var hero: Node2D = _hero()
	if hero == null or (Zodiac != null and Zodiac.hero_hidden()):
		return
	TalismanFx.light_burst(self, hero.global_position, 0, false)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n != null and n != self and not bool(n.get("is_dead")) and n.has_method("alert_to") \
				and n.global_position.distance_to(global_position) <= SCREECH_RANGE:
			n.call("alert_to", hero.global_position)
	var host: Node = get_tree().get_first_node_in_group(&"chapter_host")
	if host != null and host.has_method("_prompt") and screeches == 1:
		host.call("_prompt", "A BATKHAN SCREECH - THE DARK KNOWS WHERE YOU ARE")


## SonarSystem wavefront: a Scream / Full Flash close by stuns the flyer.
func on_wavefront(profile: PulseProfile, origin: Vector2) -> void:
	if is_dead or profile == null or profile.id != &"scream":
		return
	if origin.distance_to(global_position) > LIGHT_RANGE:
		return
	_set_mode(Mode.STUN)
	_play(&"stagger")
	_show_tell("✶", 0.6)


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	mode = Mode.DEAD
	collision_mask = 1 | 2
