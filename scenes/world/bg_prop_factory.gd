class_name BgPropFactory
extends RefCounted

## BgPropFactory
## Procedural generator for atmospheric feudal-cyberpunk background silhouettes:
## Shoji screen lattices, industrial cranes, massive stone pillars, steel gantries,
## spinning ventilation fans, steam vents, and swaying catenary cables.

const FAN_SCENE: PackedScene = preload("res://scenes/props/fan_prop.tscn")
const STEAM_VENT_SCENE: PackedScene = preload("res://scenes/props/steam_vent.tscn")
const CABLE_SCENE: PackedScene = preload("res://scenes/props/cable_prop.tscn")

static func _make_mat() -> CanvasItemMaterial:
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	return mat

# 1. Shoji Screen Frames (feudal lattice partitions)
static func make_shoji_screen(pos: Vector2, size: Vector2, color: Color, _rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	# Translucent backing paper
	var backing := Polygon2D.new()
	backing.polygon = PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0),
		Vector2(size.x, size.y), Vector2(0, size.y)
	])
	backing.color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, 0.45)
	backing.material = mat
	root.add_child(backing)

	# Outer Wooden/Steel Border Frame
	var border := Line2D.new()
	border.points = PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0),
		Vector2(size.x, size.y), Vector2(0, size.y),
		Vector2.ZERO
	])
	border.width = 2.5
	border.default_color = color
	border.material = mat
	root.add_child(border)

	# Vertical Lattice Muntins
	var col_w: float = 24.0
	var cx: float = col_w
	while cx < size.x - 4.0:
		var v_line := Line2D.new()
		v_line.points = PackedVector2Array([Vector2(cx, 0), Vector2(cx, size.y)])
		v_line.width = 1.0
		v_line.default_color = Color(color.r * 0.9, color.g * 0.9, color.b * 0.9, 0.85)
		v_line.material = mat
		root.add_child(v_line)
		cx += col_w

	# Horizontal Lattice Muntins
	var row_h: float = 20.0
	var ry: float = row_h
	while ry < size.y - 4.0:
		var h_line := Line2D.new()
		h_line.points = PackedVector2Array([Vector2(0, ry), Vector2(size.x, ry)])
		h_line.width = 1.0
		h_line.default_color = Color(color.r * 0.9, color.g * 0.9, color.b * 0.9, 0.85)
		h_line.material = mat
		root.add_child(h_line)
		ry += row_h

	return root

# 2. Massive Stone Monolith Pillars
static func make_pillar(pos: Vector2, height: float, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var w: float = rng.randf_range(48.0, 80.0)

	# Main Pillar Body
	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2(-w * 0.5, 0), Vector2(w * 0.5, 0),
		Vector2(w * 0.5, height), Vector2(-w * 0.5, height)
	])
	poly.color = color
	poly.material = mat
	root.add_child(poly)

	# Capital Bevel at top
	var cap := Polygon2D.new()
	cap.polygon = PackedVector2Array([
		Vector2(-w * 0.5 - 6.0, 0), Vector2(w * 0.5 + 6.0, 0),
		Vector2(w * 0.5 + 2.0, 10.0), Vector2(-w * 0.5 - 2.0, 10.0)
	])
	cap.color = Color(color.r * 1.25, color.g * 1.25, color.b * 1.25, 1.0)
	cap.material = mat
	root.add_child(cap)

	# Base Bevel at bottom
	var base := Polygon2D.new()
	base.polygon = PackedVector2Array([
		Vector2(-w * 0.5 - 2.0, height - 10.0), Vector2(w * 0.5 + 2.0, height - 10.0),
		Vector2(w * 0.5 + 8.0, height), Vector2(-w * 0.5 - 8.0, height)
	])
	base.color = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 1.0)
	base.material = mat
	root.add_child(base)

	# Central Accent Groove
	var groove := Line2D.new()
	groove.points = PackedVector2Array([Vector2(0, 14.0), Vector2(0, height - 14.0)])
	groove.width = 2.0
	groove.default_color = Color(color.r * 0.6, color.g * 0.6, color.b * 0.6, 1.0)
	groove.material = mat
	root.add_child(groove)

	return root

