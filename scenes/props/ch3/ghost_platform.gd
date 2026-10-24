class_name GhostPlatform
extends Node2D

## GhostPlatform
## An echo of a ledge: it lights up in sonar exactly like a real one-way
## platform (same EdgeLineFactory edge, revealed by pulse light) but has NO
## collision. Two pulses whose origins are >= 128 px apart, within 10 s,
## triangulate it: a red dashed outline shows for 8 s ("exposed").

signal exposed

const EXPOSE_SPREAD: float = 128.0
const EXPOSE_WINDOW: float = 10.0
const EXPOSE_TIME: float = 8.0

## Width in px. The node sits at the centre of the platform's top edge
## (SonarSystem measures wavefronts to global_position).
@export var width: float = 128.0

var exposed_left: float = 0.0
var clock: float = 0.0
## [time, origin] of recent wavefronts that touched this ledge.
var history: Array = []
var _overlay: Node2D = null


func _ready() -> void:
	add_to_group(&"ghost_platforms")
	add_to_group(&"wave_reactive")
	var rng := RandomNumberGenerator.new()
	rng.seed = int(global_position.x * 13.0 + global_position.y)
	add_child(EdgeLineFactory.make_edge(Vector2(-width * 0.5, 0.0), Vector2(width * 0.5, 0.0), true, rng))
	_overlay = Node2D.new()
	_overlay.name = "Exposure"
	_overlay.material = Ch3Style.unshaded()
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)


func on_wavefront(_profile: PulseProfile, origin: Vector2) -> void:
	note_pulse(origin)


func note_pulse(origin: Vector2) -> void:
	if should_expose(history, origin, clock):
		expose()
	history.append([clock, origin])
	while history.size() > 8:
		history.pop_front()


## True if a previous pulse within EXPOSE_WINDOW came from >= EXPOSE_SPREAD away.
static func should_expose(hist: Array, origin: Vector2, now: float) -> bool:
	for h in hist:
		if now - float(h[0]) <= EXPOSE_WINDOW and (h[1] as Vector2).distance_to(origin) >= EXPOSE_SPREAD:
			return true
	return false


func expose() -> void:
	var was: bool = is_exposed()
	exposed_left = EXPOSE_TIME
	if not was:
		exposed.emit()


func is_exposed() -> bool:
	return exposed_left > 0.0


func _process(delta: float) -> void:
	clock += delta
	if exposed_left > 0.0:
		exposed_left = maxf(0.0, exposed_left - delta)
		_overlay.queue_redraw()
	elif _overlay != null and _overlay.visible:
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	if exposed_left <= 0.0:
		return
	var a: float = clampf(exposed_left, 0.0, 1.0) * 0.9
	var ph: float = clock * 10.0
	var h: float = 10.0
	var col: Color = Ch3Style.red(a)
	var l: float = -width * 0.5
	var r: float = width * 0.5
	Ch3Style.dashed(_overlay, Vector2(l, -2), Vector2(r, -2), col, 2.0, 6.0, 5.0, ph)
	Ch3Style.dashed(_overlay, Vector2(l, h), Vector2(r, h), col, 1.0, 6.0, 5.0, -ph)
	Ch3Style.dashed(_overlay, Vector2(l, -2), Vector2(l, h), col, 1.0, 3.0, 3.0)
	Ch3Style.dashed(_overlay, Vector2(r, -2), Vector2(r, h), col, 1.0, 3.0, 3.0)
	Ch3Style.label(_overlay, Vector2(0.0, -8.0), "ECHO", Ch3Style.red(a * 0.8), 10)
