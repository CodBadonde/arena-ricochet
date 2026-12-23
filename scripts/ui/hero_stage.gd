class_name HeroStage
extends Control
## The big full-body character on the select screen (and the main menu):
## a spotlight in the character's colour with slowly turning light rays,
## a glowing floor ring, rising sparks, and the pose on top: feet planted,
## the body slowly growing and shrinking a little.
## Switching characters swipes the old one out and slams the new one in with
## a white flash and a shockwave on the floor ring.
##
## The light is wider than the stage and must never end in a straight line: don't
## clip a stage. Beside other panels call `light_behind`; inside a framed card set
## `light_fits`.

const RAYS: int = 14
const SPARKS: int = 26
## Cells the pose is cut into, so the chest can be drawn wider than the legs.
const GRID := Vector2i(8, 18)
## How much the fighter grows and shrinks while standing.
const BREATH: float = 0.012

## Fraction of the height the pose fills.
@export var pose_height: float = 0.94
## Where the feet stand, as a fraction of the height.
@export var floor_at: float = 0.95
## Spotlight and turning rays; off where the scene behind brings its own light.
@export var spotlight: bool = true
## Fades the light out inside the stage, for a stage in a framed card.
@export var light_fits: bool = false
## How flat the floor rings lie; match the floor behind when there is one.
@export var floor_tilt: float = 0.26
## Makes the chest and head this much bigger than the legs (0 = as painted).
@export var heroic: float = 0.0

var character_id: String = ""
var skin_id: String = ""  # "" = as painted

var _tex: Texture2D
var _old_tex: Texture2D
var _anchor := Vector2(0.5, 1.0)  # middle of the body and the soles in the picture
var _old_anchor := Vector2(0.5, 1.0)
var _accent: Color = UiKit.ACCENT
var _old_accent: Color = UiKit.ACCENT
var _t: float = 0.0
var _in: float = 1.0   # 0 -> 1 entrance of the current pose
var _out: float = 1.0  # 0 -> 1 exit of the previous pose
var _sparks: Array[Vector3] = []  # x (0..1), phase, speed
var _glow: Texture2D
var _light: Control  # draws the light instead of the stage, see light_behind


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_glow = _radial_texture()
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i: int in SPARKS:
		_sparks.append(Vector3(rng.randf(), rng.randf(), rng.randf_range(0.12, 0.3)))


## Moves the light under `layer`'s later siblings, so it shines out behind the
## panels next to the hero instead of over them. `layer` is a full-screen control
## just above the background. The light follows the stage and goes with it.
func light_behind(layer: Control) -> void:
	_light = Control.new()
	_light.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_light.draw.connect(func() -> void:
		if _tex != null and is_visible_in_tree():
			_light.draw_set_transform_matrix(_light.get_global_transform().affine_inverse() * get_global_transform())
			_draw_spotlight(_light, _light_accent()))
	layer.add_child(_light)
	tree_exiting.connect(_light.queue_free)


func set_character(id: String, animate: bool = true, skin: String = "") -> void:
	if id == character_id and skin == skin_id and _tex != null:
		return
	_old_tex = _tex if animate and not GameSettings.reduced_motion else null
	_old_accent = _accent
	_old_anchor = _anchor
	character_id = id
	skin_id = skin
	_tex = GameArt.pose(id, skin)
	_anchor = CharacterRoster.pose_anchor(id)
	_accent = CharacterRoster.accent(id)
	animate = animate and not GameSettings.reduced_motion
	_in = 0.0 if animate else 1.0
	_out = 0.0


func _process(delta: float) -> void:
	_t += delta
	_in = minf(1.0, _in + delta / 0.5)
	_out = minf(1.0, _out + delta / 0.22)
	queue_redraw()
	if _light != null:
		_light.queue_redraw()


