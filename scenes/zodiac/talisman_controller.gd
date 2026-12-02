class_name TalismanController
extends Node

## TalismanController (Zodiac Shadows, docs/zodiac/ZODIAC_DESIGN.md §3)
## The hero's twelve talisman powers. ZodiacHost adds one to every room's hero; it
## never exists in the Campaign or Chapters II / III.
##   - Owned stones: Zodiac.owned_stones(); specs: data/zodiac/stones.json.
##   - One shared CHI meter pays for every stone; each stone has its own duration
##     and cooldown (cooldown starts on use). Chi refills after a short delay and
##     carries through doors and deaths within a run.
##   - Keys: 1 2 3 4 5 6 7 8 9 0 use a stone directly; Z / C pick a stone, X uses the
##     picked one (Monkey and Tiger have no number key).
##   - While a stone runs, Zodiac.set_effect(id) lets existing systems react through
##     their hooks (vision ignores a hidden hero, stars pierce, blades hit harder).

signal chi_changed(value: float, max_value: float)
signal stone_used(stone_id: String)
signal stone_denied(stone_id: String, reason: String)
signal stone_ended(stone_id: String)
signal selection_changed(stone_id: String)

const KEY_ACTIONS: Dictionary = {
	&"talisman_1": "1", &"talisman_2": "2", &"talisman_3": "3", &"talisman_4": "4", &"talisman_5": "5",
	&"talisman_6": "6", &"talisman_7": "7", &"talisman_8": "8", &"talisman_9": "9", &"talisman_0": "0",
}
const PIG_BEAM_CHI: float = 10.0

## Chi carried between hero instances of one run (-1 = start full).
static var carried_chi: float = -1.0

var player: CharacterBody2D = null
var chi: float = 100.0
var chi_max: float = 100.0
var selected: String = ""
## stone id -> seconds of power left
var active_left: Dictionary = {}
## stone id -> game time (s, _clock) when usable again
var ready_at: Dictionary = {}
## Horse uses left in this room (a room change spawns a new hero = new controller).
var horse_charges: int = 2
## Lets tests run stones the save does not own.
var force_owned: bool = false

var _regen_wait: float = 0.0
## Game-time clock for cooldowns: stops while the tree is paused.
var _clock: float = 0.0
## FighterStats as they were before any stone touched them (see _apply_stat_mods).
var _base_stats: Dictionary = {}
var _base_sprite_scale: Variant = null
var _beam_ready_at: float = 0.0
var _retired: bool = false
const STAT_KEYS: PackedStringArray = ["gravity", "max_fall_speed", "run_speed", "dash_speed", "jump_velocity"]
const BEAM_COOLDOWN: float = 0.35
const OFFENSIVE: PackedStringArray = ["dragon", "pig", "ox"]
var _aura: TalismanFx.Aura = null
var _thermal: TalismanFx.Thermal = null
var _spirit: TalismanFx.Spirit = null
var _guardian: Node2D = null
var _heal_tick: float = 0.0
var _bar: Control = null


static func of(body: Node) -> TalismanController:
	return body.get_node_or_null("TalismanController") as TalismanController if body != null else null


func _ready() -> void:
	player = get_parent() as CharacterBody2D
	chi_max = float(Zodiac.stone_cfg.get("chi_max", 100.0)) if Zodiac != null else 100.0
	chi = chi_max if carried_chi < 0.0 else minf(carried_chi, chi_max)
	horse_charges = int(Zodiac.stone("horse").get("charges_per_room", 2)) if Zodiac != null else 2
	var owned: Array[String] = owned()
	selected = owned[0] if not owned.is_empty() else ""
	var hc: HealthComponent = player.get_node_or_null("HealthComponent") as HealthComponent
	if hc != null:
		# Sheep: the body is defenceless; a hit on it snaps the spirit home.
		hc.damaged.connect(func(_amount: int, _kb: Vector2) -> void:
			if is_active("sheep"):
				end("sheep")
				_prompt("YOUR BODY WAS STRUCK - THE SPIRIT RETURNS"))
	_aura = TalismanFx.Aura.new()
	_aura.controller = self
	player.add_child.call_deferred(_aura)
	_attach_bar.call_deferred()


