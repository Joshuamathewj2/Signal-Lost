class_name BackgroundBuilder
extends RefCounted

## BackgroundBuilder
## Builds the 3-plane parallax background (z -30 / -20 / -10) as dim tri-color
## line-work (v3 spec §4). Nothing here may out-shine sonar reveals or red
## attack tells: white <= 18 % alpha, red <= 35 % alpha (BgSketch.safe).
## Every theme:
## - FarLayer: a vanishing megacity as white wireframe towers with window
##   grids; some snapped in half over red structural scars.
## - MidLayer: floating fragments (broken torii, stair flights, pipe segments).
## Theme "" (Chapters I / II, megacity): wire gantries + shoji outlines (mid),
##   swaying cables (near).
## Theme "cathedral" (Chapter III): rib vaults, a rose window, organ pipes
##   (mid), giant hanging bells and chain catenaries (near) that swing harder
##   after loud noise.
## LOW sonar quality skips the near layer (ARCH §14 degrade order).

static func build(parent: Node2D, map_rect: Rect2, seed_val: int, theme: String = "") -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_val

	var layer_configs: Array[Dictionary] = [
		# "dim" scales each plane so the unlit room stays dark ("darkness is
		# safety"): far / mid land at <= ~10-12 % white, a Scream still reveals.
		{ "name": "FarLayer", "scroll": Vector2(0.25, 0.25), "z": -30, "role": "far", "dim": 0.62 },
		{ "name": "MidLayer", "scroll": Vector2(0.55, 0.55), "z": -20, "role": "mid", "dim": 0.72 },
		{ "name": "NearLayer", "scroll": Vector2(0.80, 0.80), "z": -10, "role": "near", "dim": 0.85 },
	]

	# Extended bounds to prevent edge popping during camera scroll
	var x0: float = map_rect.position.x - 300.0
	var x1: float = map_rect.position.x + map_rect.size.x * 1.5 + 400.0
	var y0: float = map_rect.position.y
	var h: float = maxf(map_rect.size.y, 1080.0) + 300.0

	for cfg in layer_configs:
		if cfg["name"] == "NearLayer" and GameConfig != null and GameConfig.sonar_quality == 0:
			continue

		var p_layer: Parallax2D = Parallax2D.new()
		p_layer.name = cfg["name"]
		p_layer.scroll_scale = cfg["scroll"]
		p_layer.repeat_size = Vector2.ZERO
		p_layer.z_index = cfg["z"]
		p_layer.modulate.a = float(cfg["dim"])
		parent.add_child(p_layer)

		match str(cfg["role"]):
			"far":
				_build_megacity(p_layer, x0, x1, y0, h, rng)
			"mid":
				if theme == "cathedral":
					_build_cathedral_mid(p_layer, x0, x1, y0, h, map_rect, rng)
				else:
					_build_megacity_mid(p_layer, x0, x1, y0, h, rng)
				_build_fragments(p_layer, x0, x1, y0, h, rng)
			"near":
				if theme == "cathedral":
					_build_cathedral_near(p_layer, x0, x1, y0, h, rng)
				else:
					_build_megacity_near(p_layer, x0, x1, y0, h, rng)


## Theme name from a parsed room (LevelData.headers "theme"), "" by default.
static func theme_of(data: LevelData) -> String:
	if data == null:
		return ""
	return str(data.headers.get("theme", ""))


static func _build_megacity(layer: Node2D, x0: float, x1: float, y0: float, h: float, rng: RandomNumberGenerator) -> void:
	var root := Node2D.new()
	root.name = "Megacity"
	layer.add_child(root)
	var base_y: float = y0 + h
	# Two rows: a taller, fainter back row and a front row.
	for row in range(2):
		var x: float = x0 + rng.randf_range(0.0, 60.0) + float(row) * 40.0
		while x < x1:
			var w: float = rng.randf_range(50.0, 130.0) * (0.8 if row == 0 else 1.0)
			var th: float = rng.randf_range(h * 0.35, h * 0.85) * (1.1 if row == 0 else 0.8)
			var snapped: bool = rng.randf() < 0.28
			var tower: Node2D = BgPropFactory.make_wire_tower(Vector2(x, base_y), w, th, rng, snapped)
			if row == 0:
				tower.modulate.a = 0.65
			root.add_child(tower)
			x += w + rng.randf_range(20.0, 90.0)
	# Horizon datum.
	var horizon := BgSketch.new()
	horizon.name = "Horizon"
	horizon.line(Vector2(x0, base_y - 2.0), Vector2(x1, base_y - 2.0), Color(1, 1, 1, 0.08), 1.0)
	root.add_child(horizon)


