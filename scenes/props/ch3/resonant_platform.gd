class_name ResonantPlatform
extends StaticBody2D

## ResonantPlatform
## A bridge segment that is only solid (one-way) while it rings: 4 s after a
## Whisper / Normal wavefront, 7 s after a Scream. Each activation hums
## (noise r 220). Silent: dim red dotted outline. Ringing: bright white with a
## ripple, blinking through its last second.

signal rang(duration: float)
signal fell_silent

const RING_SOFT: float = 4.0
const RING_SCREAM: float = 7.0
const HUM_RADIUS: float = 220.0
const HUM_LOUDNESS: float = 0.9
const BLINK_TIME: float = 1.0

## Width in px. The node sits at the centre of the platform's top edge.
@export var width: float = 128.0

var ring_left: float = 0.0
var clock: float = 0.0
var _col: CollisionShape2D = null


func _ready() -> void:
	add_to_group(&"resonant_platforms")
	add_to_group(&"wave_reactive")
	material = Ch3Style.unshaded()
	collision_layer = 0
	collision_mask = 0
	set_collision_layer_value(2, true)
	_col = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(width, 8.0)
	_col.shape = shape
	_col.position = Vector2(0.0, 4.0)
	_col.one_way_collision = true
	_col.one_way_collision_margin = 4.0
	_col.disabled = true
	add_child(_col)


## Ring time for a pulse tier (0 whisper, 1 normal, 2 scream).
static func ring_duration(tier: int) -> float:
	return RING_SCREAM if tier >= 2 else RING_SOFT


func on_wavefront(profile: PulseProfile, _origin: Vector2) -> void:
	activate(ring_duration(Ch3Style.tier_of(profile)))


func activate(duration: float) -> void:
	ring_left = maxf(ring_left, duration)
	_set_solid(true)
	if NoiseBus != null and is_inside_tree():
		var ev := NoiseEvent.make(global_position, HUM_RADIUS, HUM_LOUDNESS, NoiseEvent.NoiseType.CLINK, self)
		ev.tag = &"hum"
		NoiseBus.emit_noise(ev)
	rang.emit(duration)


func is_solid() -> bool:
	return ring_left > 0.0


## Advances the ring timer (also used by unit tests without a tree).
func tick(delta: float) -> void:
	clock += delta
	if ring_left > 0.0:
		ring_left = maxf(0.0, ring_left - delta)
		if ring_left <= 0.0:
			_set_solid(false)
			fell_silent.emit()


func _set_solid(on: bool) -> void:
	if _col == null:
		return
	if is_inside_tree():
		_col.set_deferred(&"disabled", not on)
	else:
		_col.disabled = not on


func _physics_process(delta: float) -> void:
	tick(delta)
	queue_redraw()


func _draw() -> void:
	var l: float = -width * 0.5
	var r: float = width * 0.5
	if ring_left <= 0.0:
		# Silent: dim red dots.
		var x: float = l
		while x <= r:
			draw_rect(Rect2(x - 1.0, -1.0, 2.0, 2.0), Ch3Style.red(0.4))
			x += 8.0
		draw_line(Vector2(l, 0), Vector2(l, 8), Ch3Style.red(0.3), 1.0)
		draw_line(Vector2(r, 0), Vector2(r, 8), Ch3Style.red(0.3), 1.0)
		return
	var on: bool = ring_left > BLINK_TIME or fmod(ring_left, 0.2) > 0.1
	var a: float = 0.95 if on else 0.25
	draw_line(Vector2(l, 0), Vector2(r, 0), Ch3Style.white(a), 2.5)
	draw_line(Vector2(l, 8), Vector2(r, 8), Ch3Style.white(a * 0.4), 1.0)
	# Standing-wave ripple under the deck.
	var pts := PackedVector2Array()
	var steps: int = maxi(8, int(width / 6.0))
	for i in range(steps + 1):
		var t: float = float(i) / float(steps)
		var px: float = lerpf(l, r, t)
		pts.append(Vector2(px, 4.0 + sin(t * TAU * 3.0 + clock * 12.0) * 2.5 * sin(t * PI)))
	draw_polyline(pts, Ch3Style.white(a * 0.6), 1.0)
	# Ring timer: a white bar that shrinks.
	var frac: float = clampf(ring_left / RING_SCREAM, 0.0, 1.0)
	draw_line(Vector2(l, 12), Vector2(lerpf(l, r, frac), 12), Ch3Style.red(0.6), 1.0)
