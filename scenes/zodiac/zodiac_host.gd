class_name ZodiacHost
extends PlaygroundHost

## ZodiacHost: runs one Zodiac Shadows chapter (docs/zodiac/ZODIAC_DESIGN.md).
## Everything PlaygroundHost does (rooms, doors, HP through doors, respawn at the
## door, boss bar) plus:
##   - Zodiac.begin_run / end_run around the chapter, so talisman hooks only live here;
##   - a TalismanController and a Full Flash charge ring on every room's hero;
##   - the FULL FLASH: keep holding Pulse past a full Scream charge (+FLASH_EXTRA s)
##     and release: a wave of light crosses the whole room, unseals hidden talismans
##     as it reaches them, and shows the hero to every villain it touches (unless a
##     Snake / Monkey / Tiger talisman hides them);
##   - the status line: SIGNAL % · ROOM n / 5 · time;
##   - victory: talismans + signal % on the outro card, then back to the campaign map.
## Never writes SaveData's chapter_N records (Classic Chapter II / III keep theirs).

signal full_flash(origin: Vector2)

const FLASH_EXTRA: float = 0.7
const LIGHT_SPEED: float = 700.0
const OUTRO_SCRIPT: Script = preload("res://scenes/zodiac/story/zodiac_card.gd")

@export var chapter_id: int = 1

var flashes: int = 0
var _hooked_charger: Node = null
var _run_token: int = -1
var _status_key: String = ""
var _status_text: String = ""


func _ready() -> void:
	if Zodiac != null:
		_run_token = Zodiac.begin_run(chapter_id)
	TalismanController.carried_chi = -1.0
	super._ready()


func _exit_tree() -> void:
	if Zodiac != null:
		Zodiac.end_run(_run_token)
	super._exit_tree()


func load_room(room_id: String, spawn_id: String = "default") -> void:
	# The old room is only queued for deletion: retire its talismans now, so the new
	# hero starts with the real Chi and its bar owns the "StoneBar" name.
	var old_p: Node = _room_player(current_room) if current_room != null and is_instance_valid(current_room) else null
	var old_tc: TalismanController = TalismanController.of(old_p)
	if old_tc != null:
		old_tc.retire()
	super.load_room(room_id, spawn_id)
	if current_room != null:
		# Rooms pause with the tree; the host keeps running for fades and the outro.
		current_room.process_mode = Node.PROCESS_MODE_PAUSABLE
	if current_room == null:
		return
	var p: Node2D = _room_player(current_room)
	if p == null:
		return
	if p.get_node_or_null("TalismanController") == null:
		var tc := TalismanController.new()
		tc.name = "TalismanController"
		p.add_child(tc)
	if p.get_node_or_null("FlashCharge") == null:
		var ring := _FlashCharge.new()
		ring.name = "FlashCharge"
		p.add_child(ring)
	var charger: Node = p.get_node_or_null("PulseCharger")
	if charger != null and charger != _hooked_charger and charger.has_signal("pulse_released"):
		_hooked_charger = charger
		charger.connect("pulse_released", func(profile: PulseProfile, origin: Vector2) -> void:
			if profile != null and profile.id == &"scream" and float(charger.get("charge_time")) >= flash_threshold():
				do_full_flash(origin)
		)


func _process(delta: float) -> void:
	super._process(delta)
	if _status_label != null:
		var key: String = "%s|%d" % [current_room_id, int(elapsed)]
		if key != _status_key:
			_status_key = key
			var total: int = int(level_data.get("room_count", (level_data.get("rooms", {}) as Dictionary).size()))
			var idx: int = int(((level_data.get("rooms", {}) as Dictionary).get(current_room_id, {}) as Dictionary).get("index", 1))
			var sig: int = Zodiac.signal_percent() if Zodiac != null else 0
			_status_text = "SIGNAL %d%%    ROOM %d / %d    %s" % [sig, idx, total, format_time(elapsed)]
		_status_label.text = _status_text


static func flash_threshold() -> float:
	var full: float = GameConfig.data.charge_full_time if GameConfig != null and GameConfig.data != null else 1.0
	return full + FLASH_EXTRA


