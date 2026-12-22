class_name SweepButton
extends Control
## The hold-to-sweep button (D-046), above the ability button for the same thumb.
## Like curling: hold it while your token slides and it keeps its speed, so it
## goes further and hits harder. Drawn only: Match handles the touch, so it works
## while the other thumb is lining up the next shot.

const ICE := Color(0.55, 0.92, 1.0)

var world: SimWorld
var body: SimBody
var held: bool = false

var _font: Font
var _time: float = 0.0


func _ready() -> void:
	_font = UiKit.font()
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_time += delta * (3.0 if body != null and body.sweeping else 1.0)
	visible = body != null and body.alive and world.tuning.sweep_time > 0.0
	queue_redraw()


## True if a touch at `screen_pos` hits the button.
func hit(screen_pos: Vector2) -> bool:
	return visible and get_global_rect().grow(14.0).has_point(screen_pos)


## True while holding the button would do something right now.
func is_useful() -> bool:
	return body != null and body.own_flight and body.sweep_left > 0.0 and not body.at_rest


func _draw() -> void:
	if body == null:
		return
	var c := Vector2(size.x / 2.0, size.x / 2.0)
	var r: float = size.x / 2.0 - 12.0
	if held:
		r *= 0.93
	var useful: bool = is_useful()
	var lit: bool = useful or held
	draw_circle(c, r + 8.0, Color(0, 0, 0, 0.55))
	draw_circle(c, r, Color(0.10, 0.34, 0.46, 0.95) if lit else Color(0.13, 0.16, 0.22, 0.85))
	# The ring is what's left of this launch's sweep
	draw_arc(c, r + 2.0, 0.0, TAU, 64, Color(1, 1, 1, 0.15), 10.0, true)
	var left: float = 1.0
	if not body.at_rest:
		left = clampf(body.sweep_left / maxf(0.01, world.tuning.sweep_time), 0.0, 1.0) if body.own_flight else 0.0
	if left > 0.0:
		draw_arc(c, r + 2.0, -PI / 2.0, -PI / 2.0 + TAU * left, 64, Color(ICE, 1.0 if lit else 0.4), 10.0, true)
	if useful and not held:
		var pulse: float = 0.5 + 0.5 * sin(_time * 9.0)
		draw_arc(c, r + 13.0 + pulse * 7.0, 0.0, TAU, 64, Color(ICE, 0.4 + 0.5 * pulse), 5.0, true)
	var swing: float = sin(_time * 7.0) * 0.35 if body.sweeping else 0.0
	draw_broom(self, c + Vector2(0, -r * 0.12), r * 1.05, 0.5 + swing, Color.WHITE if lit else Color(1, 1, 1, 0.55))
	_text(Vector2(c.x, c.y + r * 0.72), "HOLD", 26, Color.WHITE if lit else UiKit.TEXT_DIM)
	_text(Vector2(c.x, size.y - 6.0), "SWEEP", 22, ICE)


## A broom centred on `at`: handle, collar and bristles. Shared with TokenView.
static func draw_broom(on: CanvasItem, at: Vector2, length: float, angle: float, tint: Color) -> void:
	var down: Vector2 = Vector2.DOWN.rotated(angle)
	var side: Vector2 = down.orthogonal()
	var top: Vector2 = at - down * length * 0.55
	var neck: Vector2 = at + down * length * 0.12
	var tip: Vector2 = at + down * length * 0.48
	on.draw_line(top, neck, Color(0.05, 0.05, 0.08, tint.a), length * 0.15, true)
	on.draw_line(top, neck, Color(0.86, 0.58, 0.3, tint.a) * Color(tint.r, tint.g, tint.b), length * 0.085, true)
	var bristles := PackedVector2Array([neck - side * length * 0.13, neck + side * length * 0.13,
		tip + side * length * 0.27, tip - side * length * 0.27])
	on.draw_colored_polygon(bristles, Color(1.0, 0.82, 0.36, tint.a) * Color(tint.r, tint.g, tint.b))
	for i: int in 4:
		var k: float = (i / 3.0 - 0.5) * 2.0
		on.draw_line(neck + side * length * 0.1 * k, tip + side * length * 0.22 * k, Color(0.55, 0.35, 0.1, tint.a * 0.7), 2.0, true)
	on.draw_line(neck - side * length * 0.15, neck + side * length * 0.15, Color(0.85, 0.2, 0.2, tint.a), length * 0.08, true)
	bristles.append(bristles[0])
	on.draw_polyline(bristles, Color(0.05, 0.05, 0.08, tint.a), 2.5, true)


func _text(center: Vector2, text: String, px: int, col: Color) -> void:
	var w: float = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var pos := Vector2(center.x - w / 2.0, center.y)
	draw_string_outline(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0, 0, 0, 0.9))
	draw_string(_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
