class_name FxLayer
extends Node2D
## One-shot visual effects: sparks, shock rings, floating damage numbers,
## elimination bursts. Pure presentation, driven by simulation signals.

## Below 1 in slow motion (set by Match): sparks and rings hang in the air.
var speed: float = 1.0:
	set(value):
		if is_equal_approx(speed, value):
			return
		speed = value
		for child: Node in get_children():
			if child is CPUParticles2D:
				(child as CPUParticles2D).speed_scale = speed
		_tweens = _tweens.filter(func(tw: Tween) -> bool: return tw.is_valid())
		for tw: Tween in _tweens:
			tw.set_speed_scale(maxf(speed, 0.01))

var _drawn: bool = false
var _tweens: Array[Tween] = []
var _rings: Array[Dictionary] = []
var _flashes: Array[Dictionary] = []
var _bolts: Array[Dictionary] = []
var _font: Font
var _spark_tex: Texture2D
var _shard_tex: Texture2D


func _ready() -> void:
	material = Brush.material()
	_font = UiKit.font()
	z_index = 6
	_spark_tex = _make_dot_texture(16)
	_shard_tex = _make_shard_texture()
	child_entered_tree.connect(func(child: Node) -> void:
		if child is CPUParticles2D:
			(child as CPUParticles2D).speed_scale = speed)


func _process(delta: float) -> void:
	var busy: bool = not (_rings.is_empty() and _flashes.is_empty() and _bolts.is_empty())
	if not busy and not _drawn:
		return
	_drawn = busy
	var real: float = delta
	delta *= speed
	for ring: Dictionary in _rings:
		ring["t"] += delta
	_rings = _rings.filter(func(r: Dictionary) -> bool: return r["t"] < r["life"])
	for f: Dictionary in _flashes:
		f["t"] += maxf(delta, real * 0.5)  # white light would hide a slow-motion hit
	_flashes = _flashes.filter(func(f: Dictionary) -> bool: return f["t"] < f["life"])
	for b: Dictionary in _bolts:
		b["t"] += delta
	_bolts = _bolts.filter(func(b: Dictionary) -> bool: return b["t"] < b["life"])
	queue_redraw()


func _draw() -> void:
	for ring: Dictionary in _rings:
		var k: float = ring["t"] / ring["life"]
		var radius: float = lerpf(ring["r0"], ring["r1"], 1.0 - pow(1.0 - k, 3.0))
		var col: Color = ring["color"]
		col.a *= 1.0 - k
		Brush.ring(self, ring["pos"], radius, col, ring["width"] * (1.0 - k * 0.7))
	for b: Dictionary in _bolts:
		var fade: float = 1.0 - b["t"] / b["life"]
		draw_polyline(b["pts"], Color(b["color"], fade), 10.0 * fade + 2.0, true)
		draw_polyline(b["pts"], Color(1, 1, 1, fade), 3.0, true)
	# Impact flashes: a hot white core and a star of streaks that snap outwards
	for f: Dictionary in _flashes:
		var k: float = f["t"] / f["life"]
		var a: float = 1.0 - k
		var r: float = f["r"] * (0.6 + 0.6 * k)
		Brush.disc(self, f["pos"], r * (1.0 - k * 0.5), Color(1, 1, 0.9, 0.85 * a * a))
		var rays: int = f["rays"]
		for i: int in rays:
			var ang: float = f["rot"] + TAU * i / rays
			var dir := Vector2.from_angle(ang)
			var inner: float = r * (0.8 + 1.2 * k)
			var outer: float = inner + f["r"] * (1.6 - k) * (0.7 + 0.5 * float(i % 2))
			Brush.line(self, f["pos"] + dir * inner, f["pos"] + dir * outer, Color(f["color"], a), maxf(2.0, 9.0 * a))


## Jagged electric arc between two points (Volt's chain, Magnet's pull).
func lightning(from: Vector2, to: Vector2, color: Color = Color(1.0, 0.95, 0.45)) -> void:
	var pts := PackedVector2Array()
	var steps: int = 9
	var side: Vector2 = (to - from).orthogonal().normalized()
	for i: int in steps + 1:
		var k: float = float(i) / steps
		var jitter: float = 0.0 if i == 0 or i == steps else randf_range(-28.0, 28.0)
		pts.append(from.lerp(to, k) + side * jitter)
	_bolts.append({"pts": pts, "color": color, "life": 0.3, "t": 0.0})