## The Full Flash. Public for tests.
func do_full_flash(origin: Vector2) -> void:
	flashes += 1
	full_flash.emit(origin)
	var bounds: Rect2 = Rect2(0, 0, 1600, 800)
	if current_room != null and current_room.has_method("get_room_bounds"):
		var b: Rect2i = current_room.call("get_room_bounds")
		bounds = Rect2(b.position, b.size)
	var reach: float = 0.0
	for corner in [bounds.position, bounds.end, Vector2(bounds.position.x, bounds.end.y), Vector2(bounds.end.x, bounds.position.y)]:
		reach = maxf(reach, origin.distance_to(corner))
	var base: PulseProfile = GameConfig.pulse_for_tier(2)
	if base != null:
		var prof: PulseProfile = base.duplicate() as PulseProfile
		prof.reveal_radius = reach
		prof.hold_time = 2.5
		var sonar: Node = get_tree().get_first_node_in_group(&"sonar_system")
		if sonar != null and sonar.has_method("spawn"):
			sonar.call("spawn", prof, origin)
	# The light reaches each seal / villain at the speed of the wave.
	for s in get_tree().get_nodes_in_group(&"talisman_seals"):
		var seal: Node2D = s as Node2D
		if seal != null and seal.has_method("unseal"):
			# Weak refs: the room (and these nodes) may be gone before the light arrives.
			var seal_ref: WeakRef = weakref(seal)
			get_tree().create_timer(origin.distance_to(seal.global_position) / LIGHT_SPEED, false).timeout.connect(func() -> void:
				var s2: Object = seal_ref.get_ref()
				if s2 != null:
					s2.call("unseal"))
	var hidden: bool = Zodiac != null and Zodiac.hero_hidden()
	for e in get_tree().get_nodes_in_group(&"enemies"):
		var n: Node2D = e as Node2D
		if n == null or bool(n.get("is_dead")) or not n.has_method("alert_to"):
			continue
		var n_ref: WeakRef = weakref(n)
		get_tree().create_timer(origin.distance_to(n.global_position) / LIGHT_SPEED, false).timeout.connect(func() -> void:
			var n2: Object = n_ref.get_ref()
			# Checked when the light arrives: a Snake raised in time still hides you.
			if n2 != null and not bool(n2.get("is_dead")) and not (Zodiac != null and Zodiac.hero_hidden()):
				n2.call("alert_to", origin))
	_screen_flash()
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.5)
	_prompt("FULL FLASH - the whole room is lit" + ("" if hidden else ". Every shadow saw you."))


func _screen_flash() -> void:
	if fade_layer == null:
		return
	var reduced: bool = SaveData != null and bool(SaveData.get_setting("reduced_flash", false))
	var r := ColorRect.new()
	r.color = Color(1, 1, 1, 0.22 if reduced else 0.75)
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_layer.add_child(r)
	var t := create_tween()
	t.tween_property(r, "color:a", 0.0, 0.6 if reduced else 0.45)
	t.tween_callback(r.queue_free)


# --- Victory ---------------------------------------------------------------------

func _on_boss_defeated(_room_id: String) -> void:
	if completed:
		return
	completed = true
	var info: Dictionary = Zodiac.chapter_info(chapter_id) if Zodiac != null else {}
	_prompt(str(info.get("bearer", boss_title())) + " FALLS - THE MASK SHATTERS")
	_freeze_hero()
	if Zodiac != null:
		Zodiac.complete_chapter(chapter_id)
	var stats: Dictionary = {
		"chapter": chapter_id, "time": elapsed, "deaths": deaths, "detections": detections,
		"flashes": flashes, "zodiac": true,
	}
	chapter_completed.emit(stats)
	get_tree().create_timer(3.0, false).timeout.connect(func() -> void:
		if not is_inside_tree():
			return
		var layer := CanvasLayer.new()
		layer.layer = 90
		add_child(layer)
		var card: Control = OUTRO_SCRIPT.new() as Control
		card.set("mode", "outro")
		card.set("chapter_id", chapter_id)
		card.set("run_stats", stats)
		layer.add_child(card)
		card.connect("finished", func() -> void:
			if SceneRouter != null and SceneRouter.has_method("show_zodiac_map"):
				SceneRouter.call("show_zodiac_map"))
	)