# 3. Industrial Cranes (construction boom cranes)
static func make_crane(pos: Vector2, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var mast_h: float = rng.randf_range(160.0, 260.0)
	var jib_len: float = rng.randf_range(140.0, 240.0)
	var rear_len: float = jib_len * 0.35

	# Vertical Truss Mast
	var mast_w: float = 14.0
	var mast_l := Line2D.new()
	mast_l.points = PackedVector2Array([Vector2(-mast_w * 0.5, 0), Vector2(-mast_w * 0.5, mast_h)])
	mast_l.width = 2.0
	mast_l.default_color = color
	mast_l.material = mat
	root.add_child(mast_l)

	var mast_r := Line2D.new()
	mast_r.points = PackedVector2Array([Vector2(mast_w * 0.5, 0), Vector2(mast_w * 0.5, mast_h)])
	mast_r.width = 2.0
	mast_r.default_color = color
	mast_r.material = mat
	root.add_child(mast_r)

	# Mast Cross-Bracing
	var step_y: float = 18.0
	var cy: float = 0.0
	while cy < mast_h:
		var brace := Line2D.new()
		brace.points = PackedVector2Array([Vector2(-mast_w * 0.5, cy), Vector2(mast_w * 0.5, cy + step_y)])
		brace.width = 1.0
		brace.default_color = Color(color.r * 0.8, color.g * 0.8, color.b * 0.8, 1.0)
		brace.material = mat
		root.add_child(brace)
		cy += step_y

	# Crane Jib (horizontal boom)
	var jib := Line2D.new()
	jib.points = PackedVector2Array([Vector2(-rear_len, 0), Vector2(jib_len, 0)])
	jib.width = 2.5
	jib.default_color = color
	jib.material = mat
	root.add_child(jib)

	# Crane Apex Tower & Stay Cables
	var apex_h: float = -28.0
	var cable_stay := Line2D.new()
	cable_stay.points = PackedVector2Array([
		Vector2(-rear_len, 0), Vector2(0, apex_h),
		Vector2(jib_len * 0.5, 0), Vector2(0, apex_h),
		Vector2(jib_len * 0.85, 0)
	])
	cable_stay.width = 1.0
	cable_stay.default_color = Color(color.r * 0.85, color.g * 0.85, color.b * 0.85, 1.0)
	cable_stay.material = mat
	root.add_child(cable_stay)

	# Counterweight Block
	var cw := Polygon2D.new()
	cw.polygon = PackedVector2Array([
		Vector2(-rear_len, 0), Vector2(-rear_len + 22.0, 0),
		Vector2(-rear_len + 22.0, 16.0), Vector2(-rear_len, 16.0)
	])
	cw.color = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 1.0)
	cw.material = mat
	root.add_child(cw)

	return root

