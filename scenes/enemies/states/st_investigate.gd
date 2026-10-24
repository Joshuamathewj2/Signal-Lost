class_name StInvestigate
extends State

var target_pos: Vector2 = Vector2.ZERO
## v3: a triangulated hiding spot is walked to at 1.25x (msg.speed_mult).
var speed_mult: float = 1.0
## v3: true while walking toward a lure; entering that counts one "mislead".
var following_lure: bool = false

func enter(msg: Dictionary = {}) -> void:
	if actor == null:
		return
	target_pos = msg.get("pos", actor.global_position)
	speed_mult = float(msg.get("speed_mult", 1.0))
	following_lure = false
	_note_lure(bool(msg.get("lure", false)))

	var vis: Node = actor.get_node_or_null("Visual")
	# Triangulation (◎) and seismic (≋) already showed their own tell.
	if vis != null and vis.has_method("show_tell") and not bool(msg.get("triangulated", false)) and not bool(msg.get("seismic", false)):
		vis.call("show_tell", &"question")

	_walk_to(target_pos)

func _walk_to(pos: Vector2) -> void:
	var mover: PlatformMover = actor.get_node_or_null("PlatformMover") as PlatformMover
	if mover != null:
		var speed: float = (actor.profile.walk_speed * 1.4) if actor.profile != null else 70.0
		mover.move_to(pos, speed * speed_mult)

## Starting to follow a lure (not already following one) = the hero misled us.
func _note_lure(is_lure: bool) -> void:
	if is_lure and not following_lure and actor.has_method("on_misled"):
		actor.call("on_misled")
	following_lure = is_lure

func update(_delta: float) -> void:
	if actor == null:
		return

	if actor.vision != null and actor.vision.is_spotted:
		transition(&"Chase")
		return

	# Retarget on newer noise
	if actor.hearing != null and not actor.last_noise.is_empty():
		target_pos = actor.last_noise.get("pos", target_pos)
		_note_lure(bool(actor.last_noise.get("lure", false)))
		actor.last_noise.clear()
		_walk_to(target_pos)

	var mover_ref: PlatformMover = actor.get_node_or_null("PlatformMover") as PlatformMover
	if mover_ref != null and not mover_ref.is_moving:
		transition(&"Search")
