class_name ProgressMoment
extends Control
## A level or a mastery level gained, as a short burst over the match card on the
## results (D-087). It never takes a touch: REMATCH works straight through it.

const TIME: float = 1.8
const GOLD: Color = Color("ffc23d")

var _heading: String
var _from: int
var _to: int
var _paid: String
var _color: Color
var _art: Texture2D  # the hero, for mastery
var _soft: Texture2D
var _t: float = 0.0
var _shown: int


## `hero_art` is the hero's picture for mastery, null for the player's level.
func _init(heading: String, from: int, to: int, paid: String, color: Color = GOLD, hero_art: Texture2D = null) -> void:
	_heading = heading
	_from = from
	_to = to
	_shown = from
	_paid = paid
	_color = color
	_art = hero_art
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	name = "ProgressMoment"
	_soft = HeroStage._radial_texture()
	Sound.play("mastery_up" if _art != null else "level_up", 0.9)
	Haptics.pulse(90, 0.8)


func _process(delta: float) -> void:
	_t += delta
	# Several levels at once tick past, one after the other
	var steps: int = _to - _from
	_shown = _from + clampi(ceili((_t - 0.15) / 0.4 * steps), 0, steps)
	queue_redraw()
	if _t >= TIME:
		queue_free()


func _draw() -> void:
	var still: bool = GameSettings.reduced_motion
	var fade: float = clampf(_t / 0.15, 0.0, 1.0) * clampf((TIME - _t) / 0.3, 0.0, 1.0)
	var c: Vector2 = size * Vector2(0.5, 0.45)
	# Over the whole card, up to its metal frame
	draw_style_box(UiKit.box(Color(0.03, 0.04, 0.08, 0.93 * fade), 12, Color.TRANSPARENT, 0), Rect2(Vector2.ZERO, size).grow(26.0))
	var grow: float = 1.0 if still else minf(_t / 0.35, 1.0)
	var r: float = size.y * 0.46 * grow
	draw_texture_rect(_soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_color, 0.75 * fade))
	for i: int in 14:
		var a: float = (0.0 if still else _t * 0.4) + TAU * i / 14.0
		var ray := Color(_color.lightened(0.3), 0.34 * fade)
		draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - 0.09) * r, c + Vector2.from_angle(a + 0.09) * r]),
			PackedColorArray([ray, Color(ray, 0.0), Color(ray, 0.0)]))
	if not still:
		for i: int in 22:  # sparks thrown out once
			var a: float = i * 2.4
			var k: float = clampf((_t - 0.15) / (0.6 + 0.03 * (i % 9)), 0.0, 1.0)
			var at: Vector2 = c + Vector2.from_angle(a) * size.y * (0.12 + 0.36 * (1.0 - pow(1.0 - k, 2.0)))
			var s: float = (5.0 + i % 4 * 3.0) * (1.0 - k)
			draw_circle(at, s, Color(_color.lightened(0.5), fade * (1.0 if k > 0.0 else 0.0)))
	var pop: float = 1.0
	if not still:
		var p: float = clampf(_t / 0.4, 0.0, 1.0)
		pop = 1.0 + 1.1 * pow(1.0 - p, 3.0)
	if _art != null:
		var h: float = size.y * 0.46 * pop
		var w: float = h * _art.get_width() / _art.get_height()
		draw_texture_rect(_art, Rect2(c - Vector2(w, h) / 2.0, Vector2(w, h)), false, Color(1, 1, 1, fade))
	else:
		_text(str(_shown), c.y + 62.0 * pop, roundi(170 * pop), Color(1, 1, 1, fade), 30)
	_text(_heading if _art == null else "%s %d" % [_heading, _shown], size.y * 0.15, 52, Color(_color.lightened(0.25), fade), 14)
	if _paid != "":
		_text(_paid, size.y * 0.9, 34, Color(UiKit.TEXT, fade * clampf((_t - 0.4) / 0.2, 0.0, 1.0)), 10)


func _text(text: String, y: float, font_size: int, color: Color, edge: int) -> void:
	var font: Font = UiKit.font()
	var fs: int = UiKit.fit_size(text, font_size, size.x - 60.0) if font_size < 100 else font_size
	draw_string_outline(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, edge, Color(0, 0, 0, 0.85 * color.a))
	draw_string(font, Vector2(0, y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, color)
