class_name AcousticMemory
extends RefCounted

## AcousticMemory ("they learn where you hide", docs/v3/V3_ENEMIES_AI.md §1)
## Pulse log owned by every Fighter-driven villain (EnemyBase). It keeps the
## last LOG_SIZE hero pulses this villain heard. Two heard pulses within
## TRIANGULATE_WINDOW s whose origins are within TRIANGULATE_RADIUS px of each
## other = triangulated: the villain shows ◎ and investigates that exact spot.
## A heard lure (decoy beacon, Echo Snare, Gale Redirect) wipes the log:
## villains cannot tell a beacon from the hero.
## Pure logic (time is passed in) so tests can drive it without a scene.

const LOG_SIZE: int = 4
const TRIANGULATE_WINDOW: float = 8.0
const TRIANGULATE_RADIUS: float = 120.0
const INVESTIGATE_SPEED_MULT: float = 1.25
const TELL: String = "◎"
const TELL_TIME: float = 0.6

## [{ "pos": Vector2, "time": float }], oldest first.
var pulse_log: Array[Dictionary] = []
## Origin of the pulse that completed the last triangulation.
var triangulated_at: Vector2 = Vector2.ZERO
var triangulations: int = 0


## Logs a heard pulse at `now` (s). Returns true when it triangulates the hero;
## the matched evidence is consumed so one pair answers only once.
func push_pulse(pos: Vector2, now: float) -> bool:
	_expire(now)
	for i in range(pulse_log.size() - 1, -1, -1):
		var e: Dictionary = pulse_log[i]
		if (e["pos"] as Vector2).distance_to(pos) <= TRIANGULATE_RADIUS:
			triangulated_at = pos
			triangulations += 1
			pulse_log.clear()
			return true
	pulse_log.append({"pos": pos, "time": now})
	while pulse_log.size() > LOG_SIZE:
		pulse_log.pop_front()
	return false


## A lure was heard: the evidence no longer adds up.
func reset() -> void:
	pulse_log.clear()


func size() -> int:
	return pulse_log.size()


func _expire(now: float) -> void:
	while not pulse_log.is_empty() and now - float(pulse_log[0]["time"]) > TRIANGULATE_WINDOW:
		pulse_log.pop_front()


## Lures: decoy-type noise, or any noise the hero tagged `lure`.
static func is_lure(event: NoiseEvent) -> bool:
	return event != null and (event.type == NoiseEvent.NoiseType.DECOY or event.tag == &"lure")


## A pulse the hero fired (not a banshee scream or a terminal chime).
static func is_hero_pulse(event: NoiseEvent) -> bool:
	return event != null and event.type == NoiseEvent.NoiseType.PULSE and event.tag != &"lure" \
			and event.source != null and is_instance_valid(event.source) and event.source.is_in_group(&"player")
