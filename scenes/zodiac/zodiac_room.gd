class_name ZodiacRoom
extends PlaygroundRoom

## ZodiacRoom: a PlaygroundRoom with Shadowkhan reinforcements (Zodiac Shadows §4,
## "overwhelming odds"). Room JSON may list
##   "waves": [{"when_alive": 1, "at": 18, "enemies": [{type, position}, ...]}, ...]
## Waves arrive in order: when the living count falls to `when_alive` (default 0) or
## `at` seconds after entering (scaled by Zodiac difficulty), whichever comes first.
## The room only counts as cleared once every wave has come and fallen.
## Zodiac difficulty also scales villain health.

signal wave_spawned(index: int, count: int)

var waves: Array = []
var next_wave: int = 0
var _room_t: float = 0.0
var _wave_queued: bool = false


## One generic scene serves every Zodiac room: the chapter JSON comes from the host
## (ZodiacHost.level_json_path), the tile map from the room's "txt_file".
func _ready() -> void:
	var host: Node = get_parent()
	if level_json_path.is_empty() and host != null and "level_json_path" in host:
		level_json_path = str(host.get("level_json_path"))
	super._ready()


func _spawn_room_enemies() -> void:
	if skip_enemies or not room_data.has("enemies"):
		return
	for e in room_data["enemies"]:
		if e is Dictionary:
			_spawn_one(e as Dictionary)
	waves = room_data.get("waves", [])
	# Wave timers stop while the game is paused.
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _spawn_one(info: Dictionary) -> Node2D:
	var tile: Array = info.get("position", [0, 0])
	var inst: Node2D = EntitySpawner.spawn_villain(str(info.get("type", "")), Vector2i(int(tile[0]), int(tile[1])), enemies, platform_graph)
	if inst == null:
		return null
	_scale_health(inst)
	spawned_enemies.append(inst)
	_alive += 1
	if inst.has_signal("boss_defeated"):
		inst.connect("boss_defeated", func() -> void:
			_reward_kill(inst)
			boss_defeated.emit(room_id)
			_on_enemy_down(inst)
		)
	else:
		var hc: Node = inst.get_node_or_null("HealthComponent")
		if hc != null:
			hc.connect("died", func(_cause: StringName) -> void:
				_reward_kill(inst)
				_on_enemy_down(inst)
			)
	inst.tree_exiting.connect(func() -> void:
		if is_inside_tree() and not is_queued_for_deletion():
			_on_enemy_down(inst)
	)
	return inst


func _scale_health(inst: Node) -> void:
	var mult: float = Zodiac.difficulty() if Zodiac != null else 1.0
	if is_equal_approx(mult, 1.0):
		return
	var hc: HealthComponent = inst.get_node_or_null("HealthComponent") as HealthComponent
	if hc != null:
		hc.max_health = maxi(1, int(round(float(hc.max_health) * mult)))
		hc.current_health = hc.max_health


func _process(delta: float) -> void:
	if next_wave >= waves.size() or skip_enemies:
		return
	_room_t += delta
	var w: Dictionary = waves[next_wave]
	var mult: float = Zodiac.difficulty() if Zodiac != null else 1.0
	if w.has("at") and _room_t >= float(w["at"]) / maxf(mult, 0.1):
		spawn_next_wave()


func _on_enemy_down(inst: Node) -> void:
	if _downed.has(inst) or _tearing_down():
		return
	_downed[inst] = true
	_alive -= 1
	if next_wave < waves.size() and _alive <= int((waves[next_wave] as Dictionary).get("when_alive", 0)):
		# One wave per trigger, even when several villains fall in the same frame.
		if not _wave_queued:
			_wave_queued = true
			spawn_next_wave.call_deferred()
		return
	if _alive <= 0 and next_wave >= waves.size():
		room_cleared.emit(room_id)


## True while this room or an ancestor (the host, on quit / reload) is being freed:
## villains leaving with it must not count as kills or clear the room.
func _tearing_down() -> bool:
	var n: Node = self
	while n != null:
		if n.is_queued_for_deletion():
			return true
		n = n.get_parent()
	return not is_inside_tree()


## Zodiac kills pay nothing into the Classic Echo economy (CONTRACTS §5).
func _reward_kill(_inst: Node) -> void:
	pass


## Public for tests.
func spawn_next_wave() -> void:
	_wave_queued = false
	if next_wave >= waves.size() or not is_inside_tree() or _tearing_down():
		return
	var w: Dictionary = waves[next_wave]
	next_wave += 1
	var n: int = 0
	for e in w.get("enemies", []):
		if e is Dictionary:
			var inst: Node2D = _spawn_one(e as Dictionary)
			if inst != null:
				n += 1
				ParticlesFactory.spawn_landing_dust(enemies, inst.global_position)
				# Reinforcements arrive hunting where the hero is (unless a talisman hides them).
				var hero: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
				if hero != null and inst.has_method("alert_to") and not (Zodiac != null and Zodiac.hero_hidden()):
					inst.call_deferred("alert_to", hero.global_position)
	wave_spawned.emit(next_wave, n)
	var host: Node = get_parent()
	if host != null and host.has_method("_prompt") and n > 0:
		host.call("_prompt", str(w.get("text", "MORE SHADOWS POUR FROM THE DARK (%d)" % n)))
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.2)
	# A wave that spawned nothing must not stall the room.
	if _alive <= 0 and next_wave >= waves.size():
		room_cleared.emit(room_id)