func _attach_bar() -> void:
	if not is_inside_tree() or (_bar != null and is_instance_valid(_bar)):
		return
	var hud: Node = get_tree().get_first_node_in_group(&"hud")
	if hud == null:
		return
	_bar = StoneBar.new()
	_bar.set("controller", self)
	hud.add_child(_bar)


func _exit_tree() -> void:
	retire()


## Ends every running stone, hands Chi to the next hero and frees the stone bar NOW.
## ZodiacHost calls it before swapping rooms (the old room is only queued for deletion).
func retire() -> void:
	if _retired:
		return
	_retired = true
	carried_chi = chi
	for id in active_left.keys():
		_stop(String(id))
	active_left.clear()
	if _bar != null and is_instance_valid(_bar):
		if _bar.get_parent() != null:
			_bar.get_parent().remove_child(_bar)
		_bar.queue_free()
	_bar = null
	set_process(false)
	set_physics_process(false)
	set_process_unhandled_input(false)


func owned() -> Array[String]:
	if force_owned and Zodiac != null:
		return Zodiac.stone_order.duplicate()
	return Zodiac.owned_stones() if Zodiac != null else []


func has_stone(id: String) -> bool:
	return owned().has(id)


func spec(id: String) -> Dictionary:
	return Zodiac.stone(id) if Zodiac != null else {}


func is_active(id: String) -> bool:
	return float(active_left.get(id, 0.0)) > 0.0


func cooldown_left(id: String) -> float:
	return maxf(float(ready_at.get(id, 0.0)) - _now(), 0.0)


func _now() -> float:
	return _clock


func _alive() -> bool:
	return player != null and bool(player.get("is_alive"))