# 4. Feudal-Industrial Megastructure Skyline
static func make_skyline(pos: Vector2, width: float, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var cx: float = 0.0
	while cx < width:
		var b_w: float = rng.randf_range(36.0, 72.0)
		var b_h: float = rng.randf_range(80.0, 200.0)

		# Stepped Cyber-Tower
		var tower := Polygon2D.new()
		tower.polygon = PackedVector2Array([
			Vector2(cx, 0), Vector2(cx + b_w, 0),
			Vector2(cx + b_w, -b_h), Vector2(cx, -b_h)
		])
		tower.color = color
		tower.material = mat
		root.add_child(tower)

		# Pagoda-style eaves on every 3rd tower
		if rng.randf() < 0.45:
			var eave := Polygon2D.new()
			eave.polygon = PackedVector2Array([
				Vector2(cx - 8.0, -b_h), Vector2(cx + b_w + 8.0, -b_h),
				Vector2(cx + b_w + 4.0, -b_h - 6.0), Vector2(cx - 4.0, -b_h - 6.0)
			])
			eave.color = Color(color.r * 1.3, color.g * 1.3, color.b * 1.3, 1.0)
			eave.material = mat
			root.add_child(eave)

		# Antenna mast
		if rng.randf() < 0.5:
			var ant := Line2D.new()
			ant.points = PackedVector2Array([Vector2(cx + b_w * 0.5, -b_h), Vector2(cx + b_w * 0.5, -b_h - rng.randf_range(16.0, 36.0))])
			ant.width = 1.0
			ant.default_color = Color(color.r * 1.2, color.g * 1.2, color.b * 1.2, 1.0)
			ant.material = mat
			root.add_child(ant)

		cx += b_w + rng.randf_range(8.0, 24.0)

	return root

# 5. Open-Truss Steel Gantries
static func make_gantry(pos: Vector2, length: float, color: Color, _rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var h: float = 20.0
	var top_line := Line2D.new()
	top_line.points = PackedVector2Array([Vector2.ZERO, Vector2(length, 0)])
	top_line.width = 2.0
	top_line.default_color = color
	top_line.material = mat
	root.add_child(top_line)

	var bot_line := Line2D.new()
	bot_line.points = PackedVector2Array([Vector2(0, h), Vector2(length, h)])
	bot_line.width = 2.0
	bot_line.default_color = color
	bot_line.material = mat
	root.add_child(bot_line)

	# Diagonal Cross-Truss
	var truss := Line2D.new()
	var truss_pts := PackedVector2Array()
	var step: float = 18.0
	var x: float = 0.0
	var is_top: bool = true
	while x <= length:
		truss_pts.append(Vector2(x, 0.0 if is_top else h))
		is_top = not is_top
		x += step
	truss.points = truss_pts
	truss.width = 1.0
	truss.default_color = Color(color.r * 0.85, color.g * 0.85, color.b * 0.85, 1.0)
	truss.material = mat
	root.add_child(truss)

	# Handrail
	var rail := Line2D.new()
	rail.points = PackedVector2Array([Vector2(0, -8.0), Vector2(length, -8.0)])
	rail.width = 1.0
	rail.default_color = Color(color.r * 0.8, color.g * 0.8, color.b * 0.8, 1.0)
	rail.material = mat
	root.add_child(rail)

	return root

# 6. Pipe Runs with Flanges & Drops
static func make_pipe_run(pos: Vector2, length: float, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var pipe_w: float = rng.randf_range(8.0, 14.0)
	var pipe := Line2D.new()
	pipe.points = PackedVector2Array([Vector2.ZERO, Vector2(length, 0)])
	pipe.width = pipe_w
	pipe.default_color = color
	pipe.material = mat
	root.add_child(pipe)

	# Flanges along pipe
	var x: float = rng.randf_range(30.0, 60.0)
	while x < length - 20.0:
		var flange := Polygon2D.new()
		flange.polygon = PackedVector2Array([
			Vector2(x - 3, -pipe_w * 0.75), Vector2(x + 3, -pipe_w * 0.75),
			Vector2(x + 3, pipe_w * 0.75), Vector2(x - 3, pipe_w * 0.75)
		])
		flange.color = Color(color.r * 1.3, color.g * 1.3, color.b * 1.3, 1.0)
		flange.material = mat
		root.add_child(flange)
		x += rng.randf_range(60.0, 100.0)

	return root

# 7. Animated Wall Ventilation Fan
static func make_spinning_fan(pos: Vector2, size_r: float, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var fan_inst: Node2D = FAN_SCENE.instantiate() as Node2D
	fan_inst.position = pos
	if "radius" in fan_inst:
		fan_inst.set("radius", size_r)
	if "prop_color" in fan_inst:
		fan_inst.set("prop_color", color)
	if "rotation_speed" in fan_inst:
		fan_inst.set("rotation_speed", rng.randf_range(160.0, 320.0))
	return fan_inst

# 8. Animated Steam Vent
static func make_steam_pipe(pos: Vector2, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var pipe_h: float = rng.randf_range(24.0, 48.0)
	var pipe := Line2D.new()
	pipe.points = PackedVector2Array([Vector2(0, pipe_h), Vector2(0, 0)])
	pipe.width = 10.0
	pipe.default_color = color
	pipe.material = mat
	root.add_child(pipe)

	var vent_inst: Node2D = STEAM_VENT_SCENE.instantiate() as Node2D
	vent_inst.position = Vector2.ZERO
	root.add_child(vent_inst)
	return root

# 9. Swaying Hanging Cables
static func make_hanging_cable(p1: Vector2, p2: Vector2, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var cable_inst: Node2D = CABLE_SCENE.instantiate() as Node2D
	cable_inst.position = p1
	if "p1" in cable_inst:
		cable_inst.set("p1", Vector2.ZERO)
	if "p2" in cable_inst:
		cable_inst.set("p2", p2 - p1)
	if "base_sag" in cable_inst:
		cable_inst.set("base_sag", rng.randf_range(20.0, 50.0))
	if "cable_color" in cable_inst:
		cable_inst.set("cable_color", color)
	return cable_inst

# 10. Machine Blocks
static func make_machine_block(pos: Vector2, size: Vector2, color: Color, rng: RandomNumberGenerator) -> Node2D:
	var root: Node2D = Node2D.new()
	root.position = pos
	var mat := _make_mat()

	var poly := Polygon2D.new()
	poly.polygon = PackedVector2Array([
		Vector2.ZERO, Vector2(size.x, 0),
		Vector2(size.x, size.y), Vector2(0, size.y)
	])
	poly.color = color
	poly.material = mat
	root.add_child(poly)

	# Seam Line
	var seam := Line2D.new()
	seam.points = PackedVector2Array([Vector2(size.x * 0.5, 4), Vector2(size.x * 0.5, size.y - 4)])
	seam.width = 1.0
	seam.default_color = Color(color.r * 0.7, color.g * 0.7, color.b * 0.7, 1.0)
	seam.material = mat
	root.add_child(seam)

	return root

static func make_random_prop(pos: Vector2, color: Color, rng: RandomNumberGenerator, max_height: float = 720.0) -> Node2D:
	var choice: int = rng.randi_range(0, 7)
	match choice:
		0:
			return make_shoji_screen(pos, Vector2(rng.randf_range(80.0, 140.0), rng.randf_range(120.0, 200.0)), color, rng)
		1:
			return make_pillar(pos, minf(rng.randf_range(160.0, 360.0), max_height), color, rng)
		2:
			return make_gantry(pos, rng.randf_range(120.0, 260.0), color, rng)
		3:
			var p2 := pos + Vector2(rng.randf_range(80.0, 180.0), rng.randf_range(-10.0, 20.0))
			return make_hanging_cable(pos, p2, color, rng)
		4:
			return make_spinning_fan(pos, rng.randf_range(18.0, 28.0), color, rng)
		5:
			return make_pipe_run(pos, rng.randf_range(90.0, 220.0), color, rng)
		6:
			return make_steam_pipe(pos, color, rng)
		_:
			return make_machine_block(pos, Vector2(rng.randf_range(50.0, 90.0), rng.randf_range(40.0, 80.0)), color, rng)


# --- v3 megacity set (line-work only; see BgSketch for the palette budget) ------

## A vanishing megacity tower as white wireframe with a window grid. Some are
## snapped in half: the top block leans away over a jagged red structural scar.
static func make_wire_tower(base: Vector2, w: float, h: float, rng: RandomNumberGenerator, snapped: bool = false) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "WireTower"
	sk.position = base
	var a: float = rng.randf_range(0.07, 0.12)
	var white := Color(1, 1, 1, a)
	var win := Color(1, 1, 1, a * 0.55)
	var break_y: float = -h * rng.randf_range(0.45, 0.7) if snapped else -h
	# Lower block (or the whole tower).
	sk.poly(PackedVector2Array([Vector2(0, 0), Vector2(0, break_y), Vector2(w, break_y), Vector2(w, 0)]), white, 1.0)
	_window_grid(sk, Rect2(4, break_y + 6, w - 8, -break_y - 12), win, rng)
	if not snapped:
		sk.line(Vector2(0, -h), Vector2(w, -h), white, 1.0)
		if rng.randf() < 0.6:
			var mx: float = w * rng.randf_range(0.3, 0.7)
			sk.line(Vector2(mx, -h), Vector2(mx, -h - rng.randf_range(24.0, 70.0)), white, 1.0)
		# Setback crown.
		if rng.randf() < 0.5:
			var inset: float = w * 0.2
			sk.poly(PackedVector2Array([Vector2(inset, -h), Vector2(inset, -h - 28), Vector2(w - inset, -h - 28), Vector2(w - inset, -h)]), white, 1.0)
		return sk
	# Jagged scar across the break, in red.
	var scar := PackedVector2Array()
	var steps: int = maxi(4, int(w / 10.0))
	for i in range(steps + 1):
		var x: float = w * float(i) / float(steps)
		scar.append(Vector2(x, break_y + rng.randf_range(-9.0, 9.0)))
	sk.poly(scar, Color(0.878, 0, 0, rng.randf_range(0.22, 0.33)), 1.5)
	# Cracks running down from the scar.
	for i in range(rng.randi_range(1, 3)):
		var cx: float = rng.randf_range(w * 0.15, w * 0.85)
		var crack := PackedVector2Array([Vector2(cx, break_y)])
		var cy: float = break_y
		for j in range(4):
			cy += rng.randf_range(10.0, 26.0)
			crack.append(Vector2(cx + rng.randf_range(-8.0, 8.0), cy))
		sk.poly(crack, Color(0.878, 0, 0, 0.2), 1.0)
	# The upper block, leaning off the break.
	var top_h: float = h + break_y
	var lean: float = rng.randf_range(-0.22, 0.22)
	var pivot := Vector2(w if lean > 0.0 else 0.0, break_y - 6.0)
	var corners: Array[Vector2] = [Vector2(0, break_y - 6.0), Vector2(0, break_y - 6.0 - top_h), Vector2(w, break_y - 6.0 - top_h), Vector2(w, break_y - 6.0)]
	var top := PackedVector2Array()
	for c in corners:
		top.append(pivot + (c - pivot).rotated(lean))
	sk.poly(top, white, 1.0, true)
	for i in range(1, 4):
		var t: float = float(i) / 4.0
		sk.line(top[0].lerp(top[1], t), top[3].lerp(top[2], t), win, 1.0)
	return sk


static func _window_grid(sk: BgSketch, r: Rect2, col: Color, rng: RandomNumberGenerator) -> void:
	if r.size.x < 8.0 or r.size.y < 8.0:
		return
	var cols: int = maxi(1, int(r.size.x / rng.randf_range(10.0, 16.0)))
	var rows: int = maxi(1, int(r.size.y / rng.randf_range(12.0, 20.0)))
	for i in range(1, cols):
		var x: float = r.position.x + r.size.x * float(i) / float(cols)
		sk.line(Vector2(x, r.position.y), Vector2(x, r.end.y), col, 1.0)
	for j in range(1, rows):
		if rng.randf() < 0.75:
			var y: float = r.position.y + r.size.y * float(j) / float(rows)
			sk.line(Vector2(r.position.x, y), Vector2(r.end.x, y), col, 1.0)


## A slowly drifting broken fragment: torii, stair flight or pipe segment.
static func make_fragment(pos: Vector2, rng: RandomNumberGenerator, kind: int = -1) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "Fragment"
	sk.position = pos
	var white := Color(1, 1, 1, rng.randf_range(0.1, 0.16))
	var red := Color(0.878, 0, 0, rng.randf_range(0.18, 0.3))
	var s: float = rng.randf_range(0.7, 1.3)
	var k: int = kind if kind >= 0 else rng.randi_range(0, 2)
	match k:
		0:
			# Broken torii: one pillar snapped, the kasagi tilted.
			sk.line(Vector2(-22, 30) * s, Vector2(-20, -24) * s, white, 1.5)
			sk.line(Vector2(22, 4) * s, Vector2(20, -24) * s, white, 1.5)
			sk.poly(PackedVector2Array([Vector2(-34, -26) * s, Vector2(0, -31) * s, Vector2(34, -27) * s]), white, 2.0)
			sk.line(Vector2(-26, -16) * s, Vector2(26, -16) * s, white, 1.0)
			sk.poly(PackedVector2Array([Vector2(18, 4) * s, Vector2(21, 8) * s, Vector2(24, 3) * s, Vector2(26, 7) * s]), red, 1.0)
		1:
			# A flight of stairs, torn at both ends.
			var pts := PackedVector2Array()
			var x: float = -36.0
			var y: float = 18.0
			pts.append(Vector2(x, y) * s)
			for i in range(6):
				y -= 8.0
				pts.append(Vector2(x, y) * s)
				x += 12.0
				pts.append(Vector2(x, y) * s)
			sk.poly(pts, white, 1.5)
			sk.line(Vector2(-36, 26) * s, Vector2(36, -22) * s, white, 1.0)
			sk.line(Vector2(36, -30) * s, Vector2(40, -20) * s, red, 1.0)
		_:
			# Pipe segment with flanges, one end sheared.
			var L: float = rng.randf_range(50.0, 90.0) * s
			sk.line(Vector2(-L * 0.5, -5), Vector2(L * 0.5, -5), white, 1.0)
			sk.line(Vector2(-L * 0.5, 5), Vector2(L * 0.5, 5), white, 1.0)
			sk.line(Vector2(-L * 0.5, -8), Vector2(-L * 0.5, 8), white, 2.0)
			sk.poly(PackedVector2Array([Vector2(L * 0.5, -5), Vector2(L * 0.5 + 4, -1), Vector2(L * 0.5 - 2, 2), Vector2(L * 0.5 + 3, 5)]), red, 1.0)
	sk.rotation = rng.randf_range(-0.5, 0.5)
	sk.drift_amp = Vector2(rng.randf_range(6.0, 16.0), rng.randf_range(8.0, 20.0))
	sk.drift_speed = rng.randf_range(0.12, 0.25)
	sk.spin_speed = rng.randf_range(-0.03, 0.03)
	return sk


## Wireframe truss gantry (mid layer, megacity).
static func make_wire_gantry(pos: Vector2, length: float, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "WireGantry"
	sk.position = pos
	var white := Color(1, 1, 1, rng.randf_range(0.08, 0.13))
	var h: float = 14.0
	sk.line(Vector2(0, 0), Vector2(length, 0), white, 1.0)
	sk.line(Vector2(0, h), Vector2(length, h), white, 1.0)
	var x: float = 0.0
	var up: bool = true
	while x < length:
		var nx: float = minf(x + 16.0, length)
		sk.line(Vector2(x, 0.0 if up else h), Vector2(nx, h if up else 0.0), white, 1.0)
		up = not up
		x = nx
	# Hanging struts.
	for i in range(rng.randi_range(1, 2)):
		var sx: float = rng.randf_range(10.0, length - 10.0)
		sk.line(Vector2(sx, h), Vector2(sx, h + rng.randf_range(40.0, 120.0)), white, 1.0)
	return sk


## Shoji lattice as pure outline (mid layer, megacity).
static func make_wire_shoji(pos: Vector2, size: Vector2, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "WireShoji"
	sk.position = pos
	var white := Color(1, 1, 1, rng.randf_range(0.07, 0.11))
	sk.rect(Rect2(Vector2.ZERO, size), white, 1.5)
	var cx: float = 22.0
	while cx < size.x - 4.0:
		sk.line(Vector2(cx, 0), Vector2(cx, size.y), Color(1, 1, 1, white.a * 0.6), 1.0)
		cx += 22.0
	var ry: float = 20.0
	while ry < size.y - 4.0:
		sk.line(Vector2(0, ry), Vector2(size.x, ry), Color(1, 1, 1, white.a * 0.6), 1.0)
		ry += 20.0
	# A torn corner.
	if rng.randf() < 0.5:
		sk.poly(PackedVector2Array([Vector2(size.x - 30, size.y), Vector2(size.x - 18, size.y - 14), Vector2(size.x, size.y - 22)]), Color(0.878, 0, 0, 0.22), 1.0)
	return sk


## White catenary cable that sways (harder after loud noise, see CableProp).
static func make_wire_cable(p1: Vector2, p2: Vector2, rng: RandomNumberGenerator) -> Node2D:
	return make_hanging_cable(p1, p2, Color(1, 1, 1, rng.randf_range(0.08, 0.14)), rng)
