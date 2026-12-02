class_name PropSpawner
extends RefCounted

## PropSpawner
## Builds the chapter gimmicks listed in a room's JSON "props" array
## (data/chapter3.json). Coordinates are tiles:
##   pos [x, y]          -> floor point of that tile (bell: tile centre)
##   rect [x, y, w, h]   -> pixel rect (dead_zone, bell_gate)
##   from [x, y], len    -> platform whose top edge is the top of row y
## Unknown types warn and are skipped, so data can run ahead of code.

const SCRIPTS: Dictionary = {
	"dead_zone": preload("res://scenes/props/ch3/dead_zone.gd"),
	"bell": preload("res://scenes/props/ch3/bell.gd"),
	"bell_gate": preload("res://scenes/props/ch3/bell_gate.gd"),
	"ghost_platform": preload("res://scenes/props/ch3/ghost_platform.gd"),
	"resonant_platform": preload("res://scenes/props/ch3/resonant_platform.gd"),
	"lung_vent": preload("res://scenes/props/ch3/lung_vent.gd"),
	"shrine": preload("res://scenes/props/ch3/shrine.gd"),
	"echo_cache": preload("res://scenes/props/ch3/echo_cache.gd"),
	"weapon_cache": preload("res://scenes/props/ch3/weapon_cache.gd"),
	"power_cache": preload("res://scenes/props/ch3/power_cache.gd"),
	# Zodiac Shadows: a talisman sealed in the dark (Full Flash unseals it)
	"talisman_seal": preload("res://scenes/zodiac/talisman_seal.gd"),
}


static func spawn_props(props: Array, parent: Node, room_id: String) -> Array[Node2D]:
	var out: Array[Node2D] = []
	var counts: Dictionary = {}
	for p in props:
		if not (p is Dictionary):
			continue
		var info: Dictionary = p as Dictionary
		var kind: String = str(info.get("type", ""))
		var inst: Node2D = make_prop(info, room_id)
		if inst == null:
			push_warning("PropSpawner: unknown prop type '%s' in %s" % [kind, room_id])
			continue
		counts[kind] = int(counts.get(kind, 0)) + 1
		inst.name = "%s_%d" % [kind, counts[kind]]
		parent.add_child(inst)
		out.append(inst)
	return out


## One prop node, configured but not yet in the tree (null for unknown types).
static func make_prop(info: Dictionary, room_id: String) -> Node2D:
	var kind: String = str(info.get("type", ""))
	if not SCRIPTS.has(kind):
		return _make_zodiac_prop(kind, info, room_id)
	var inst: Node2D = (SCRIPTS[kind] as GDScript).new() as Node2D
	match kind:
		"dead_zone":
			var r: Rect2 = Ch3Style.tile_rect(info.get("rect", [0, 0, 4, 4]))
			inst.position = r.position
			inst.set("size", r.size)
			inst.set("max_tier", int(info.get("max_tier", 0)))
		"bell":
			inst.position = Ch3Style.tile_center(info.get("pos", [0, 0]))
			inst.set("group", str(info.get("group", "")))
		"bell_gate":
			var g: Rect2 = Ch3Style.tile_rect(info.get("rect", [0, 0, 1, 3]))
			inst.position = g.position
			inst.set("size", g.size)
			inst.set("group", str(info.get("group", "")))
			inst.set("bells_required", int(info.get("bells", 3)))
			inst.set("window", float(info.get("window", 6.0)))
		"ghost_platform", "resonant_platform":
			var from: Array = info.get("from", [0, 0])
			var w: float = float(info.get("len", 4)) * Ch3Style.TILE
			inst.position = Vector2(float(from[0]) * Ch3Style.TILE + w * 0.5, float(from[1]) * Ch3Style.TILE)
			inst.set("width", w)
		"lung_vent":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
			inst.set("dir", 1 if int(info.get("dir", 1)) >= 0 else -1)
			inst.set("length_tiles", int(info.get("length", 12)))
			inst.set("period", float(info.get("period", 6.0)))
			inst.set("offset", float(info.get("offset", 0.0)))
		"shrine":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
		"echo_cache":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
			inst.set("room_id", room_id)
			inst.set("cache_id", str(info.get("id", "c")))
		"weapon_cache":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
			inst.set("room_id", room_id)
			inst.set("weapon_id", str(info.get("weapon", "katana")))
		"power_cache":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
			inst.set("room_id", room_id)
			inst.set("power_id", str(info.get("power", "shield")))
		"talisman_seal":
			inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
			inst.set("room_id", room_id)
			inst.set("stone_id", str(info.get("stone", "rooster")))
	return inst


## Zodiac Shadows props register by file (docs/CONTRACTS.md §4): an unknown type
## resolves to scenes/zodiac/props/<type>.gd. It is placed on the floor of "pos" and
## gets room_id + the whole JSON entry as `data` before entering the tree.
static func _make_zodiac_prop(kind: String, info: Dictionary, room_id: String) -> Node2D:
	var path: String = "res://scenes/zodiac/props/%s.gd" % kind
	if kind.is_empty() or not ResourceLoader.exists(path):
		return null
	var scr: GDScript = load(path) as GDScript
	if scr == null:
		return null
	var obj: Variant = scr.new()
	if not (obj is Node2D):
		if obj is Object and not (obj is RefCounted):
			(obj as Object).free()
		return null
	var inst: Node2D = obj as Node2D
	inst.position = Ch3Style.tile_floor(info.get("pos", [0, 0]))
	if "room_id" in inst:
		inst.set("room_id", room_id)
	if "data" in inst:
		inst.set("data", info)
	return inst