func sparks(pos: Vector2, color_a: Color, color_b: Color, strength: float) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _spark_tex
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = Graphics.sparks(int(8 + 40 * s))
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
	flash(pos, 26.0 + 50.0 * s, color_a.lerp(color_b, 0.5).lightened(0.3), 0.12 + 0.12 * s)
	if s > 0.3:
		shards(pos, color_a, color_b, s)


## A bright burst at an impact point.
func flash(pos: Vector2, radius: float, color: Color, life: float, rays: int = 8) -> void:
	_flashes.append({"pos": pos, "r": radius, "color": color, "life": life, "t": 0.0,
		"rays": rays, "rot": randf() * TAU})


## Clears the rings and light of the hit itself, so the finale's own can be read.
func clear_rings() -> void:
	_rings.clear()
	_flashes.clear()


## A big hit (D-068): a wide starburst, two shock rings, and sparks thrown out both
## sides of the contact point. `n` points from one fighter to the other.
func smash(pos: Vector2, n: Vector2, color_a: Color, color_b: Color, crushing: bool) -> void:
	var big: float = 1.0 if crushing else 0.65
	flash(pos, 60.0 + 60.0 * big, Color(1.0, 0.85, 0.45), 0.28 + 0.1 * big, 14)
	ring(pos, Color(1, 1, 1, 0.95), 20.0, 170.0 + 170.0 * big, 0.38, 12.0 + 10.0 * big)
	ring(pos, Color(1.0, 0.7, 0.25, 0.9), 10.0, 110.0 + 130.0 * big, 0.55, 8.0 + 8.0 * big)
	for side: float in [-1.0, 1.0]:
		var p := CPUParticles2D.new()
		p.position = pos
		p.texture = _shard_tex
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = Graphics.sparks(int(10 + 14 * big))
		p.lifetime = 0.5 + 0.2 * big
		p.direction = n.orthogonal() * side
		p.spread = 24.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 500.0
		p.initial_velocity_max = 1100.0 + 700.0 * big
		p.damping_min = 900.0
		p.damping_max = 1700.0
		p.angular_velocity_min = -500.0
		p.angular_velocity_max = 500.0
		p.scale_amount_min = 0.8
		p.scale_amount_max = 2.0
		var grad := Gradient.new()
		grad.set_color(0, Color(1.0, 0.95, 0.75))
		grad.set_color(1, Color(color_a if side < 0.0 else color_b, 0.0))
		p.color_ramp = grad
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


## Paper and sparks thrown up around the winner.
func confetti(pos: Vector2, accent: Color) -> void:
	for col: Color in [accent.lightened(0.2), UiKit.ACCENT, Color.WHITE]:
		var p := CPUParticles2D.new()
		p.position = pos
		p.texture = _shard_tex
		p.one_shot = true
		p.explosiveness = 0.92
		p.amount = Graphics.sparks(26)
		p.lifetime = 1.7
		p.direction = Vector2.UP
		p.spread = 75.0
		p.gravity = Vector2(0, 620.0)
		p.initial_velocity_min = 260.0
		p.initial_velocity_max = 780.0
		p.damping_min = 120.0
		p.damping_max = 260.0
		p.angular_velocity_min = -600.0
		p.angular_velocity_max = 600.0
		p.angle_max = 360.0
		p.scale_amount_min = 0.7
		p.scale_amount_max = 1.5
		var grad := Gradient.new()
		grad.set_color(0, col)
		grad.set_color(1, Color(col, 0.0))
		grad.add_point(0.7, col)
		p.color_ramp = grad
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


## Spinning chips of colour thrown out by hard hits.
func shards(pos: Vector2, color_a: Color, color_b: Color, strength: float) -> void:
	for col: Color in [color_a, color_b]:
		var p := CPUParticles2D.new()
		p.position = pos
		p.texture = _shard_tex
		p.one_shot = true
		p.explosiveness = 1.0
		p.amount = Graphics.sparks(int(4 + 10 * strength))
		p.lifetime = 0.6 + 0.3 * strength
		p.spread = 180.0
		p.gravity = Vector2.ZERO
		p.initial_velocity_min = 300.0
		p.initial_velocity_max = 700.0 + 600.0 * strength
		p.damping_min = 700.0
		p.damping_max = 1200.0
		p.angular_velocity_min = -720.0
		p.angular_velocity_max = 720.0
		p.angle_min = 0.0
		p.angle_max = 360.0
		p.scale_amount_min = 0.6
		p.scale_amount_max = 1.3
		var grad := Gradient.new()
		grad.set_color(0, col.lightened(0.3))
		grad.set_color(1, Color(col, 0.0))
		p.color_ramp = grad
		add_child(p)
		p.emitting = true
		p.finished.connect(p.queue_free)


