class_name ManifestVisual
extends Node2D

## ManifestVisual
## Enemy "Visual" node backed by a ManifestSprite (data/manifests/<unit>.json).
## Implements the visual API EnemyBase and the states already call
## (set_facing, play_anim, flash, show_tell, set_alert) and maps generic anim
## names (idle, run, hurt, die, stun, evade, ...) onto the unit's animations.
## While no one-shot is playing it picks idle / run / jump / fall from motion.
## A Fighter dash telegraph plays the wind-up with a self-lit red warning tint.

const FONT: Font = preload("res://assets/fonts/Rajdhani-SemiBold.ttf")

## Generic name -> candidate manifest animations (first that exists wins).
## Per-enemy "anim_map" in data/enemies/<kind>.json overrides entries.
const DEFAULT_MAP: Dictionary = {
	"idle": ["idle", "crouch_idle", "idle_concealed"],
	"walk": ["walk", "reposition", "run"],
	"run": ["run", "run_smooth", "walk", "dash"],
	"jump": ["jump", "dash"],
	"fall": ["jump", "dash"],
	"hurt": ["hit", "hit_flash"],
	"die": ["defeat", "dissolve"],
	"stun": ["stagger", "hit"],
	"evade": ["roll", "dash", "reposition"],
	"attack": ["slash", "thrust", "slam", "release"],
	"telegraph": ["ready", "windup", "spear_ready", "draw", "aim"],
	"dash": ["dash", "run"],
	"block": ["idle"],
}
## Named tells the states pass (show_tell(&"question")) -> the glyph drawn.
const GLYPH_NAMES: Dictionary = {&"exclamation": "!", &"question": "?"}
const LOOPING_LOCOMOTION: PackedStringArray = ["idle", "walk", "run", "jump", "fall"]

@export var unit: String = ""
@export var anim_map: Dictionary = {}

var sprite: ManifestSprite = null
var tell_label: Label = null
var _body: CharacterBody2D = null
var _fighter: Fighter = null
var _oneshot: bool = false
var _locked: bool = false   ## death pose: stays until freed
var _tell_tween: Tween = null
var halo: Node2D = null     ## v3 Choir mark (enemy_data.halo)


## Thin red ring behind a Choir villain's head. Self-lit (unshaded) so it reads
## in total darkness; breathes slowly so it is never mistaken for a tell.
class HaloRing:
	extends Node2D
	const COLOR: Color = Color(0.878, 0.0, 0.0, 1.0)  # #E00000
	var radius: float = 8.0
	var _t: float = 0.0

	func _ready() -> void:
		var mat := CanvasItemMaterial.new()
		mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
		material = mat

	func _process(delta: float) -> void:
		_t += delta
		modulate.a = 0.75 + 0.25 * sin(_t * 2.2)
		queue_redraw()

	func _draw() -> void:
		draw_arc(Vector2.ZERO, radius, 0.0, TAU, 32, COLOR, 1.25, true)
		draw_arc(Vector2.ZERO, radius + 2.5, -2.4, -0.74, 12, COLOR, 1.0, true)


func _ready() -> void:
	_body = get_parent() as CharacterBody2D
	if _body != null:
		var data: Dictionary = _body.get("enemy_data") if _body.get("enemy_data") != null else {}
		if data.is_empty() and _body.get("kind") != null:
			# Children are ready before the body fills enemy_data: read the JSON directly.
			var path: String = EnemyBase.data_path(StringName(_body.get("kind")))
			if FileAccess.file_exists(path):
				data = DataLoader.load_json(path)
		if unit.is_empty():
			unit = String(data.get("manifest", ""))
		var m: Dictionary = data.get("anim_map", {})
		for k in m:
			anim_map[k] = m[k]
		_fighter = _body.get_node_or_null("Fighter") as Fighter

	if _body != null and bool(_body_data().get("halo", false)):
		halo = HaloRing.new()
		halo.name = "Halo"
		add_child(halo)  # before the sprite: drawn behind the head

	sprite = ManifestSprite.new()
	sprite.name = "ManifestSprite"
	add_child(sprite)
	sprite.unit = unit
	sprite.animation_finished.connect(_on_anim_finished)
	# Optional reskin (Zodiac Shadows reuses existing art): enemy JSON "skin_tint".
	var skin: String = str(_body_data().get("skin_tint", ""))
	if not skin.is_empty():
		sprite.modulate = Color.from_string(skin, Color.WHITE)
	# ... and "skin_scale" (a boss on a footsoldier's art).
	var skin_scale: float = float(_body_data().get("skin_scale", 1.0))
	if not is_equal_approx(skin_scale, 1.0):
		sprite.set_display_scale(float(sprite.manifest.get("scale", 1.0)) * skin_scale)
	# Manifest frames are feet-anchored; the body origin is the capsule centre.
	if _body != null:
		var cs: CollisionShape2D = _body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if cs != null and cs.shape != null:
			sprite.set_anchor_position(Vector2(0.0, cs.position.y + cs.shape.get_rect().end.y))

	if halo != null:
		var d: Dictionary = _body_data()
		halo.position = Vector2(float(d.get("halo_x", 0.0)), float(d.get("halo_y", float(d.get("bar_y", -40.0)) + 14.0)))

	tell_label = Label.new()
	tell_label.visible = false
	tell_label.text = "!"
	tell_label.position = Vector2(-10.0, -64.0)
	tell_label.size = Vector2(20.0, 20.0)
	tell_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tell_label.add_theme_font_override(&"font", FONT)
	tell_label.add_theme_font_size_override(&"font_size", 14)
	tell_label.pivot_offset = Vector2(10.0, 10.0)
	var mat := CanvasItemMaterial.new()
	mat.light_mode = CanvasItemMaterial.LIGHT_MODE_UNSHADED
	tell_label.material = mat
	add_child(tell_label)

	if _fighter != null:
		_fighter.dash_telegraphed.connect(func(duration: float) -> void:
			play_anim(&"telegraph")
			sprite.force_tint("warning", duration)
		)
		_fighter.dash_started.connect(func() -> void: play_anim(&"dash"))
	play_anim(&"idle")


