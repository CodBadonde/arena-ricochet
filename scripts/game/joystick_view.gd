class_name JoystickView
extends Node2D
## Floating aim joystick, drawn in screen space. It appears wherever the finger
## touches; the knob follows the finger up to the joystick radius. Pulling the
## knob away from the centre aims the launch the opposite way (slingshot), and
## the distance sets power. Input handling lives in Match; this only draws.

var accent: Color = Color.WHITE
var centre: Vector2 = Vector2.ZERO
var finger: Vector2 = Vector2.ZERO
var radius: float = 190.0
var dead_zone: float = 28.0
var power: float = 0.0
var cancelled: bool = true
var can_fire: bool = false

var _alpha: float = 0.0
var _active: bool = false
var _font: Font


func _ready() -> void:
	_font = UiKit.font()


func show_at(pos: Vector2) -> void:
	centre = pos
	finger = pos
	_active = true


func move_to(pos: Vector2) -> void:
	finger = pos


func hide_stick() -> void:
	_active = false


func _process(delta: float) -> void:
	_alpha = move_toward(_alpha, 1.0 if _active else 0.0, delta * (12.0 if _active else 6.0))
	if _alpha > 0.0:
		queue_redraw()
	visible = _alpha > 0.0


func _draw() -> void:
	var a: float = _alpha
	var offset: Vector2 = finger - centre
	if offset.length() > radius:
		offset = offset.normalized() * radius
	var knob: Vector2 = centre + offset
	var col: Color = accent.lerp(UiKit.DANGER, power * 0.6) if can_fire else Color(0.65, 0.7, 0.8)
	if cancelled:
		col = Color(1, 1, 1)

	# Base
	draw_circle(centre, radius, Color(0.03, 0.05, 0.09, 0.42 * a))
	draw_arc(centre, radius, 0.0, TAU, 72, Color(1, 1, 1, 0.35 * a), 4.0, true)
	draw_arc(centre, dead_zone, 0.0, TAU, 32, Color(1, 1, 1, 0.25 * a), 2.0, true)
	# Power arc around the base
	if not cancelled:
		var start: float = offset.angle() + PI - PI * power
		draw_arc(centre, radius + 12.0, start, start + TAU * power, 64, Color(col, 0.9 * a), 10.0, true)
		# Launch direction arrow from the centre (opposite the pull)
		var dir: Vector2 = -offset.normalized()
		var tip: Vector2 = centre + dir * (dead_zone + 30.0 + 50.0 * power)
		draw_line(centre, tip, Color(col, 0.85 * a), 6.0, true)
		var side: Vector2 = dir.orthogonal()
		draw_colored_polygon(PackedVector2Array([tip + dir * 22.0, tip + side * 15.0, tip - side * 15.0]), Color(col, 0.85 * a))
	# Band from centre to knob
	draw_line(centre, knob, Color(1, 1, 1, 0.25 * a), 10.0, true)
	# Knob
	draw_circle(knob, 54.0, Color(col, 0.35 * a))
	draw_circle(knob, 44.0, Color(col, 0.85 * a))
	draw_arc(knob, 44.0, 0.0, TAU, 40, Color(1, 1, 1, 0.9 * a), 3.0, true)
	var text: String = "CANCEL" if cancelled else ("%d%%" % roundi(power * 100.0) if can_fire else "WAIT")
	var size: int = 30
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := centre + Vector2(-w / 2.0, radius + 56.0)
	if p.y > get_viewport_rect().size.y - 10.0:
		p.y = centre.y - radius - 30.0
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.85 * a))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(col, a))
