class_name HeroStage
extends Control
## The big full-body character on the select screen (and the main menu):
## a spotlight in the character's colour with slowly turning light rays,
## a glowing floor ring, rising sparks, and the pose breathing on top.
## Switching characters swipes the old one out and slams the new one in with
## a white flash and a shockwave on the floor ring.

const RAYS: int = 14
const SPARKS: int = 26

## Fraction of the height the pose fills.
@export var pose_height: float = 0.94
## Where the feet stand, as a fraction of the height.
@export var floor_at: float = 0.95
## Spotlight and turning rays; off where the scene behind brings its own light.
@export var spotlight: bool = true
## How flat the floor rings lie; match the floor behind when there is one.
@export var floor_tilt: float = 0.26

var character_id: String = ""

var _tex: Texture2D
var _old_tex: Texture2D
var _anchor_x: float = 0.5  # middle of the body in the picture
var _old_anchor_x: float = 0.5
var _accent: Color = UiKit.ACCENT
var _old_accent: Color = UiKit.ACCENT
var _t: float = 0.0
var _in: float = 1.0   # 0 -> 1 entrance of the current pose
var _out: float = 1.0  # 0 -> 1 exit of the previous pose
var _sparks: Array[Vector3] = []  # x (0..1), phase, speed
var _glow: Texture2D


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glow = _radial_texture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in SPARKS:
		_sparks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.12, 0.3)))


func set_character(id: String, animate: bool = true) -> void:
	if id == character_id and _tex != null:
		return
	_old_tex = _tex if animate else null
	_old_accent = _accent
	_old_anchor_x = _anchor_x
	character_id = id
	_tex = GameArt.pose(id)
	_anchor_x = CharacterRoster.pose_anchor(id).x
	_accent = CharacterRoster.accent(id)
	_in = 0.0 if animate else 1.0
	_out = 0.0


func _process(delta: float) -> void:
	_t += delta
	_in = minf(1.0, _in + delta / 0.5)
	_out = minf(1.0, _out + delta / 0.22)
	queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var accent: Color = _old_accent.lerp(_accent, _ease_out(_in))
	var floor_y: float = size.y * floor_at
	var cx: float = size.x * 0.5
	var h: float = size.y * pose_height
	var center := Vector2(cx, floor_y - h * 0.5)

	if spotlight:
		_draw_spotlight(center, accent)

	# Floor: shadow, glowing rings, and a shockwave when a new fighter lands
	var fw: float = minf(size.x * 0.42, h * 0.42)
	if spotlight:
		_ellipse(Vector2(cx, floor_y), fw * 1.0, Color(0, 0, 0, 0.5), true)
	else:
		var soft := Vector2(fw * 1.25, fw * 1.25 * floor_tilt)
		draw_texture_rect(_glow, Rect2(Vector2(cx, floor_y) - soft, soft * 2.0), false, Color(0, 0, 0, 0.75))
	for i: int in 3:
		var pulse: float = fmod(_t * 0.5 + i / 3.0, 1.0)
		_ellipse(Vector2(cx, floor_y), fw * (0.7 + pulse * 0.8), Color(accent.lightened(0.3), 0.5 * (1.0 - pulse)), false, 4.0)
	if spotlight:  # elsewhere the floor itself has a circle
		_ellipse(Vector2(cx, floor_y), fw * 0.95, Color(accent.lightened(0.5), 0.9), false, 5.0)
	if _in < 1.0:
		var k: float = _ease_out(_in)
		_ellipse(Vector2(cx, floor_y), fw * (0.6 + 1.6 * k), Color(1, 1, 1, 0.8 * (1.0 - k)), false, 10.0 * (1.0 - k) + 2.0)

	# Sparks rising in the light
	for s: Vector3 in _sparks:
		var life: float = fmod(s.y + _t * s.z, 1.0)
		var px: float = cx + (s.x - 0.5) * fw * 2.4 + sin(_t * 2.0 + s.x * 20.0) * 10.0
		var py: float = floor_y - life * h * 1.05
		var r: float = 2.0 + 4.0 * s.x * (1.0 - life)
		draw_circle(Vector2(px, py), r, Color(accent.lightened(0.6), 0.8 * sin(life * PI)))

	# The previous fighter swipes out to the left
	if _old_tex != null and _out < 1.0:
		var k_out: float = _out * _out
		_draw_pose(_old_tex, _old_anchor_x, cx - k_out * size.x * 0.35, floor_y, h * (1.0 - 0.1 * k_out), Color(1, 1, 1, 1.0 - k_out))

	# The current fighter drops in from the right, overshoots and settles
	var k_in: float = _back_out(_in)
	var bob: float = sin(_t * 1.8) * h * 0.008
	var breathe: float = 1.0 + 0.012 * sin(_t * 2.3)
	var x: float = cx + (1.0 - k_in) * size.x * 0.3
	var flash: float = clampf(1.0 - _in * 2.2, 0.0, 1.0) if _in < 1.0 else 0.0
	var tint := Color(1.0 + 2.0 * flash, 1.0 + 2.0 * flash, 1.0 + 2.0 * flash, clampf(_in * 3.0, 0.0, 1.0))
	_draw_pose(_tex, _anchor_x, x, floor_y + bob, h * breathe * (0.92 + 0.08 * k_in), tint)


