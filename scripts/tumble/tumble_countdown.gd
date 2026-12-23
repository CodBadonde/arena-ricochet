class_name TumbleCountdown
extends Control
## 3, 2, 1, GO! before a go of Token Tumble (D-079). The hall goes dark, each
## count lights it up a little more, and GO! gives the player the launcher. It
## only draws and keeps time: `beat` and `go` tell the screen what to do.
## Never blocks touches. With reduced motion the numbers only fade.

## A number has landed: 3, 2 or 1.
signal beat(number: int)
signal go

const LEAD: float = 0.5  # the hall goes dark and the wall draws back
const BEAT: float = 0.78
const GO_STAY: float = 0.75
const DARK: float = 0.72
const RAYS: int = 18
const COLORS: Array[Color] = [Color("ff4a3a"), Color("ff8f2e"), Color("ffd23e")]
const GO_COLOR := Color("6bff7c")

## Where the numbers land.
var middle := Vector2(1100, 540)

var _t: float = 0.0
var _step: int = -1  # 0 to 2 for the numbers, 3 for GO!
var _dark: float = 0.0
var _still: bool
var _soft: Texture2D


func _init() -> void:
	_still = GameSettings.reduced_motion
	_soft = HeroStage._radial_texture()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(self)


func _process(delta: float) -> void:
	_t += minf(delta, 0.05)  # a slow first frame doesn't swallow a number
	var step: int = -1 if _t < LEAD else mini(3, int((_t - LEAD) / BEAT))
	if step != _step:
		_step = step
		if step < 3:
			beat.emit(3 - step)
		else:
			go.emit()
	_dark = move_toward(_dark, DARK * (1.0 - maxi(_step, 0) / 3.0), delta * 4.0)
	if _t > LEAD + BEAT * 3.0 + GO_STAY:
		queue_free()
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.01, 0.01, 0.03, _dark))
	if _step < 0:
		return
	var last: bool = _step == 3
	var since: float = _t - LEAD - BEAT * _step
	var stay: float = GO_STAY if last else BEAT
	var col: Color = GO_COLOR if last else COLORS[_step]
	var gone: float = clampf((since - stay + 0.2) / 0.2, 0.0, 1.0)
	var a: float = clampf(since / 0.08, 0.0, 1.0) * (1.0 - gone)
	var big: float = 1.35 if last else 1.0
	_draw_light(col, since, a, big)
	var grow: float = 1.0
	if not _still:  # slams down, then flies past you
		grow = lerpf(3.4, 1.0, ease(clampf(since / 0.16, 0.0, 1.0), 0.5)) + 0.05 * sin(minf(since / 0.4, 1.0) * PI) + gone * (1.6 if last else 0.5)
	var font: Font = UiKit.font()
	var text: String = "GO!" if last else str(3 - _step)
	var px: int = 420 if last else 460
	var wide: float = 1400.0
	var at := Vector2(-wide / 2.0, px * 0.35)
	draw_set_transform(middle, 0.0, Vector2(grow, grow))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, 72, Color(0, 0, 0, a))
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, 30, Color(col, a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, wide, px, Color(col.lightened(0.75), a))
	draw_set_transform(Vector2.ZERO)


## A glow, turning rays and shockwaves behind the number.
func _draw_light(col: Color, since: float, a: float, big: float) -> void:
	var glow := Vector2(620, 620) * big
	draw_texture_rect(_soft, Rect2(middle - glow, glow * 2.0), false, Color(col, 0.55 * a))
	if _still:
		return
	for i: int in RAYS:
		var angle: float = TAU * i / RAYS + _t * 0.35
		var far: float = (760.0 if i % 2 == 0 else 560.0) * big
		draw_polygon(PackedVector2Array([middle, middle + Vector2.from_angle(angle - 0.07) * far, middle + Vector2.from_angle(angle + 0.07) * far]),
			PackedColorArray([Color(col, 0.5 * a), Color(col, 0.0), Color(col, 0.0)]))
	for i: int in 2:
		var k: float = clampf((since - 0.12 - i * 0.09) / 0.5, 0.0, 1.0)
		if k > 0.0 and k < 1.0:
			draw_arc(middle, (180.0 + 900.0 * ease(k, 0.4)) * big, 0.0, TAU, 96, Color(col.lightened(0.4), 0.8 * (1.0 - k)), 26.0 * (1.0 - k) + 2.0, true)
	if since < 0.3 and since > 0.12:
		draw_rect(Rect2(Vector2.ZERO, size), Color(col.lightened(0.6), 0.22 * (0.3 - since) / 0.18))
