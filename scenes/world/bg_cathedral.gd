class_name BgCathedral
extends RefCounted

## BgCathedral
## The Chapter III "cathedral" background set (spec §4), all line-work:
## - mid: gothic rib vaults (pointed arches), a giant rose window with red
##   glass segments, banks of organ pipes
## - near: giant hanging bells on chains and chain catenaries that sway, harder
##   after a loud noise nearby (BgSketch.noise_reactive / CableProp)
## Colours obey BgSketch.safe(): white <= 18 %, red <= 35 % alpha.

const RED: Color = Color(0.878, 0.0, 0.0, 1.0)


static func _w(a: float) -> Color:
	return Color(1, 1, 1, a)


static func _r(a: float) -> Color:
	return Color(RED.r, RED.g, RED.b, a)


## A row of pointed rib vaults spanning [x0, x1], springing at y_spring and
## rising to the apex at y_top; piers drop to y_floor.
static func make_rib_vaults(x0: float, x1: float, y_top: float, y_spring: float, y_floor: float, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "CathedralVaults"
	var bay: float = rng.randf_range(150.0, 210.0)
	var a: float = rng.randf_range(0.08, 0.12)
	var x: float = x0
	while x < x1:
		# Pointed arch: two arcs centred on the opposite springers.
		_pointed_arch(sk, Vector2(x, y_spring), Vector2(x + bay, y_spring), y_top, _w(a), 1.5)
		# Inner order (a second, smaller arch).
		_pointed_arch(sk, Vector2(x + 10.0, y_spring), Vector2(x + bay - 10.0, y_spring), y_top + 18.0, _w(a * 0.6), 1.0)
		# Diagonal ribs meeting at the boss.
		var boss := Vector2(x + bay * 0.5, y_top)
		sk.line(Vector2(x, y_spring), boss + Vector2(0, 4), _w(a * 0.5), 1.0)
		sk.line(Vector2(x + bay, y_spring), boss + Vector2(0, 4), _w(a * 0.5), 1.0)
		sk.arc(boss, 4.0, 0.0, TAU, _w(a), 1.0, 10)
		# Clustered pier (three shafts).
		for k in [-4.0, 0.0, 4.0]:
			sk.line(Vector2(x + k, y_spring), Vector2(x + k, y_floor), _w(a * (1.0 if k == 0.0 else 0.5)), 1.0)
		sk.line(Vector2(x - 8.0, y_spring), Vector2(x + 8.0, y_spring), _w(a), 1.5)
		x += bay
	sk.z_index = 0
	return sk


## Gothic two-centred arch: each side is a circle arc whose centre lies on the
## springing line, sized so both arcs meet in a point at apex_y.
static func _pointed_arch(sk: BgSketch, left: Vector2, right: Vector2, apex_y: float, col: Color, width: float) -> void:
	var span: float = right.x - left.x
	var h: float = maxf(left.y - apex_y, span * 0.55)   # taller than a half circle = pointed
	var r: float = (span * span * 0.25 + h * h) / span
	var cl := Vector2(left.x + r, left.y)    # centre of the left-hand arc
	var cr := Vector2(right.x - r, right.y)  # centre of the right-hand arc
	var a_apex_l: float = atan2(-h, span * 0.5 - r)
	var a_apex_r: float = atan2(-h, r - span * 0.5)
	sk.arc(cl, r, PI, TAU + a_apex_l if a_apex_l < 0.0 else a_apex_l, col, width, 16)
	sk.arc(cr, r, 0.0, a_apex_r, col, width, 16)


## A giant rose window: rings, tracery spokes, petal lobes; glass segments in red.
static func make_rose_window(center: Vector2, radius: float, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "CathedralRose"
	sk.position = center
	var a: float = 0.13
	var spokes: int = [12, 16][rng.randi_range(0, 1)]
	sk.arc(Vector2.ZERO, radius, 0.0, TAU, _w(a), 2.0, 64)
	sk.arc(Vector2.ZERO, radius * 0.92, 0.0, TAU, _w(a * 0.6), 1.0, 64)
	sk.arc(Vector2.ZERO, radius * 0.38, 0.0, TAU, _w(a), 1.5, 40)
	sk.arc(Vector2.ZERO, radius * 0.14, 0.0, TAU, _w(a), 1.0, 20)
	for i in range(spokes):
		var ang: float = TAU * float(i) / float(spokes)
		var dir := Vector2(cos(ang), sin(ang))
		sk.line(dir * radius * 0.14, dir * radius * 0.92, _w(a * 0.8), 1.0)
		# Petal lobe between this spoke and the next.
		var mid_ang: float = ang + PI / float(spokes)
		var lobe_c: Vector2 = Vector2(cos(mid_ang), sin(mid_ang)) * radius * 0.66
		var lobe_r: float = radius * 0.2
		sk.arc(lobe_c, lobe_r, 0.0, TAU, _w(a * 0.7), 1.0, 18)
		# Glass: a red segment arc inside some lobes (the glass "panes").
		if i % 2 == 0:
			sk.arc(lobe_c, lobe_r * 0.62, 0.0, TAU, _r(0.25), 2.0, 14)
		else:
			sk.arc(Vector2.ZERO, radius * 0.82, ang + 0.04, ang + TAU / float(spokes) - 0.04, _r(0.22), 3.0, 8)
	# Inner quatrefoil in red.
	for k in range(4):
		var qa: float = TAU * float(k) / 4.0
		sk.arc(Vector2(cos(qa), sin(qa)) * radius * 0.07, radius * 0.07, 0.0, TAU, _r(0.25), 1.0, 12)
	# A crack through the glass.
	var crack := PackedVector2Array()
	var p := Vector2(rng.randf_range(-0.3, 0.3), -1.0) * radius
	crack.append(p)
	for j in range(7):
		p += Vector2(rng.randf_range(-0.12, 0.12), 0.28) * radius
		crack.append(p)
	sk.poly(crack, _r(0.3), 1.0)
	return sk


## A bank of organ pipes standing on y_floor (tallest in the middle).
static func make_organ_pipes(base: Vector2, count: int, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "CathedralOrgan"
	sk.position = base
	var pw: float = rng.randf_range(12.0, 18.0)
	var gap: float = 4.0
	var tallest: float = rng.randf_range(260.0, 420.0)
	var a: float = rng.randf_range(0.09, 0.13)
	var total: float = float(count) * (pw + gap)
	for i in range(count):
		var t: float = absf(float(i) - float(count - 1) * 0.5) / maxf(1.0, float(count - 1) * 0.5)
		var h: float = tallest * lerpf(1.0, 0.45, t * t)
		var x: float = -total * 0.5 + float(i) * (pw + gap)
		# Pipe body + pointed cap + mouth.
		sk.poly(PackedVector2Array([Vector2(x, 0), Vector2(x, -h), Vector2(x + pw * 0.5, -h - pw * 0.6), Vector2(x + pw, -h), Vector2(x + pw, 0)]), _w(a), 1.0)
		var mouth_y: float = -h * 0.12 - 10.0
		sk.poly(PackedVector2Array([Vector2(x + 2, mouth_y), Vector2(x + pw * 0.5, mouth_y - 6), Vector2(x + pw - 2, mouth_y)]), _w(a * 0.8), 1.0)
		if rng.randf() < 0.18:
			sk.line(Vector2(x + 2, mouth_y - 10), Vector2(x + pw - 2, mouth_y - 10), _r(0.25), 1.5)
	# Console box.
	sk.rect(Rect2(-total * 0.5 - 6.0, -18.0, total + 12.0, 18.0), _w(a), 1.0)
	return sk


## A giant hanging bell on a chain from y_ceiling; sways, harder after noise.
static func make_hanging_bell(anchor: Vector2, chain_len: float, size: float, rng: RandomNumberGenerator) -> Node2D:
	var sk := BgSketch.new()
	sk.name = "CathedralBell"
	sk.position = anchor
	var a: float = rng.randf_range(0.11, 0.16)
	# Chain links.
	var y: float = 0.0
	var i: int = 0
	while y < chain_len:
		if i % 2 == 0:
			sk.rect(Rect2(-3, y, 6, 9), _w(a * 0.8), 1.0)
		else:
			sk.line(Vector2(0, y), Vector2(0, y + 9), _w(a * 0.8), 1.5)
		y += 9.0
		i += 1
	# Bell body.
	var top := Vector2(0, chain_len)
	var w: float = size * 0.5
	var body := PackedVector2Array([
		top + Vector2(-w * 0.22, 0), top + Vector2(w * 0.22, 0),
		top + Vector2(w * 0.5, size * 0.25), top + Vector2(w * 0.62, size * 0.7),
		top + Vector2(w + size * 0.12, size), top + Vector2(-w - size * 0.12, size),
		top + Vector2(-w * 0.62, size * 0.7), top + Vector2(-w * 0.5, size * 0.25),
	])
	sk.fill(body)
	sk.poly(body, _w(a), 1.5, true)
	sk.line(top + Vector2(-w * 0.58, size * 0.5), top + Vector2(w * 0.58, size * 0.5), _w(a * 0.6), 1.0)
	sk.line(top + Vector2(-w * 0.66, size * 0.82), top + Vector2(w * 0.66, size * 0.82), _w(a * 0.6), 1.0)
	sk.line(top + Vector2(-w - size * 0.12, size), top + Vector2(w + size * 0.12, size), _r(0.28), 2.0)
	sk.sway_amp = rng.randf_range(0.015, 0.03)
	sk.sway_speed = rng.randf_range(0.4, 0.7)
	sk.noise_reactive = true
	return sk


## A chain catenary between two anchors (CableProp, white).
static func make_chain(p1: Vector2, p2: Vector2, rng: RandomNumberGenerator) -> Node2D:
	return BgPropFactory.make_hanging_cable(p1, p2, Color(1, 1, 1, rng.randf_range(0.1, 0.15)), rng)