## Glow and light rays behind the character.
func _draw_spotlight(center: Vector2, accent: Color) -> void:
	var gr: float = maxf(size.x, size.y) * 0.62
	draw_texture_rect(_glow, Rect2(center - Vector2(gr, gr), Vector2(gr, gr) * 2.0), false, Color(accent, 0.55))
	var ray_len: float = gr * 1.15
	for i: int in RAYS:
		var a: float = _t * 0.12 + TAU * i / RAYS
		var w: float = 0.09 + 0.04 * sin(_t * 0.9 + i * 1.7)
		var p1: Vector2 = center + Vector2.from_angle(a - w) * ray_len
		var p2: Vector2 = center + Vector2.from_angle(a + w) * ray_len
		var alpha: float = 0.10 + 0.05 * sin(_t * 1.3 + i)
		draw_polygon(PackedVector2Array([center, p1, p2]),
			PackedColorArray([Color(accent.lightened(0.4), alpha), Color(accent, 0.0), Color(accent, 0.0)]))


## Puts the body (not the picture) over the floor ring, but never pushes art
## that would fit out of the stage.
func _draw_pose(tex: Texture2D, anchor_x: float, cx: float, floor_y: float, h: float, tint: Color) -> void:
	var tsize: Vector2 = tex.get_size()
	var scale_f: float = h / tsize.y
	var w: float = tsize.x * scale_f
	# Very wide art (the dragon, the bike) is capped to the stage width
	if w > size.x * 1.05:
		scale_f = size.x * 1.05 / tsize.x
		w = tsize.x * scale_f
		h = tsize.y * scale_f
	var spare: float = maxf(0.0, (size.x - w) / 2.0)
	var left: float = cx - w / 2.0 + clampf((0.5 - anchor_x) * w, -spare, spare)
	draw_texture_rect(tex, Rect2(left, floor_y - h, w, h), false, tint)


func _ellipse(c: Vector2, rx: float, col: Color, filled: bool, width: float = 2.0) -> void:
	draw_set_transform(c, 0.0, Vector2(1.0, floor_tilt))
	if filled:
		draw_circle(Vector2.ZERO, rx, col)
	else:
		draw_arc(Vector2.ZERO, rx, 0.0, TAU, 72, col, width / 0.26 * 0.35, true)
	draw_set_transform(Vector2.ZERO)


static func _ease_out(x: float) -> float:
	return 1.0 - pow(1.0 - x, 3.0)


static func _back_out(x: float) -> float:
	var c1: float = 1.70158
	var c3: float = c1 + 1.0
	return 1.0 + c3 * pow(x - 1.0, 3.0) + c1 * pow(x - 1.0, 2.0)


static func _radial_texture() -> Texture2D:
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.35), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	var tex := GradientTexture2D.new()
	tex.gradient = g
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 256
	tex.height = 256
	return tex