## Victory: the hero stops taking input, so nothing leaks to them behind the outro card.
func _freeze_hero() -> void:
	var p: Node = _room_player(current_room) if current_room != null else null
	if p == null:
		return
	var motor: Node = p.get("motor") as Node
	if motor != null:
		motor.set("input_enabled", false)
	for n in ["CombatController", "PulseCharger", "TalismanController", "PowerController"]:
		var c: Node = p.get_node_or_null(n)
		if c != null:
			c.set_process_unhandled_input(false)
			if n == "PulseCharger":
				c.set_process(false)


## Zodiac rooms break their seal (door count, +1 HP) but pay nothing into the Classic
## meta layer (Echoes, awards): CONTRACTS §5.
func _on_room_cleared(room_id: String) -> void:
	if cleared_rooms.has(room_id):
		return
	cleared_rooms[room_id] = true
	var r_info: Dictionary = (level_data.get("rooms", {}) as Dictionary).get(room_id, {})
	if not bool(r_info.get("seal", false)):
		return
	var n: int = seal_count()
	seal_broken.emit(room_id, n)
	_prompt("ROOM CLEARED - %d / %d" % [n, seals_required()] if n < seals_required() else "THE WAY TO THE MASK IS OPEN")
	get_tree().call_group(&"camera_rig", &"add_trauma", 0.3)
	if AudioManager != null:
		AudioManager.play_sfx(&"terminal_restore")
	var p: Node = _room_player(current_room) if current_room != null else null
	var hc: HealthComponent = p.get_node_or_null("HealthComponent") as HealthComponent if p != null else null
	if hc != null:
		hc.heal(1)


## A white ring that fills while Pulse is held past a full charge: the Full Flash tier.
class _FlashCharge extends Node2D:
	var _charger: Node = null
	var _t: float = 0.0
	var _was_drawn: bool = false

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat
		z_index = 6
		position = Vector2(0, -14)
		_charger = get_parent().get_node_or_null("PulseCharger")

	func _process(delta: float) -> void:
		_t += delta
		var charging: bool = _charger != null and bool(_charger.get("is_charging"))
		if charging or _was_drawn:
			queue_redraw()
		_was_drawn = charging

	## The Full Flash rides on a Scream: no ring if the battery or cooldown can't pay for one.
	func _scream_ready() -> bool:
		var battery: Node = get_parent().get_node_or_null("Battery")
		var energy: float = float(battery.get("energy")) if battery != null else 100.0
		var cds: Dictionary = _charger.get("cooldowns") as Dictionary
		return PulseCharger.get_affordable_tier(2, energy) == 2 and float(cds.get(2, 0.0)) <= 0.0

	func _draw() -> void:
		if _charger == null or not bool(_charger.get("is_charging")):
			return
		if GameConfig == null or GameConfig.data == null:
			return
		var full: float = GameConfig.data.charge_full_time
		var ct: float = float(_charger.get("charge_time"))
		if ct < full or not _scream_ready():
			return
		var k: float = clampf((ct - full) / ZodiacHost.FLASH_EXTRA, 0.0, 1.0)
		var r: float = 30.0
		draw_arc(Vector2.ZERO, r, -PI * 0.5, -PI * 0.5 + TAU * k, 40, Color(1, 1, 1, 0.9), 2.5)
		if k >= 1.0:
			var a: float = 0.6 + 0.4 * sin(_t * 14.0)
			draw_circle(Vector2.ZERO, r + 6.0, Color(1, 1, 1, 0.08 * a))
			draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 40, Color(1, 1, 1, a), 1.5)
			ZodiacArt.center_text(self, Vector2(0, -r - 12.0), "FULL FLASH", Color(1, 1, 1, a), 12)
