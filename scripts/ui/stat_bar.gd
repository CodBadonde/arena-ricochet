class_name StatBar
extends Control
## One row of a character stat card: name on the left, five segments that fill
## up (animated) to the value.

const SEGMENTS: int = 5

var title: String = ""
var color: Color = UiKit.ACCENT
var _shown: float = 0.0
var _target: float = 0.0


func _init(p_title: String = "") -> void:
	title = p_title
	custom_minimum_size = Vector2(0, 44)


func set_value(value: int, p_color: Color) -> void:
	_target = clampf(float(value), 0.0, SEGMENTS)
	color = p_color
	_shown = 0.0


func _process(delta: float) -> void:
	if not is_equal_approx(_shown, _target):
		_shown = move_toward(_shown, _target, delta * 12.0)
		queue_redraw()


func _draw() -> void:
	var font: Font = UiKit.font()
	draw_string(font, Vector2(0, size.y * 0.5 + 9), title, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, UiKit.TEXT_DIM)
	var x0: float = 200.0
	var gap: float = 8.0
	var w: float = (size.x - x0 - gap * (SEGMENTS - 1)) / SEGMENTS
	var h: float = 22.0
	var y: float = (size.y - h) / 2.0
	for i: int in SEGMENTS:
		var r := Rect2(x0 + i * (w + gap), y, w, h)
		draw_rect(r, Color(UiKit.PANEL_LIGHT, 1.0))
		var fill: float = clampf(_shown - i, 0.0, 1.0)
		if fill > 0.0:
			draw_rect(Rect2(r.position, Vector2(r.size.x * fill, r.size.y)), color)
			draw_rect(Rect2(r.position, Vector2(r.size.x * fill, 5.0)), Color(1, 1, 1, 0.35))
