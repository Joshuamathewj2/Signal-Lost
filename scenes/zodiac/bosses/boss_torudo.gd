class_name BossTorudo
extends EnemyBase

## TORUDO, the Masked King (Zodiac Shadows Chapter X, the finale).
## Brain and blows: data/zodiac/enemies/boss_torudo.json. He commands all nine masks:
##   SHIELD OF NINE  while whole, every blow lands at a third of its strength. The Tiger
##                   talisman's balance shatters it: full damage while Tiger runs (and
##                   Tiger's double strike on top). It is the key the hero finds in this
##                   chapter's fourth room.
##   NINE POWERS     every POWER_EVERY s (phase-scaled) he uses the next general's power:
##                   CLONES (Rairakku), BLADE STORM (Murasaki), BAT DIVE (Kiiro), QUAKE
##                   (Midori), ARMOUR (Ikazuki), GRAB (Orenji), TEARS (Kuro), LIGHT DRAIN
##                   (Mosugurin), MANTIS FLANK (Aka). Summons stay capped (SUMMON_CAP).
##   PHASES          at 66 % and 33 % the cycle speeds up.
## When he falls, every summoned shadow falls with him.

signal boss_defeated
signal phase_changed(new_phase: int)
signal power_used(power: String)

const POWERS: Array = ["clones", "storm", "bats", "quake", "armour", "grab", "tears", "drain", "mantis"]
const POWER_EVERY: Array = [0.0, 7.0, 5.5, 4.0]
const PHASES: Array = [0.66, 0.33]
const SUMMON_CAP: int = 5
const SHIELD_FACTOR: float = 1.0 / 3.0
const DRAIN_TIME: float = 5.0
const DRAIN_PER_S: float = 14.0
const ARMOUR_TIME: float = 4.0

var phase: int = 1
var opened: bool = false
var next_power: int = 0
var used: Array[String] = []
var summoned: Array[Node2D] = []
var _power_t: float = 0.0
var _drain_left: float = 0.0
var _armour_left: float = 0.0
var _adjusting: bool = false


func _ready() -> void:
	super._ready()
	add_to_group(&"boss")
	add_to_group(&"zodiac_boss")
	if health_component != null:
		health_component.damaged.connect(_on_boss_damaged)


func shield_whole() -> bool:
	return not (Zodiac != null and Zodiac.effect("tiger"))


func _on_player_spotted(pos: Vector2) -> void:
	super._on_player_spotted(pos)
	if not opened and not is_dead:
		opened = true
		Ch3Style.banner(self, "TORUDO: EVERY MASK ANSWERS ME. ONLY BALANCE BREAKS MY SHIELD.")
		use_power()


func _physics_process(delta: float) -> void:
	super._physics_process(delta)
	if is_dead:
		return
	_armour_left = maxf(0.0, _armour_left - delta)
	if _drain_left > 0.0:
		_drain_left -= delta
		var hero: Node2D = _hero()
		var bat: Node = hero.get_node_or_null("Battery") if hero != null else null
		if bat != null:
			bat.set("energy", maxf(0.0, float(bat.get("energy")) - DRAIN_PER_S * delta))
			bat.set("regen_delay_timer", 0.5)
	if not opened:
		return
	var every: float = float(POWER_EVERY[clampi(phase, 0, POWER_EVERY.size() - 1)])
	_power_t += delta
	if every > 0.0 and _power_t >= every:
		use_power()


func _hero() -> Node2D:
	return get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null


## The next general's power. Public for tests (returns its name).
func use_power() -> String:
	_power_t = 0.0
	var p: String = POWERS[next_power % POWERS.size()]
	next_power += 1
	used.append(p)
	summoned = summoned.filter(func(s: Node2D) -> bool: return is_instance_valid(s) and not bool(s.get("is_dead")))
	match p:
		"clones":
			_summon("rairakku_clone", 2)
		"storm":
			_force_attack("shadow_dash", 0.5)
		"bats":
			_summon("batkhan", 2, true)
		"quake":
			if _force_attack("quake", 0.9):
				get_tree().create_timer(1.25, false).timeout.connect(func() -> void:
					if is_instance_valid(self) and not is_dead:
						stagger(1.6))
		"armour":
			_armour_left = ARMOUR_TIME
		"grab":
			_summon("squidkhan", 1)
		"tears":
			_rain_tears(3)
		"drain":
			_drain_left = DRAIN_TIME
		"mantis":
			_summon("mantiskhan", 2)
	power_used.emit(p)
	Ch3Style.banner(self, "TORUDO - " + {"clones": "THE CRIMSON CLONES", "storm": "THE VIOLET STORM", "bats": "THE YELLOW WINGS",
			"quake": "THE GREEN QUAKE", "armour": "THE BLUE ARMOUR", "grab": "THE ORANGE ARMS", "tears": "THE BLACK TEARS",
			"drain": "THE HUNGRY DARK", "mantis": "THE RED PINCER"}.get(p, p.to_upper()))
	return p


