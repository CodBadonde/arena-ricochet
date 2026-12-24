class_name AimView
extends Node2D
## Draws the drag band, trajectory dots, first-bounce preview and power ring
## while the player is aiming. Pure presentation.

## Inside an enemy Spore cloud: hide the aim line.
var blind: bool = false
var world: SimWorld
var body: SimBody
var accent: Color = Color.WHITE

var active: bool = false
var dir: Vector2 = Vector2.ZERO
var power: float = 0.0
var can_fire: bool = false
var cancelled: bool = false

var _font: Font
var _drawn: bool = false


func _ready() -> void:
	material = Brush.material()
	_font = UiKit.font()
	z_index = 4


func _process(_delta: float) -> void:
	if active or _drawn:
		queue_redraw()
	_drawn = active


func _draw() -> void:
	if not active or body == null or not body.alive:
		return
	var t: SimTuning = world.tuning
	var origin: Vector2 = body.position
	if cancelled:
		Brush.ring(self, origin, body.radius + 26.0, Color(1, 1, 1, 0.3), 3.0)
		return

	var col: Color = accent.lerp(UiKit.DANGER, power * 0.6) if can_fire else Color(0.6, 0.65, 0.75, 0.7)
	var speed: float = world.launch_speed(body, power)
	var length: float = maxf(80.0, t.travel_distance(speed, world.layout.floor_grip) * t.preview_length)

	# Inside Spore's cloud the aim line is hidden: only the arrow and power ring show
	var points: Array[Vector2] = []
	if blind:
		length = 0.0
	var hit: Dictionary = world.cast_circle(origin, dir, length, body.radius, body)
	_draw_sweep(origin, hit, col, 1.0, points)
	var smash: bool = false
	if hit.has("break"):
		var arrive: float = t.speed_after(speed, float(hit["distance"]), world.layout.floor_grip)
		smash = world.traps.would_smash(int(hit["break"]), -arrive * dir.dot(hit["normal"]))
	if smash:  # goes through instead of bouncing: mark what will break
		var c: Vector2 = world.layout.traps[int(hit["break"])]["c"]
		for i: int in 8:
			var ray := Vector2.from_angle(TAU * (i + 0.5) / 8.0)
			Brush.line(self, c + ray * 78.0, c + ray * 104.0, Color(0, 0, 0, 0.5), 12.0)
			Brush.line(self, c + ray * 78.0, c + ray * 104.0, UiKit.ACCENT, 7.0)
	elif hit["hit"] and t.bounce_preview:
		var n: Vector2 = hit["normal"]
		var reflected: Vector2 = dir.bounce(n).normalized() if n != Vector2.ZERO else dir
		var remaining: float = (length - float(hit["distance"])) * 0.6
		if remaining > 30.0:
			var start: Vector2 = hit["point"]
			var hit2: Dictionary = world.cast_circle(start + reflected * 2.0, reflected, remaining, body.radius, body, true, not hit.has("via"))
			_draw_sweep(start, hit2, Color(col, 0.8), 0.8, points)
		Brush.ring(self, hit["point"], body.radius, Color(0, 0, 0, 0.4), 7.0)
		Brush.ring(self, hit["point"], body.radius, Color(col.lightened(0.45), 0.85), 3.5)
		var target: SimBody = hit["body"]
		if target != null:
			Brush.ring(self, target.position, target.radius + 10.0, Color(UiKit.DANGER, 0.8), 5.0)

	# Arrow head
	var tip: Vector2 = origin + dir * (body.radius + 40.0 + 50.0 * power)
	var side: Vector2 = dir.orthogonal()
	Brush.triangle(self, tip + dir * 38.0, tip + side * 28.0 - dir * 5.0, tip - side * 28.0 - dir * 5.0, Color(0, 0, 0, 0.6))
	Brush.triangle(self, tip + dir * 30.0, tip + side * 21.0, tip - side * 21.0, col.lightened(0.35))

	# Power ring
	Brush.ring(self, origin, body.radius + 22.0, Color(0, 0, 0, 0.45), 10.0)
	Brush.arc(self, origin, body.radius + 22.0, -PI / 2.0, -PI / 2.0 + TAU * power, col, 10.0)
	var text: String = "%d%%" % roundi(power * 100.0) if can_fire else "WAIT"
	_draw_label(origin + Vector2(0, body.radius + 66.0), text, col)


## Dots along a cast, in two parts if it goes through a vortex.
func _draw_sweep(from: Vector2, cast: Dictionary, col: Color, size_mult: float, acc: Array[Vector2]) -> void:
	if not cast.has("via"):
		_dot_path(from, cast["point"], col, size_mult, acc)
		return
	var via: Array[Vector2] = cast["via"]
	_dot_path(from, via[0], col, size_mult, acc)
	Brush.ring(self, via[1], body.radius, Color(col.lightened(0.45), 0.7), 3.5)
	_dot_path(via[1], cast["point"], col, size_mult, acc)


func _dot_path(a: Vector2, b: Vector2, col: Color, size_mult: float, _acc: Array[Vector2]) -> void:
	var d: float = a.distance_to(b)
	if d < 1.0:
		return
	var step: float = 30.0
	var n: int = int(d / step)
	# Dark edge, bright dot (D-040): reads on every floor and for every fighter
	# colour, dark or pale. A faint line underneath joins the dots up.
	Brush.line(self, a, b, Color(0, 0, 0, 0.22 * col.a), 9.0 * size_mult)
	Brush.line(self, a, b, Color(1, 1, 1, 0.22 * col.a), 4.0 * size_mult)
	for i: int in range(1, n + 1):
		var p: Vector2 = a.lerp(b, float(i) * step / d)
		var fade: float = 1.0 - float(i) / float(n + 2) * 0.45
		var r: float = 9.0 * size_mult * fade
		Brush.disc(self, p, r + 3.0, Color(0, 0, 0, 0.6 * col.a * fade))
		Brush.disc(self, p, r, Color(col.lightened(0.45), minf(1.0, col.a * (fade + 0.25))))


func _draw_label(pos: Vector2, text: String, col: Color) -> void:
	var size: int = 30
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := pos - Vector2(w / 2.0, 0)
	draw_string_outline(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0, 0, 0, 0.85))
	draw_string(_font, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