static func _build_megacity_mid(layer: Node2D, x0: float, x1: float, y0: float, h: float, rng: RandomNumberGenerator) -> void:
	var x: float = x0 + rng.randf_range(20.0, 80.0)
	while x < x1:
		var y: float = y0 + rng.randf_range(60.0, h - 220.0)
		if rng.randf() < 0.5:
			layer.add_child(BgPropFactory.make_wire_gantry(Vector2(x, y), rng.randf_range(140.0, 260.0), rng))
		else:
			layer.add_child(BgPropFactory.make_wire_shoji(Vector2(x, y), Vector2(rng.randf_range(80.0, 130.0), rng.randf_range(110.0, 170.0)), rng))
		x += rng.randf_range(220.0, 340.0)


static func _build_megacity_near(layer: Node2D, x0: float, x1: float, y0: float, h: float, rng: RandomNumberGenerator) -> void:
	var x: float = x0 + rng.randf_range(30.0, 80.0)
	while x < x1:
		var y: float = y0 + rng.randf_range(30.0, h * 0.45)
		var p2 := Vector2(x, y) + Vector2(rng.randf_range(120.0, 240.0), rng.randf_range(-20.0, 30.0))
		layer.add_child(BgPropFactory.make_wire_cable(Vector2(x, y), p2, rng))
		x += rng.randf_range(200.0, 360.0)


static func _build_fragments(layer: Node2D, x0: float, x1: float, y0: float, h: float, rng: RandomNumberGenerator) -> void:
	var root := Node2D.new()
	root.name = "Fragments"
	layer.add_child(root)
	var x: float = x0 + rng.randf_range(80.0, 200.0)
	while x < x1:
		var pos := Vector2(x, y0 + rng.randf_range(80.0, h * 0.7))
		root.add_child(BgPropFactory.make_fragment(pos, rng))
		x += rng.randf_range(260.0, 460.0)


static func _build_cathedral_mid(layer: Node2D, x0: float, x1: float, y0: float, h: float, map_rect: Rect2, rng: RandomNumberGenerator) -> void:
	var root := Node2D.new()
	root.name = "CathedralMid"
	layer.add_child(root)
	# Parallax 0.55: visible content sits near the top-left of the map rect.
	var vis_h: float = maxf(map_rect.size.y, 640.0)
	var y_floor: float = y0 + h
	var y_top: float = y0 + 40.0
	var y_spring: float = y0 + vis_h * 0.42
	root.add_child(BgCathedral.make_rib_vaults(x0, x1, y_top, y_spring, y_floor, rng))
	# One rose window per ~1400 px of span, centred in the clerestory.
	var span: float = x1 - x0
	var roses: int = maxi(1, int(span / 1400.0))
	for i in range(roses):
		var cx: float = x0 + span * (float(i) + 0.5) / float(roses) + rng.randf_range(-80.0, 80.0)
		root.add_child(BgCathedral.make_rose_window(Vector2(cx, y0 + vis_h * 0.3), rng.randf_range(110.0, 150.0), rng))
	# Organ banks between the roses.
	var ox: float = x0 + rng.randf_range(200.0, 400.0)
	while ox < x1:
		root.add_child(BgCathedral.make_organ_pipes(Vector2(ox, y0 + vis_h * 0.95), rng.randi_range(7, 13), rng))
		ox += rng.randf_range(700.0, 1000.0)


static func _build_cathedral_near(layer: Node2D, x0: float, x1: float, y0: float, h: float, rng: RandomNumberGenerator) -> void:
	var root := Node2D.new()
	root.name = "CathedralNear"
	layer.add_child(root)
	var x: float = x0 + rng.randf_range(120.0, 260.0)
	var prev := Vector2(x0, y0 + 20.0)
	while x < x1:
		var chain_len: float = rng.randf_range(120.0, 320.0)
		var size: float = rng.randf_range(60.0, 110.0)
		var anchor := Vector2(x, y0 - 10.0)
		root.add_child(BgCathedral.make_hanging_bell(anchor, chain_len, size, rng))
		# A chain catenary strung from the last anchor (sways, noise-reactive).
		if rng.randf() < 0.7:
			var a := Vector2(prev.x + 30.0, y0 + rng.randf_range(10.0, 60.0))
			var b := Vector2(x - 30.0, y0 + rng.randf_range(10.0, 60.0))
			if b.x - a.x > 80.0:
				root.add_child(BgCathedral.make_chain(a, b, rng))
		prev = anchor
		x += rng.randf_range(380.0, 620.0)
