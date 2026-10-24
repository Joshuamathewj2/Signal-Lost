class_name WeaponCache
extends Area2D

## WeaponCache
## A weapon on a stand. Touching it unlocks and equips the weapon once
## (Progression.unlock_weapon(id, true), cache key "ch3:<room_id>:weapon") and
## shows a banner. Visual: the weapon's silhouette, a slow red pulse; an empty
## stand once taken.

signal collected(weapon_id: String)

const NAMES: Dictionary = {
	"katana": "KATANA", "naginata": "NAGINATA", "kunai": "KUNAI",
	"kusarigama": "KUSARIGAMA", "odachi": "ODACHI", "war_fan": "WAR FAN",
}
const HINTS: Dictionary = {
	"kusarigama": "chain reach - pull villains to you",
	"odachi": "slow, wide, devastating",
	"war_fan": "gusts redirect sound and foes",
}

@export var room_id: String = ""
@export var weapon_id: String = "kusarigama"

var taken: bool = false
var _t: float = 0.0


func cache_key() -> String:
	return "ch3:%s:weapon" % room_id


func _ready() -> void:
	add_to_group(&"weapon_caches")
	add_to_group(&"interactable")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(5, true)
	set_collision_mask_value(3, true)
	var cs := CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(32, 56)
	cs.shape = shape
	cs.position = Vector2(0, -28)
	add_child(cs)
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
		Progression.unlock_weapon(weapon_id, true)
	var nm: String = str(NAMES.get(weapon_id, weapon_id.to_upper()))
	var hint: String = str(HINTS.get(weapon_id, ""))
	Ch3Style.banner(self, "%s ACQUIRED%s  [Q] to swap" % [nm, (" - " + hint) if not hint.is_empty() else ""])
	if AudioManager != null:
		AudioManager.play_sfx(&"key_pickup", global_position)
	if is_inside_tree():
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.2)
	collected.emit(weapon_id)


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var pulse: float = 0.5 + 0.5 * sin(_t * 2.0)
	# Stand: base + two arms.
	var w: Color = Ch3Style.white(0.6)
	draw_line(Vector2(-14, 0), Vector2(14, 0), w, 2.0)
	draw_line(Vector2(-10, 0), Vector2(-10, -14), w, 1.5)
	draw_line(Vector2(10, 0), Vector2(10, -14), w, 1.5)
	draw_line(Vector2(-13, -14), Vector2(-7, -14), w, 1.5)
	draw_line(Vector2(7, -14), Vector2(13, -14), w, 1.5)
	if taken:
		Ch3Style.dashed(self, Vector2(-16, -30), Vector2(16, -30), Ch3Style.white(0.2), 1.0, 3.0, 4.0)
		return
	draw_circle(Vector2(0, -30), 18.0 + pulse * 4.0, Ch3Style.red(0.06 + 0.08 * pulse))
	draw_arc(Vector2(0, -30), 18.0 + pulse * 4.0, 0.0, TAU, 28, Ch3Style.red(0.25 + 0.35 * pulse), 1.0)
	var c: Color = Ch3Style.WHITE
	match weapon_id:
		"kusarigama":
			# Sickle + chain coil.
			draw_line(Vector2(-14, -16), Vector2(-4, -40), c, 2.0)
			draw_arc(Vector2(2, -40), 7.0, PI, TAU * 0.95, 10, c, 2.0)
			for i in range(5):
				draw_arc(Vector2(-6 + i * 4.0, -22 + sin(i) * 2.0), 2.0, 0.0, TAU, 6, Ch3Style.white(0.7), 1.0)
			draw_circle(Vector2(14, -20), 3.0, c)
		"odachi":
			# A very long blade laid across the stand.
			draw_line(Vector2(-22, -18), Vector2(24, -24), c, 2.5)
			draw_line(Vector2(-22, -18), Vector2(-30, -17), Ch3Style.red(0.9), 3.0)
			draw_line(Vector2(-22, -22), Vector2(-21, -14), c, 1.5)
		"war_fan":
			# Open fan: ribs + arc.
			var hub := Vector2(0, -16)
			for i in range(7):
				var a: float = lerpf(-PI * 0.85, -PI * 0.15, float(i) / 6.0)
				draw_line(hub, hub + Vector2(cos(a), sin(a)) * 24.0, Ch3Style.white(0.8), 1.0)
			draw_arc(hub, 24.0, -PI * 0.85, -PI * 0.15, 16, c, 2.0)
			draw_arc(hub, 14.0, -PI * 0.85, -PI * 0.15, 12, Ch3Style.red(0.8), 1.0)
		_:
			draw_line(Vector2(-16, -18), Vector2(16, -26), c, 2.0)
			draw_line(Vector2(-16, -18), Vector2(-22, -17), Ch3Style.red(0.9), 3.0)
	Ch3Style.label(self, Vector2(0, -58), str(NAMES.get(weapon_id, weapon_id)), Ch3Style.white(0.35 + 0.3 * pulse), 10)
