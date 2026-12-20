class_name AimView
extends Node2D
## Draws the drag band, trajectory dots, first-bounce preview and power ring
## while the player is aiming. Pure presentation.

var world: SimWorld
var body: SimBody
var accent: Color = Color.WHITE

var active: bool = false
var touch_start: Vector2 = Vector2.ZERO
var touch_now: Vector2 = Vector2.ZERO
var dir: Vector2 = Vector2.ZERO
var power: float = 0.0
var can_fire: bool = false
var cancelled: bool = false

var _font: Font


func _ready() -> void:
	_font = UiKit.font()
	z_index = 4


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if not active or body == null or not body.alive:
		return
	var t: SimTuning = world.tuning
	# Drag band from where the finger went down
	draw_line(touch_start, touch_now, Color(1, 1, 1, 0.25), 4.0, true)
	draw_circle(touch_start, 14.0, Color(1, 1, 1, 0.25))
	draw_circle(touch_now, 22.0, Color(1, 1, 1, 0.18))

	var origin: Vector2 = body.position
	if cancelled:
		draw_arc(origin, body.radius + 26.0, 0.0, TAU, 48, Color(1, 1, 1, 0.3), 3.0, true)
		_draw_label(origin + Vector2(0, body.radius + 62.0), "CANCEL", Color(1, 1, 1, 0.6))
		return

	var col: Color = accent.lerp(UiKit.DANGER, power * 0.6) if can_fire else Color(0.6, 0.65, 0.75, 0.7)
	var speed: float = t.launch_speed_for_power(power)
	var length: float = maxf(80.0, t.travel_distance(speed) * t.preview_length)

	var points: Array[Vector2] = []
	var hit: Dictionary = world.cast_circle(origin, dir, length, body.radius, body)
	_dot_path(origin, hit["point"], col, 1.0, points)
	if hit["hit"] and t.bounce_preview:
		var n: Vector2 = hit["normal"]
		var reflected: Vector2 = dir.bounce(n).normalized() if n != Vector2.ZERO else dir
		var remaining: float = (length - float(hit["distance"])) * 0.6
		if remaining > 30.0:
			var start: Vector2 = hit["point"]
			var hit2: Dictionary = world.cast_circle(start + reflected * 2.0, reflected, remaining, body.radius, body)
			_dot_path(start, hit2["point"], Color(col, 0.5), 0.7, points)
		draw_arc(hit["point"], body.radius, 0.0, TAU, 40, Color(col, 0.55), 3.0, true)
		var target: SimBody = hit["body"]
		if target != null:
			draw_arc(target.position, target.radius + 10.0, 0.0, TAU, 40, Color(UiKit.DANGER, 0.8), 5.0, true)

	# Arrow head
	var tip: Vector2 = origin + dir * (body.radius + 40.0 + 50.0 * power)
	var side: Vector2 = dir.orthogonal()
	draw_colored_polygon(PackedVector2Array([
		tip + dir * 26.0, tip + side * 18.0, tip - side * 18.0,
	]), col)

	# Power ring
	draw_arc(origin, body.radius + 22.0, 0.0, TAU, 56, Color(0, 0, 0, 0.45), 10.0, true)
	draw_arc(origin, body.radius + 22.0, -PI / 2.0, -PI / 2.0 + TAU * power, 56, col, 10.0, true)
	var text: String = "%d%%" % roundi(power * 100.0) if can_fire else "WAIT"
	_draw_label(origin + Vector2(0, body.radius + 66.0), text, col)


func _dot_path(a: Vector2, b: Vector2, col: Color, size_mult: float, _acc: Array[Vector2]) -> void:
	var d: float = a.distance_to(b)
	if d < 1.0:
		return
	var step: float = 30.0
	var n: int = int(d / step)
	for i: int in range(1, n + 1):
		var p: Vector2 = a.lerp(b, float(i) * step / d)
		var fade: float = 1.0 - float(i) / float(n + 2) * 0.6
		draw_circle(p, 7.0 * size_mult * fade, Color(col, col.a * fade))


func _draw_label(pos: Vector2, text: String, col: Color) -> void:
	var size: int = 30
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos - Vector2(w / 2.0, 0)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.85))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
