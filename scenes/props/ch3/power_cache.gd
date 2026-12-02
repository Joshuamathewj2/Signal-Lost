class_name PowerCache
extends Area2D

## PowerCache - a Power Reliquary (v4, docs/v4/V4_OVERDRIVE.md §4).
## A hidden power sealed in a reliquary off the main route. Touching it unlocks
## the power for good (Progression.unlock_power, cache key "ch3:<room>:power")
## and shows how it is used and what it costs. Barely visible (a faint red
## seam) until the hero is within REVEAL px: they are meant to be found, not
## pointed at. Art: the power's own frame from data/manifests/hero_powers.json.

signal collected(power_id: String)

const REVEAL: float = 150.0
const ICONS: Dictionary = {"shield": &"shield_bubble", "armour": &"armour_idle", "colossus": &"giant", "blaster": &"reactor"}
const TEXTS: Dictionary = {
	"shield": "ECHO SHIELD FOUND  [1]  - eats one hit; raising it rings out",
	"armour": "IRON VEIL FOUND  [2]  - armour for 6 s; heavy, loud steps",
	"colossus": "COLOSSUS FOUND  [3]  - grow huge for 5 s; every step thunders",
	"blaster": "ARC BLASTER FOUND  [4]  - chest beam; the charge is heard by all",
}

@export var room_id: String = ""
@export var power_id: String = "shield"

var taken: bool = false
var _t: float = 0.0
var _icon: ManifestSprite = null
var _near: float = 0.0


func cache_key() -> String:
	return "ch3:%s:power" % room_id


func _ready() -> void:
	add_to_group(&"power_caches")
	add_to_group(&"interactable")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(5, true)
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(30, 52)
	cs.shape = shape
	cs.position = Vector2(0, -26)
	add_child(cs)
	_icon = ManifestSprite.new()
	_icon.use_parent_material = true
	add_child(_icon)
	_icon.unit = "hero_powers"
	_icon.set_display_scale(float(_icon.manifest.get("scale", 0.115)) * (0.45 if power_id == "colossus" else 0.6))
	_icon.set_anchor_position(Vector2(0.0, -10.0))
	_icon.play_anim(StringName(ICONS.get(power_id, &"reactor")))
	if Progression != null and Progression.is_cache_taken(cache_key()):
		taken = true
		set_deferred(&"monitoring", false)
	body_entered.connect(func(b: Node2D) -> void:
		if b != null and b.is_in_group(&"player"):
			collect()
	)


func collect() -> void:
	if taken:
		return
	taken = true
	set_deferred(&"monitoring", false)
	if Progression != null:
		if not Progression.take_cache(cache_key()):
			return
		Progression.unlock_power(power_id)
	Ch3Style.banner(self, str(TEXTS.get(power_id, power_id.to_upper())))
	if AudioManager != null:
		AudioManager.play_sfx(&"key_pickup", global_position)
	if is_inside_tree():
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.3)
		# The HUD strip appears with the first power found.
		var p: Node = get_tree().get_first_node_in_group(&"player")
		var pc: PowerController = PowerController.of(p)
		if pc != null:
			pc.call_deferred("_attach_bar")
	collected.emit(power_id)


func _process(delta: float) -> void:
	_t += delta
	var p: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D if is_inside_tree() else null
	var want: float = 1.0 if p != null and p.global_position.distance_to(global_position) <= REVEAL else 0.0
	_near = move_toward(_near, want, delta * 2.0)
	if _icon != null:
		_icon.visible = not taken
		_icon.modulate.a = 0.15 + 0.85 * _near
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_t * 1.6)
	var a: float = 0.2 + 0.8 * _near
	# Reliquary: a pointed arch frame on a plinth.
	var w: Color = Ch3Style.white(0.55 * a)
	draw_line(Vector2(-16, 0), Vector2(16, 0), w, 2.0)
	draw_line(Vector2(-13, 0), Vector2(-13, -34), w, 1.5)
	draw_line(Vector2(13, 0), Vector2(13, -34), w, 1.5)
	draw_line(Vector2(-13, -34), Vector2(0, -48), w, 1.5)
	draw_line(Vector2(13, -34), Vector2(0, -48), w, 1.5)
	if taken:
		Ch3Style.dashed(self, Vector2(-10, -20), Vector2(10, -20), Ch3Style.white(0.2), 1.0, 3.0, 4.0)
		return
	draw_line(Vector2(0, -46), Vector2(0, -2), Ch3Style.red((0.25 + 0.5 * pulse) * maxf(a, 0.5)), 1.0)
	draw_arc(Vector2(0, -22), 20.0 + pulse * 3.0, 0.0, TAU, 28, Ch3Style.red((0.15 + 0.3 * pulse) * a), 1.0)
	if _near > 0.5:
		Ch3Style.label(self, Vector2(0, -62), "RELIQUARY", Ch3Style.white(0.3 + 0.3 * pulse), 10)
