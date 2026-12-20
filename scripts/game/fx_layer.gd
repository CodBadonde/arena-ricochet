class_name FxLayer
extends Node2D
## One-shot visual effects: sparks, shock rings, floating damage numbers,
## elimination bursts. Pure presentation, driven by simulation signals.

var _rings: Array[Dictionary] = []
var _font: Font
var _spark_tex: Texture2D


func _ready() -> void:
	_font = UiKit.font()
	z_index = 6
	_spark_tex = _make_dot_texture(16)


func _process(delta: float) -> void:
	for ring: Dictionary in _rings:
		ring["t"] += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["t"] < r["life"])
	queue_redraw()


func _draw() -> void:
	for ring: Dictionary in _rings:
		var k: float = ring["t"] / ring["life"]
		var radius: float = lerpf(ring["r0"], ring["r1"], 1.0 - pow(1.0 - k, 3.0))
		var col: Color = ring["color"]
		col.a *= 1.0 - k
		draw_arc(ring["pos"], radius, 0.0, TAU, 64, col, ring["width"] * (1.0 - k * 0.7), true)


func sparks(pos: Vector2, color_a: Color, color_b: Color, strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _spark_tex
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = int(8 + 40 * s)
	p.lifetime = 0.35 + 0.35 * s
	p.spread = 180.0
	p.initial_velocity_min = 250.0 + 300.0 * s
	p.initial_velocity_max = 550.0 + 900.0 * s
	p.damping_min = 600.0
	p.damping_max = 1100.0
	p.scale_amount_min = 0.4
	p.scale_amount_max = 1.2 + s
	var grad := Gradient.new()
	grad.set_color(0, Color(1.0, 1.0, 0.9))
	grad.set_color(1, Color(color_a.lerp(color_b, 0.5), 0.0))
	p.color_ramp = grad
	var curve := Curve.new()
	curve.add_point(Vector2(0, 1))
	curve.add_point(Vector2(1, 0.1))
	p.scale_amount_curve = curve
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	ring(pos, Color(1, 1, 1, 0.8), 10.0, 60.0 + 120.0 * s, 0.3, 4.0 + 6.0 * s)


func dust(pos: Vector2, strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	if s < 0.08:
		return
	ring(pos, Color(0.8, 0.9, 1.0, 0.5 * s + 0.2), 6.0, 30.0 + 50.0 * s, 0.25, 3.0)


func ring(pos: Vector2, color: Color, r0: float, r1: float, life: float, width: float) -> void:
	_rings.append({"pos": pos, "color": color, "r0": r0, "r1": r1, "life": life, "t": 0.0, "width": width})


func damage_number(pos: Vector2, amount: float, color: Color) -> void:
	if amount < 0.5:
		return
	var l := Label.new()
	l.text = str(roundi(amount))
	var size: int = int(clampf(30.0 + amount * 1.6, 30.0, 96.0))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	l.add_theme_constant_override("outline_size", 10)
	l.position = pos - Vector2(size * 0.6, size)
	l.pivot_offset = Vector2(size * 0.6, size * 0.6)
	l.scale = Vector2(0.4, 0.4)
	add_child(l)
	var drift := Vector2(randf_range(-40, 40), -110.0 - amount)
	var tw: Tween = l.create_tween()
	tw.set_parallel(true)
	tw.tween_property(l, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "position", l.position + drift, 0.9).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.35).set_delay(0.6)
	tw.chain().tween_callback(l.queue_free)


func elimination(pos: Vector2, color: Color) -> void:
	sparks(pos, color, Color.WHITE, 1.0)
	ring(pos, color, 20.0, 320.0, 0.7, 18.0)
	ring(pos, Color.WHITE, 10.0, 200.0, 0.45, 10.0)
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _spark_tex
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = 60
	p.lifetime = 1.0
	p.spread = 180.0
	p.initial_velocity_min = 200.0
	p.initial_velocity_max = 700.0
	p.damping_min = 300.0
	p.damping_max = 600.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.5
	p.color = color
	var grad := Gradient.new()
	grad.set_color(0, color.lightened(0.4))
	grad.set_color(1, Color(color, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func _make_dot_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