func _body_data() -> Dictionary:
	if _body == null:
		return {}
	var data: Dictionary = _body.get("enemy_data") if _body.get("enemy_data") != null else {}
	if data.is_empty() and _body.get("kind") != null:
		var path: String = EnemyBase.data_path(StringName(_body.get("kind")))
		if FileAccess.file_exists(path):
			data = DataLoader.load_json(path)
	return data


func set_facing_halo(dir: int) -> void:
	if halo != null:
		halo.position.x = absf(halo.position.x) * float(dir)


func resolve(generic: StringName) -> StringName:
	var key: String = String(generic)
	var candidates: Array = []
	if anim_map.has(key):
		var v: Variant = anim_map[key]
		candidates = v if v is Array else [v]
	candidates.append_array(DEFAULT_MAP.get(key, []))
	candidates.append(key)
	for c in candidates:
		if sprite.has_anim(StringName(str(c))):
			return StringName(str(c))
	return &""


func play_anim(anim_name: StringName) -> void:
	if sprite == null or _locked:
		return
	var resolved: StringName = resolve(anim_name)
	if resolved == &"":
		return
	_oneshot = not LOOPING_LOCOMOTION.has(String(anim_name))
	_locked = anim_name == &"die"
	sprite.play_anim(resolved, _oneshot)


func set_facing(dir: int) -> void:
	if sprite != null:
		sprite.set_facing(dir)
	set_facing_halo(dir)


func flash() -> void:
	if sprite != null:
		sprite.flash(0.08)


func set_alert(val: float) -> void:
	modulate = Color(0.85 + 0.3 * val, 0.85 - 0.2 * val, 0.85 - 0.2 * val, 1.0)


## `duration` = total time on screen (pop 0.18 s + hold + fade 0.15 s).
func show_tell(glyph: Variant = "!", duration: float = 0.73) -> void:
	var text: String = str(GLYPH_NAMES.get(glyph, glyph)) if glyph is StringName else str(glyph)
	tell_label.text = text
	tell_label.modulate = Color(1.0, 0.1, 0.1, 1.0)
	tell_label.scale = Vector2.ZERO
	tell_label.visible = true
	if _tell_tween != null and _tell_tween.is_valid():
		_tell_tween.kill()
	_tell_tween = create_tween()
	_tell_tween.tween_property(tell_label, "scale", Vector2(1.5, 1.5), 0.10).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tell_tween.tween_property(tell_label, "scale", Vector2.ONE, 0.08)
	_tell_tween.tween_interval(maxf(duration - 0.33, 0.05))
	_tell_tween.tween_property(tell_label, "modulate:a", 0.0, 0.15)
	_tell_tween.tween_callback(func() -> void: tell_label.visible = false)
	flash()


func _on_anim_finished() -> void:
	if not _locked:
		_oneshot = false


func _process(_delta: float) -> void:
	if _oneshot or _locked or _body == null or sprite == null:
		return
	var loco: StringName = &"idle"
	if not _body.is_on_floor():
		loco = &"jump" if _body.velocity.y < 0.0 else &"fall"
	elif absf(_body.velocity.x) > 10.0:
		var run_speed: float = _fighter.stats.run_speed if _fighter != null else 120.0
		loco = &"run" if absf(_body.velocity.x) > run_speed * 0.6 else &"walk"
	var resolved: StringName = resolve(loco)
	if resolved != &"" and sprite.animation != resolved:
		sprite.play_anim(resolved)
