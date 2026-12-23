class_name ChargeMoment
extends Control
## The moment your own fighter is fully charged in Token Tumble (D-077): they
## burst across the screen on a band of their colour, then the power flies into
## their button. Never blocks touches, and `cut_short` ends it when you aim.
## With reduced motion it only fades in and out.

## The power has reached the button.
signal arrived

const DELAY: float = 0.3  # lets the smash that filled it start first
const HOLD: float = 1.25
const FLIGHT: float = 0.35
const BAND: float = 300.0
const SLANT: float = 70.0
const STREAKS: int = 16

## Middle of the band and of the button, set by whoever adds this.
var band_y: float = 700.0
var button_at := Vector2(400, 860)

var _id: String
var _col: Color
var _pose: Texture2D
var _soft: Texture2D
var _t: float = -DELAY
var _still: bool
var _sounded: bool = false
var _landed: bool = false
var _streaks: Array[Vector3] = []


func _init(id: String, skin: String) -> void:
	_id = id
	_col = CharacterRoster.accent(id)
	_pose = GameArt.pose(id, skin)
	_soft = HeroStage._radial_texture()
	_still = GameSettings.reduced_motion
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	UiKit.full_rect(self)
	for i: int in STREAKS:
		_streaks.append(Vector3(randf(), randf(), randf_range(0.6, 1.4)))


## Jumps to the end of the band, for a player who is already aiming.
func cut_short() -> void:
	_t = maxf(_t, HOLD - 0.12)


func _process(delta: float) -> void:
	_t += delta
	if _t >= 0.0 and not _sounded:
		_sounded = true
		Sound.play("ab_power", 1.0)
		Sound.play("reward_big", 0.8)
		Haptics.ability()
	if _t >= HOLD + (0.0 if _still else FLIGHT) and not _landed:
		_landed = true
		arrived.emit()
	if _t >= HOLD + FLIGHT + 0.1:
		queue_free()
	queue_redraw()


func _draw() -> void:
	if _t < 0.0:
		return
	var shown: float = clampf(_t / 0.2, 0.0, 1.0) * clampf((HOLD - _t) / 0.15, 0.0, 1.0)
	if shown > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.04, 0.5 * shown))
		if not _still and _t < 0.16:
			draw_rect(Rect2(Vector2.ZERO, size), Color(_col.lightened(0.5), 0.4 * (1.0 - _t / 0.16)))
		_draw_band(shown)
		_draw_words(shown)
	if not _still and _t > HOLD - 0.05:
		_draw_flight(clampf((_t - HOLD + 0.05) / (FLIGHT + 0.05), 0.0, 1.0))


## Opens from its middle line, unless motion is reduced.
func _draw_band(shown: float) -> void:
	var half: float = BAND / 2.0 * (1.0 if _still else ease(shown, 0.4))
	var a: float = shown if _still else 1.0
	var lean: float = SLANT / 2.0
	var top := [Vector2(0, band_y - half + lean), Vector2(size.x, band_y - half - lean)]
	var low := [Vector2(size.x, band_y + half - lean), Vector2(0, band_y + half + lean)]
	draw_polygon(PackedVector2Array([top[0], top[1], low[0], low[1]]),
		PackedColorArray([Color(_col.darkened(0.25), a), Color(_col.darkened(0.7), a), Color(_col.darkened(0.8), a), Color(_col.darkened(0.45), a)]))
	for s: Vector3 in _streaks:
		var x: float = (fposmod(s.x + (0.0 if _still else _t * 1.6 * s.z), 1.0) * 1.4 - 0.2) * size.x
		var y: float = band_y + (s.y - 0.5) * 1.8 * half + lean - SLANT * x / size.x
		var long: float = 260.0 * s.z
		draw_line(Vector2(x, y), Vector2(x + long, y - SLANT * long / size.x), Color(1, 1, 1, 0.16 * a), 5.0)
	_draw_edge(top, a)
	_draw_fighter(shown)
	_draw_edge(low, a)


func _draw_edge(ends: Array, a: float) -> void:
	draw_line(ends[0], ends[1], Color(0, 0, 0, 0.8 * a), 20.0)
	draw_line(ends[0], ends[1], Color(UiKit.ACCENT, a), 10.0)


## Head and chest, bigger than the band, cut off at its lower edge.
func _draw_fighter(shown: float) -> void:
	var full: Vector2 = _pose.get_size()
	var part := Rect2(0, 0, full.x, full.y * 0.6)
	var h: float = BAND * 1.75
	var w: float = h * part.size.x / part.size.y
	var k: float = 1.0 if _still else 1.0 - pow(1.0 - clampf(_t / 0.3, 0.0, 1.0), 3.0)
	var x: float = lerpf(-w, size.x * 0.27 - w / 2.0, k) + (0.0 if _still else _t * 26.0)
	var foot: float = BAND / 2.0
	draw_set_transform(Vector2(0, band_y + SLANT / 2.0), -SLANT / size.x)
	var glow := Vector2(h, h) * 0.75
	draw_texture_rect(_soft, Rect2(Vector2(x + w / 2.0, foot - h * 0.55) - glow, glow * 2.0), false, Color(_col.lightened(0.2), 0.7 * shown))
	draw_texture_rect_region(_pose, Rect2(x, foot - h, w, h), part, Color(1, 1, 1, shown))
	draw_set_transform(Vector2.ZERO)


func _draw_words(shown: float) -> void:
	var font: Font = UiKit.font()
	var k: float = 1.0 if _still else clampf((_t - 0.12) / 0.2, 0.0, 1.0)
	if k <= 0.0:
		return
	var grow: float = lerpf(1.9, 1.0, ease(k, 0.3))
	draw_set_transform(Vector2(size.x * 0.655, band_y - SLANT * 0.155), -SLANT / size.x, Vector2(grow, grow))
	var wide: float = size.x * 0.57
	var hero: String = CharacterRoster.display_name(_id).to_upper()
	var a: float = shown * k
	for line: Array in [[hero, 60, -50.0, Color.WHITE], ["FULLY CHARGED!", 124, 58.0, UiKit.ACCENT]]:
		var at := Vector2(-wide / 2.0, line[2])
		var px: int = UiKit.fit_size(line[0], line[1], wide)
		draw_string_outline(font, at, line[0], HORIZONTAL_ALIGNMENT_CENTER, wide, px, px / 4, Color(0, 0, 0, a))
		draw_string(font, at, line[0], HORIZONTAL_ALIGNMENT_CENTER, wide, px, Color(line[3], a))
	draw_set_transform(Vector2.ZERO)


## A comet from the band to the button.
func _draw_flight(k: float) -> void:
	var from := Vector2(size.x * 0.6, band_y)
	var bend := Vector2((from.x + button_at.x) / 2.0, minf(from.y, button_at.y) - 260.0)
	for i: int in 14:
		var j: float = clampf(ease(k, 1.8) - i * 0.022, 0.0, 1.0)
		var at: Vector2 = from.lerp(bend, j).lerp(bend.lerp(button_at, j), j)
		var r: float = 120.0 - i * 7.0
		draw_texture_rect(_soft, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(_col.lightened(0.45 if i < 3 else 0.1), 0.85 - i * 0.055))