# --- Input ---------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if not _alive() or _retired:
		return
	# Monkey: any strike (blade, star, offensive stone) breaks the disguise.
	if is_active("monkey") and (event.is_action_pressed(&"attack") or event.is_action_pressed(&"attack_heavy") or event.is_action_pressed(&"ability_secondary")):
		end("monkey")
		_prompt("THE DISGUISE BREAKS")
	for action in KEY_ACTIONS:
		if event.is_action_pressed(action):
			var id: String = stone_for_key(String(KEY_ACTIONS[action]))
			if not id.is_empty():
				select(id)
				use(id)
				get_viewport().set_input_as_handled()
			return
	if event.is_action_pressed(&"talisman_next"):
		cycle(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"talisman_prev"):
		cycle(-1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed(&"talisman_use") and not selected.is_empty():
		use(selected)
		get_viewport().set_input_as_handled()


## The stone on a number key, owned or not (an unowned one is denied with feedback).
func stone_for_key(key: String) -> String:
	var order: Array = Zodiac.stone_order if Zodiac != null else []
	for id in order:
		if str(spec(String(id)).get("key", "")) == key:
			return String(id)
	return ""


func select(id: String) -> void:
	if has_stone(id) and selected != id:
		selected = id
		selection_changed.emit(id)


func cycle(step: int) -> void:
	var list: Array[String] = owned()
	if list.is_empty():
		return
	var i: int = list.find(selected)
	select(list[(i + step + list.size()) % list.size()])


# --- Activation -----------------------------------------------------------------

## Uses a stone (or, for an active Pig, fires the eye-beam). True when it fired.
func use(id: String) -> bool:
	if id == "pig" and is_active("pig"):
		return _pig_beam()
	return activate(id)


func activate(id: String) -> bool:
	var s: Dictionary = spec(id)
	var reason: String = ""
	if s.is_empty() or not has_stone(id):
		reason = "NOT FOUND YET"
	elif is_active(id) or cooldown_left(id) > 0.0:
		reason = "RECHARGING"
	elif chi < float(s.get("chi", 30)):
		reason = "NOT ENOUGH CHI"
	elif id == "horse" and horse_charges <= 0:
		reason = "NO HEALING LEFT IN THIS ROOM"
	elif id == "sheep" and (_spirit != null or not _on_floor()):
		reason = "STAND STILL ON SOLID GROUND"
	if not reason.is_empty():
		stone_denied.emit(id, reason)
		_prompt("%s - %s" % [str(s.get("name", id.to_upper())), reason])
		if AudioManager != null:
			AudioManager.play_sfx(&"pulse_fail")
		return false
	if OFFENSIVE.has(id) and is_active("monkey"):
		end("monkey")
	chi -= float(s.get("chi", 30))
	_regen_wait = float(Zodiac.stone_cfg.get("chi_regen_delay", 2.0)) if Zodiac != null else 2.0
	chi_changed.emit(chi, chi_max)
	ready_at[id] = _now() + float(s.get("cooldown", 10.0))
	active_left[id] = float(s.get("duration", 5.0))
	if Zodiac != null:
		Zodiac.set_effect(id, true)
	_start(id)
	stone_used.emit(id)
	if AudioManager != null:
		# Each stone rings at its own pitch, so the ear learns which one fired.
		var idx: int = Zodiac.stone_order.find(id) if Zodiac != null else 0
		AudioManager.play_sfx(&"terminal_restore", player.global_position, 0.75 + 0.05 * float(maxi(idx, 0)))
	return true


## Ends a running stone early (tests, Monkey striking, room change).
func end(id: String) -> void:
	if active_left.has(id):
		active_left.erase(id)
		_stop(id)


func _process(delta: float) -> void:
	_clock += delta
	# A fallen hero keeps no powers (Sheep must never hand the corpse its input back).
	if not _alive() and not active_left.is_empty():
		for dead_id in active_left.keys():
			end(String(dead_id))
		return
	for id in active_left.keys():
		var left: float = float(active_left[id]) - delta
		if left <= 0.0:
			active_left.erase(id)
			_stop(String(id))
		else:
			active_left[id] = left
	if _regen_wait > 0.0:
		_regen_wait -= delta
	elif chi < chi_max:
		var rate: float = float(Zodiac.stone_cfg.get("chi_regen_per_s", 6.0)) if Zodiac != null else 6.0
		chi = minf(chi_max, chi + rate * delta)
		chi_changed.emit(chi, chi_max)
	if is_active("horse"):
		_heal_tick -= delta
		if _heal_tick <= 0.0:
			_heal_tick = float(spec("horse").get("tick", 1.0))
			var hc: HealthComponent = player.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null:
				hc.heal(int(spec("horse").get("heal_per_tick", 1)))


func _physics_process(_delta: float) -> void:
	# Rooster lifts the hero, never a body left behind by Sheep.
	if not is_active("rooster") or player == null or is_active("sheep") or not _alive():
		return
	# Levitation: Jump rises, Sneak sinks, otherwise drift to a hover.
	var r: Dictionary = spec("rooster")
	var rise: float = float(r.get("rise_speed", 150.0))
	if Input.is_action_pressed(&"jump"):
		player.velocity.y = -rise
	elif Input.is_action_pressed(&"sneak"):
		player.velocity.y = rise
	else:
		player.velocity.y = move_toward(player.velocity.y, 0.0, rise * 0.25)


func _on_floor() -> bool:
	return player != null and player.is_on_floor()


func _stats() -> FighterStats:
	var motor: Node = player.get("motor") as Node if player != null else null
	var f: Fighter = motor.get("fighter") as Fighter if motor != null else null
	return f.stats if f != null else null


## Recomputes every movement stat from the untouched base and the stones running now,
## so overlapping stones (Rabbit + Monkey, Rooster + Rabbit) never clobber each other.
func _apply_stat_mods() -> void:
	var st: FighterStats = _stats()
	if st == null:
		return
	if _base_stats.is_empty():
		for k in STAT_KEYS:
			_base_stats[k] = st.get(k)
	var v: Dictionary = _base_stats.duplicate()
	if is_active("rooster"):
		var r: Dictionary = spec("rooster")
		v["gravity"] = float(v["gravity"]) * float(r.get("gravity_mult", 0.06))
		v["max_fall_speed"] = float(r.get("max_fall", 60.0))
	if is_active("rabbit"):
		v["run_speed"] = float(v["run_speed"]) * float(spec("rabbit").get("speed_mult", 1.8))
	if is_active("monkey"):
		var m: Dictionary = spec("monkey")
		v["run_speed"] = float(v["run_speed"]) * float(m.get("speed_mult", 1.4))
		v["jump_velocity"] = float(v["jump_velocity"]) * float(m.get("jump_mult", 1.35))
	for k in STAT_KEYS:
		st.set(k, v[k])
	var spr: Node2D = TalismanFx.hero_sprite(player)
	if spr != null:
		if _base_sprite_scale == null:
			_base_sprite_scale = spr.scale
		spr.scale = (_base_sprite_scale as Vector2) * (0.65 if is_active("monkey") else 1.0)


func _start(id: String) -> void:
	var s: Dictionary = spec(id)
	match id:
		"ox":
			_prompt("OX - STRENGTH: stars pierce, blades bite deeper")
		"rooster":
			_apply_stat_mods()
			player.velocity.y = minf(player.velocity.y, -120.0)
		"snake":
			_prompt("SNAKE - INVISIBLE: light shows the world, never you")
		"rabbit":
			_apply_stat_mods()  # dash: CombatController reads Zodiac.dash_mult()
		"sheep":
			_spirit = TalismanFx.Spirit.new()
			_spirit.controller = self
			_spirit.speed = float(s.get("spirit_speed", 240.0))
			_spirit.global_position = player.global_position + Vector2(0, -12)
			player.get_parent().add_child(_spirit)
			_set_hero_frozen(true)
			_prompt("SHEEP - YOUR SPIRIT WALKS. Pulse to light the way silently. Your body is defenceless.")
		"rat":
			_guardian = TalismanFx.Guardian.new()
			_guardian.set("damage", int(s.get("ally_damage", 1)))
			_guardian.global_position = player.global_position + Vector2(float(_facing()) * 28.0, -20.0)
			player.get_parent().add_child(_guardian)
			_prompt("RAT - A TEMPLE GUARDIAN WAKES")
		"dragon":
			_dragon_burst()
		"pig":
			_thermal = TalismanFx.Thermal.new()
			player.get_parent().add_child(_thermal)
			_prompt("PIG - THERMAL: press again for the eye-beam")
		"dog":
			pass  # Player.intercept_hit turns every blow aside while Zodiac.effect("dog")
		"horse":
			horse_charges -= 1
			_heal_tick = 0.0
		"monkey":
			_apply_stat_mods()
			_prompt("MONKEY - A SHADOW AMONG SHADOWS. Strike and they will know you.")
		"tiger":
			_tiger_pacify()


func _stop(id: String) -> void:
	if Zodiac != null:
		Zodiac.set_effect(id, false)
	match id:
		"rooster", "rabbit", "monkey":
			_apply_stat_mods()
		"sheep":
			if _spirit != null and is_instance_valid(_spirit):
				_spirit.queue_free()
			_spirit = null
			_set_hero_frozen(false)
		"rat":
			if _guardian != null and is_instance_valid(_guardian):
				_guardian.call("crumble")
			_guardian = null
		"pig":
			if _thermal != null and is_instance_valid(_thermal):
				_thermal.queue_free()
			_thermal = null
	stone_ended.emit(id)
	if AudioManager != null and player != null and player.is_inside_tree():
		AudioManager.play_sfx(&"ui_back", player.global_position, 0.8)


func _facing() -> int:
	var motor: Node = player.get("motor") as Node if player != null else null
	return int(motor.get("facing")) if motor != null else 1


func _prompt(text: String) -> void:
	Ch3Style.banner(self, text)


# --- Stone effects ----------------------------------------------------------------

## Sheep: the body stands still (no input, no pulse); the camera follows the spirit.
func _set_hero_frozen(frozen: bool) -> void:
	if player == null:
		return
	if not frozen and not _alive():
		return  # the dead keep their stillness; respawn builds a fresh hero
	var motor: Node = player.get("motor") as Node
	if motor != null:
		motor.set("input_enabled", not frozen)
	var combat: Node = player.get_node_or_null("CombatController")
	if combat != null:
		combat.set_process_unhandled_input(not frozen)
	var charger: Node = player.get_node_or_null("PulseCharger")
	if charger != null:
		if frozen:
			charger.set("is_charging", false)
			charger.set("charge_time", 0.0)
		charger.set_process(not frozen)
	var rig: Node = get_tree().get_first_node_in_group(&"camera_rig") if is_inside_tree() else null
	if rig != null:
		rig.set("target", _spirit if frozen and _spirit != null else player)


## Dragon: fire around the hero. Fire is light: the burst exposes the hero.
func _dragon_burst() -> void:
	var s: Dictionary = spec("dragon")
	var r: float = float(s.get("burst_radius", 110.0))
	var dmg: int = int(s.get("burst_damage", 3))
	var origin: Vector2 = player.global_position
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n == null or bool(n.get("is_dead")) or n.global_position.distance_to(origin) > r:
			continue
		var hc: HealthComponent = n.get_node_or_null("HealthComponent") as HealthComponent
		if hc != null:
			var dir: float = signf(n.global_position.x - origin.x)
			hc.take_damage(dmg, Vector2(dir * 300.0, -120.0), &"fire")
	var fx := TalismanFx.Burst.new()
	fx.color = Color(1.0, 0.4, 0.1)
	fx.radius = r
	fx.global_position = origin
	player.get_parent().add_child(fx)
	TalismanFx.light_burst(self, origin, 2)
	# Fire is light: every villain in its reach comes for you (unless hidden).
	if not (Zodiac != null and Zodiac.hero_hidden()):
		var reach: float = GameConfig.pulse_for_tier(2).reveal_radius if GameConfig.pulse_for_tier(2) != null else 700.0
		for e in get_tree().get_nodes_in_group(&"enemies"):
			var n2: Node2D = e as Node2D
			if n2 != null and not bool(n2.get("is_dead")) and n2.has_method("alert_to") and n2.global_position.distance_to(origin) <= reach:
				n2.call("alert_to", origin)
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.4)
	_prompt("DRAGON - FIRE IS LIGHT: they all saw that")