## Puff of dust behind a token as it launches, sized by power.
func launch_puff(pos: Vector2, dir: Vector2, power: float, color: Color) -> void:
	var s: float = clampf(power, 0.0, 1.0)
	if s < 0.05:
		return
	var p := CPUParticles2D.new()
	p.position = pos - dir * 30.0
	p.texture = _spark_tex
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = Graphics.sparks(int(10 + 24 * s))
	p.lifetime = 0.45
	p.direction = -dir
	p.spread = 35.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 150.0 + 300.0 * s
	p.initial_velocity_max = 350.0 + 700.0 * s
	p.damping_min = 900.0
	p.damping_max = 1400.0
	p.scale_amount_min = 1.0
	p.scale_amount_max = 2.6
	var grad := Gradient.new()
	grad.set_color(0, Color(color.lightened(0.5), 0.8))
	grad.set_color(1, Color(1, 1, 1, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)
	ring(pos, Color(color, 0.6), 30.0, 80.0 + 90.0 * s, 0.3, 5.0)


func dust(pos: Vector2, strength: float, normal: Vector2 = Vector2.ZERO) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	if s < 0.08:
		return
	ring(pos, Color(0.8, 0.9, 1.0, 0.5 * s + 0.2), 6.0, 30.0 + 50.0 * s, 0.25, 3.0)
	if s < 0.2:
		return
	# Grit kicked off the wall, sprayed away from it
	var p := CPUParticles2D.new()
	p.position = pos
	p.texture = _spark_tex
	p.one_shot = true
	p.explosiveness = 1.0
	p.amount = Graphics.sparks(int(6 + 14 * s))
	p.lifetime = 0.4
	if normal != Vector2.ZERO:
		p.direction = normal
		p.spread = 70.0
	else:
		p.spread = 180.0
	p.gravity = Vector2.ZERO
	p.initial_velocity_min = 120.0
	p.initial_velocity_max = 300.0 + 500.0 * s
	p.damping_min = 600.0
	p.damping_max = 1000.0
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.4
	var grad := Gradient.new()
	grad.set_color(0, Color(0.95, 0.9, 0.8, 0.9))
	grad.set_color(1, Color(0.6, 0.55, 0.5, 0.0))
	p.color_ramp = grad
	add_child(p)
	p.emitting = true
	p.finished.connect(p.queue_free)


func ring(pos: Vector2, color: Color, r0: float, r1: float, life: float, width: float) -> void:
	_rings.append({"pos": pos, "color": color, "r0": r0, "r1": r1, "life": life, "t": 0.0, "width": width})


func damage_number(pos: Vector2, amount: float, color: Color, big: bool = false) -> void:
	if amount < 0.5:
		return
	var l := Label.new()
	l.text = str(roundi(amount))
	var size: int = int(clampf((30.0 + amount * 1.6) * (1.45 if big else 1.0), 30.0, 96.0))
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
	_tweens = _tweens.filter(func(old: Tween) -> bool: return old.is_valid())
	_tweens.append(tw)
	tw.set_speed_scale(maxf(speed, 0.01))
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
	p.amount = Graphics.sparks(60)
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


func _make_shard_texture() -> Texture2D:
	# A small sharp triangle
	var w: int = 18
	var h: int = 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y: int in h:
		for x: int in w:
			var half: float = (1.0 - float(x) / w) * h / 2.0
			var inside: bool = absf(y - (h - 1) / 2.0) <= half
			img.set_pixel(x, y, Color(1, 1, 1, 1.0 if inside else 0.0))
	return ImageTexture.create_from_image(img)


func _make_dot_texture(size: int) -> Texture2D:
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var c: float = (size - 1) / 2.0
	for y: int in size:
		for x: int in size:
			var d: float = Vector2(x - c, y - c).length() / c
			img.set_pixel(x, y, Color(1, 1, 1, clampf(1.0 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)
