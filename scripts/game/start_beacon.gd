class_name StartBeacon
extends Node2D
## "This one is you" at the countdown (D-046): the arena dims except for a pool
## of light around the player's token, with a light beam, rings closing in and a
## bouncing arrow. Bursts outward and fades on GO.

const POOL: float = 330.0
const DIM: float = 0.55
const FADE: float = 0.45

var body: SimBody
var accent: Color = Color.WHITE
## The arena, so the dimming reaches past every edge of the screen.
var area: Vector2 = Vector2(1920, 1080)

var _time: float = 0.0
var _out: float = -1.0  # seconds since GO, -1 while counting
var _pool: GradientTexture2D
var _font: Font


func _ready() -> void:
	_font = UiKit.font()
	accent = accent.lerp(Color.WHITE, 0.25)
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.42, 1.0])
	g.colors = PackedColorArray([Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 0), Color(0, 0, 0.03, 1)])
	_pool = GradientTexture2D.new()
	_pool.gradient = g
	_pool.fill = GradientTexture2D.FILL_RADIAL
	_pool.fill_from = Vector2(0.5, 0.5)
	_pool.fill_to = Vector2(1.0, 0.5)
	_pool.width = 256
	_pool.height = 256


## GO: open up and disappear.
func finish() -> void:
	if _out < 0.0:
		_out = 0.0


func _process(delta: float) -> void:
	_time += delta
	if _out >= 0.0:
		_out += delta
		if _out >= FADE:
			queue_free()
			return
	queue_redraw()


func _draw() -> void:
	var c: Vector2 = body.position
	var r: float = body.radius
	var k: float = clampf(_out / FADE, 0.0, 1.0) if _out >= 0.0 else 0.0
	var a: float = (1.0 - k) * minf(1.0, _time * 4.0)
	# Dim everything but a pool of light
	var dark := Color(0, 0, 0.03, DIM * a)
	var far: float = area.x * 1.5
	draw_texture_rect(_pool, Rect2(c - Vector2(POOL, POOL), Vector2(POOL, POOL) * 2.0), false, Color(1, 1, 1, DIM * a))
	draw_rect(Rect2(c.x - far, c.y - far, far * 2.0, far - POOL), dark)
	draw_rect(Rect2(c.x - far, c.y + POOL, far * 2.0, far - POOL), dark)
	draw_rect(Rect2(c.x - far, c.y - POOL, far - POOL, POOL * 2.0), dark)
	draw_rect(Rect2(c.x + POOL, c.y - POOL, far - POOL, POOL * 2.0), dark)
	# Light beam from above
	for i: int in 3:
		var w: float = r * (1.25 - 0.35 * i)
		draw_polygon(PackedVector2Array([c + Vector2(-w, 0), c + Vector2(w, 0), c + Vector2(w * 0.5, -1300), c + Vector2(-w * 0.5, -1300)]),
			PackedColorArray([Color(accent, 0.24 * a), Color(accent, 0.24 * a), Color(accent, 0.0), Color(accent, 0.0)]))
	draw_circle(c, r * 1.7, Color(accent, 0.22 * a))
	# Rings closing in on the token (and one bursting out on GO)
	for i: int in 3:
		var t: float = fmod(_time * 0.9 + i / 3.0, 1.0)
		draw_arc(c, lerpf(POOL * 0.95, r + 16.0, t * t), 0.0, TAU, 72, Color(accent, a * t), 5.0 + 9.0 * t, true)
	if k > 0.0:
		draw_arc(c, lerpf(r, POOL * 1.5, k), 0.0, TAU, 72, Color(1, 1, 1, 1.0 - k), 16.0 * (1.0 - k) + 2.0, true)
	# Turning target marks
	for i: int in 4:
		var from: float = _time * 1.6 + TAU * i / 4.0
		draw_arc(c, r + 30.0, from, from + 0.9, 16, Color(UiKit.ACCENT, a), 12.0, true)
	# Big arrow. It comes from the side with room: below when near the top edge.
	var up: float = 1.0 if c.y < area.y * 0.42 else -1.0
	var bob: float = 16.0 * absf(sin(_time * 5.0))
	var tip: Vector2 = c + Vector2(0, up * (r + 104.0 + bob))
	var back := Vector2(0, up)
	var arrow := PackedVector2Array([tip, tip + back * 46.0 + Vector2(52, 0), tip + back * 46.0 + Vector2(22, 0), tip + back * 92.0 + Vector2(22, 0),
		tip + back * 92.0 + Vector2(-22, 0), tip + back * 46.0 + Vector2(-22, 0), tip + back * 46.0 + Vector2(-52, 0)])
	draw_colored_polygon(arrow, Color(UiKit.ACCENT, a))
	arrow.append(arrow[0])
	draw_polyline(arrow, Color(0, 0, 0, 0.8 * a), 6.0, true)
	var text: String = "YOU"
	var px: int = 64
	var w2: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := Vector2(c.x - w2 / 2.0, tip.y + (up * 104.0 + (54.0 if up > 0.0 else 0.0)))
	draw_string_outline(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, Color(0, 0, 0, 0.9 * a))
	draw_string(_font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Color(1, 1, 1, a))