## Pig: a short heat beam from the eyes along the facing line.
func _pig_beam() -> bool:
	if player == null or _now() < _beam_ready_at:
		return false
	if chi < PIG_BEAM_CHI:
		_prompt("PIG - NOT ENOUGH CHI FOR THE BEAM")
		return false
	chi -= PIG_BEAM_CHI
	_beam_ready_at = _now() + BEAM_COOLDOWN
	_regen_wait = float(Zodiac.stone_cfg.get("chi_regen_delay", 2.0)) if Zodiac != null else 2.0
	chi_changed.emit(chi, chi_max)
	var s: Dictionary = spec("pig")
	var dir: float = float(_facing())
	var from: Vector2 = player.global_position + Vector2(dir * 8.0, -18.0)
	var length: float = float(s.get("beam_range", 260.0))
	# Walls stop the heat.
	var q := PhysicsRayQueryParameters2D.create(from, from + Vector2(dir * length, 0.0), 1)
	var hit: Dictionary = player.get_world_2d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		length = absf((hit["position"] as Vector2).x - from.x)
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n == null or bool(n.get("is_dead")):
			continue
		var dx: float = (n.global_position.x - from.x) * dir
		if dx > 0.0 and dx <= length and absf(n.global_position.y - from.y) < 40.0:
			var hc: HealthComponent = n.get_node_or_null("HealthComponent") as HealthComponent
			if hc != null:
				hc.take_damage(int(s.get("beam_damage", 2)), Vector2(dir * 200.0, 0.0), &"heat")
	var fx := TalismanFx.Beam.new()
	fx.length = length * dir
	fx.global_position = from
	player.get_parent().add_child(fx)
	return true


## Tiger: every Shadowkhan nearby falls still; the boss's shield cracks (boss script).
func _tiger_pacify() -> void:
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n == null or bool(n.get("is_dead")) or n.is_in_group(&"boss"):
			continue
		if AttackTokenManager != null:
			AttackTokenManager.release_token(n)
		if n.has_method("stagger"):
			n.call("stagger", 1.5)
	var fx := TalismanFx.Burst.new()
	fx.color = Color(1, 1, 1)
	fx.radius = 260.0
	fx.yin_yang = true
	fx.global_position = player.global_position
	player.get_parent().add_child(fx)
	_prompt("TIGER - BALANCE: the shadows forget you; the mask's shield cracks")


## Sheep: the spirit's silent light (called by TalismanFx.Spirit).
func spirit_pulse(at: Vector2) -> void:
	TalismanFx.light_burst(self, at, 1, false)