func _draw() -> void:
	if _tex == null:
		return
	var accent: Color = _light_accent()
	var floor_y: float = size.y * floor_at
	var cx: float = size.x * 0.5
	var h: float = size.y * pose_height

	if spotlight and _light == null:
		_draw_spotlight(self, accent)

	# Floor: shadow, glowing rings, and a shockwave when a new fighter lands
	var fw: float = minf(size.x * (0.34 if light_fits else 0.42), h * 0.42)
	if spotlight:
		_ellipse(Vector2(cx, floor_y), fw * 1.0, Color(0, 0, 0, 0.5), true)
	else:
		var soft := Vector2(fw * 1.15, fw * 1.15 * floor_tilt)
		draw_texture_rect(_glow, Rect2(Vector2(cx, floor_y) - soft, soft * 2.0), false, Color(0, 0, 0, 0.9))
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
		_draw_pose(_old_tex, _old_anchor, cx - k_out * size.x * 0.35, floor_y, h * (1.0 - 0.1 * k_out), Color(1, 1, 1, 1.0 - k_out), 0.0)

	# The current fighter drops in from the right, overshoots and settles
	var k_in: float = _back_out(_in)
	var x: float = cx + (1.0 - k_in) * size.x * 0.3
	var flash: float = clampf(1.0 - _in * 2.2, 0.0, 1.0) if _in < 1.0 else 0.0
	var tint := Color(1.0 + 2.0 * flash, 1.0 + 2.0 * flash, 1.0 + 2.0 * flash, clampf(_in * 3.0, 0.0, 1.0))
	_draw_pose(_tex, _anchor, x, floor_y, h * (0.92 + 0.08 * k_in), tint)


## Glow and light rays behind the character.
func _draw_spotlight(on: CanvasItem, accent: Color) -> void:
	var center := Vector2(size.x * 0.5, size.y * (floor_at - pose_height * 0.5))
	var gr: float = maxf(size.x, size.y) * 0.62
	var strength: float = 1.0
	if light_fits:  # an oval that ends at the stage's edges
		gr = size.y * 0.5 / 1.15
		strength = 1.8  # the hero covers most of it
		center = Vector2.ZERO
		on.draw_set_transform(size * 0.5, 0.0, Vector2(size.x / size.y, 1.0))
	on.draw_texture_rect(_glow, Rect2(center - Vector2(gr, gr), Vector2(gr, gr) * 2.0), false, Color(accent, 0.55 * strength))
	var ray_len: float = gr * 1.15
	for i: int in RAYS:
		var a: float = _t * 0.12 + TAU * i / RAYS
		var w: float = 0.09 + 0.04 * sin(_t * 0.9 + i * 1.7)
		var p1: Vector2 = center + Vector2.from_angle(a - w) * ray_len
		var p2: Vector2 = center + Vector2.from_angle(a + w) * ray_len
		var alpha: float = (0.10 + 0.05 * sin(_t * 1.3 + i)) * strength
		on.draw_polygon(PackedVector2Array([center, p1, p2]),
			PackedColorArray([Color(accent.lightened(0.4), alpha), Color(accent, 0.0), Color(accent, 0.0)]))
	if light_fits:
		on.draw_set_transform(Vector2.ZERO)


func _light_accent() -> Color:
	return _old_accent.lerp(_accent, _ease_out(_in))


## Puts the body (not the picture) over the floor ring with the soles on the
## floor, but never pushes art that would fit out of the stage. The picture is
## drawn as a grid (see _puppet); `life` 0 holds it still.
func _draw_pose(tex: Texture2D, anchor: Vector2, cx: float, floor_y: float, h: float, tint: Color, life: float = 1.0) -> void:
	var tsize: Vector2 = tex.get_size()
	var w: float = tsize.x * h / tsize.y
	# Very wide art (the dragon, the bike) is capped to the stage width
	var widest: float = size.x * 1.05
	if w > widest:
		h *= widest / w
		w = widest
	var spare: float = maxf(0.0, (size.x - w) / 2.0)
	var middle: float = cx - w / 2.0 + clampf((0.5 - anchor.x) * w, -spare, spare) + anchor.x * w
	var points := PackedVector2Array()
	var uvs := PackedVector2Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()
	for j: int in GRID.y + 1:
		for i: int in GRID.x + 1:
			var uv := Vector2(float(i) / GRID.x, float(j) / GRID.y)
			uvs.append(uv)
			colors.append(tint)
			points.append(Vector2(middle, floor_y) + _puppet((uv - anchor) * Vector2(w, h), h, life))
			if i < GRID.x and j < GRID.y:
				var k: int = j * (GRID.x + 1) + i
				indices.append_array([k, k + 1, k + GRID.x + 1, k + 1, k + GRID.x + 2, k + GRID.x + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colors, uvs,
		PackedInt32Array(), PackedFloat32Array(), tex.get_rid())


## Moves one point of the picture, measured from between the feet. The whole
## body grows and shrinks a little from the soles, so the feet stay locked and
## the head rises and falls the most.
func _puppet(p: Vector2, h: float, life: float) -> Vector2:
	p.x *= 1.0 + heroic * smoothstep(0.3, 0.85, clampf(-p.y / h, 0.0, 1.0))
	return p * (1.0 + BREATH * sin(_t * 1.7) * life)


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