func _summon(kind: String, n: int, airborne: bool = false) -> void:
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var graph: PlatformGraph = room.get("platform_graph") as PlatformGraph if room != null else null
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var cols: int = int(bounds.size.x / 32)
	var row: int = 6 if airborne else int(floor((EnemyBase.feet_y(self) - 1.0) / 32.0))
	var hero: Node2D = _hero()
	var hero_tile: float = hero.global_position.x / 32.0 if hero != null else 0.0
	var spots: Array = [3, cols - 4, cols / 2, 8, cols - 9]
	spots.sort_custom(func(a: int, b: int) -> bool: return absf(float(a) - hero_tile) > absf(float(b) - hero_tile))
	for x in spots.slice(0, n):
		if summoned.size() >= SUMMON_CAP:
			return
		var s: Node2D = EntitySpawner.spawn_villain(kind, Vector2i(int(x), row), get_parent() as Node2D, graph)
		if s == null:
			continue
		summoned.append(s)
		if hero != null and not (Zodiac != null and Zodiac.hero_hidden()):
			s.call_deferred("alert_to", hero.global_position)


func _rain_tears(n: int) -> void:
	var room: Node = get_parent()
	while room != null and not ("platform_graph" in room):
		room = room.get_parent()
	var bounds: Rect2i = room.call("get_room_bounds") if room != null and room.has_method("get_room_bounds") else Rect2i(0, 0, 1280, 512)
	var floor_y: float = EnemyBase.feet_y(self)
	for i in n:
		var puddle: Node2D = (load("res://scenes/zodiac/props/tear_puddle.gd") as GDScript).new() as Node2D
		puddle.set("lifetime", 10.0)
		puddle.set("width_px", 72.0)
		puddle.global_position = Vector2(randf_range(96.0, float(bounds.size.x) - 96.0), floor_y)
		get_parent().add_child(puddle)


func _on_boss_damaged(amount: int, _kb: Vector2) -> void:
	if is_dead or health_component == null or _adjusting or amount <= 0:
		return
	_adjusting = true
	if shield_whole():
		# The Shield of Nine: only a third lands (ARMOUR power: nothing but 1).
		var keep: int = 1 if _armour_left > 0.0 else maxi(1, int(round(float(amount) * SHIELD_FACTOR)))
		health_component.current_health = mini(health_component.max_health, health_component.current_health + maxi(0, amount - keep))
	else:
		# Tiger: the shield shatters and the blow lands twice.
		health_component.current_health = maxi(0, health_component.current_health - amount)
	health_component.health_changed.emit(health_component.current_health, health_component.max_health)
	_adjusting = false
	if not health_component.is_alive():
		return
	opened = true
	var frac: float = float(health_component.current_health) / float(maxi(health_component.max_health, 1))
	while phase - 1 < PHASES.size() and frac <= float(PHASES[phase - 1]):
		phase += 1
		phase_changed.emit(phase)
		Ch3Style.banner(self, "THE NINE MASKS ROAR AS ONE" if phase == 2 else "TORUDO UNLEASHES EVERY SHADOW")


func _on_died(cause: StringName) -> void:
	if is_dead:
		return
	super._on_died(cause)
	_drain_left = 0.0
	for s in summoned:
		if is_instance_valid(s):
			var hc: HealthComponent = s.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null and hc.is_alive():
				hc.is_invulnerable = false
				hc.take_damage(hc.current_health, Vector2.ZERO, &"master_fell")
	summoned.clear()
	boss_defeated.emit()
