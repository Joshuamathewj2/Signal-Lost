class_name DeadZone
extends Node2D

## DeadZone ("dead frequency")
## A rect where pulses above max_tier fail. PulseCharger asks every node in
## group `dead_zones`: contains(hero) and not allows(tier) -> the pulse fails
## and fail_burst() emits a burst of static (noise r 260) that villains hear.
## Visual: faint red scan-lines drifting inside the rect, a DEAD FREQUENCY stencil.

const BURST_RADIUS: float = 260.0
const BURST_LOUDNESS: float = 1.6

## Pixel rect, local to this node (the node sits at the rect's top-left).
@export var size: Vector2 = Vector2(256, 256)
## Highest pulse tier that still works inside (0 = Whisper only).
@export var max_tier: int = 0

var _scroll: float = 0.0
var _burst: float = 0.0


func _ready() -> void:
	add_to_group(&"dead_zones")
	material = Ch3Style.unshaded()
	z_index = -2


func rect_global() -> Rect2:
	return Rect2(global_position, size)


func contains(point: Vector2) -> bool:
	return rect_global().has_point(point)


## True when a pulse of this tier works inside the zone.
func allows(tier: int) -> bool:
	return tier_allowed(tier, max_tier)


static func tier_allowed(tier: int, max_t: int) -> bool:
	return tier <= max_t


## The failed pulse turns into static: a noise burst at the origin.
func fail_burst(origin: Vector2, source: Node = null) -> void:
	_burst = 1.0
	if NoiseBus != null:
		var ev := NoiseEvent.make(origin, BURST_RADIUS, BURST_LOUDNESS, NoiseEvent.NoiseType.IMPACT, source if source != null else self)
		ev.tag = &"static"
		NoiseBus.emit_noise(ev)
	if AudioManager != null:
		AudioManager.play_sfx(&"pulse_fail", origin)
	if is_inside_tree():
		get_tree().call_group(&"camera_rig", &"add_trauma", 0.15)
	queue_redraw()


func _process(delta: float) -> void:
	_scroll = fmod(_scroll + delta * 14.0, 12.0)
	_burst = maxf(0.0, _burst - delta * 1.6)
	queue_redraw()


func _draw() -> void:
	var a: float = 0.07 + _burst * 0.25
	var y: float = _scroll
	while y < size.y:
		draw_line(Vector2(0, y), Vector2(size.x, y), Ch3Style.red(a), 1.0)
		y += 12.0
	# Static noise ticks during a burst.
	if _burst > 0.0:
		var rng := RandomNumberGenerator.new()
		rng.seed = int(Time.get_ticks_msec() / 50)
		for i in range(int(40.0 * _burst)):
			var p := Vector2(rng.randf() * size.x, rng.randf() * size.y)
			draw_line(p, p + Vector2(rng.randf_range(6.0, 22.0), 0.0), Ch3Style.white(0.18 * _burst), 1.0)
	# Bracket corners + stencil.
	var c: Color = Ch3Style.red(0.3)
	var k: float = 18.0
	for corner in [Vector2.ZERO, Vector2(size.x, 0), Vector2(0, size.y), size]:
		var sx: float = 1.0 if corner.x == 0.0 else -1.0
		var sy: float = 1.0 if corner.y == 0.0 else -1.0
		draw_line(corner, corner + Vector2(k * sx, 0), c, 1.5)
		draw_line(corner, corner + Vector2(0, k * sy), c, 1.5)
	Ch3Style.label(self, Vector2(size.x * 0.5, 22.0), "DEAD FREQUENCY", Ch3Style.red(0.32 + _burst * 0.3), 14)
	Ch3Style.label(self, Vector2(size.x * 0.5, 38.0), "WHISPER ONLY" if max_tier == 0 else "MAX TIER %d" % max_tier, Ch3Style.red(0.22), 10)
