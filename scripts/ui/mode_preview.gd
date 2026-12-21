class_name ModePreview
extends Control
## A looping mini-battle on each mode card (D-032), so the difference between
## the modes is obvious without reading:
##   ELIMINATION  a fighter launches, smashes another, big damage, KO, crown.
##   PAINT BRAWL  two fighters paint trails with live %, then a KO decides it.
##   CAPTURE      fighters claim tiles against a ticking clock; at zero both are
##                still standing and the bigger colour wins.
## Pure presentation: scripted paths, nothing from the simulation.

const LOOP: Array[float] = [3.4, 4.4, 4.6]
const RED: Color = Color("ff5a4f")
const BLUE: Color = Color("3fd0ff")
const GRID: Vector2i = Vector2i(10, 6)

var kind: int = GameSettings.PAINT_OFF
var _t: float = 0.0
var _floor: Texture2D
var _a: Texture2D
var _b: Texture2D
## Capture: for each cell, the times each fighter first claims it, sorted.
var _claims: Array = []


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floor = load(ArenaLayout.by_id("stone_ruins").background_path)
	_a = CharacterRoster.texture("rammer")
	_b = CharacterRoster.texture("dash")
	_build_claims()


func _process(delta: float) -> void:
	_t = fmod(_t + delta, LOOP[kind])
	queue_redraw()


func _draw() -> void:
	var rect := Rect2(Vector2.ZERO, size)
	var src: Vector2 = _floor.get_size()
	# Middle 60% of the arena art, darkened so the action reads
	draw_texture_rect_region(_floor, rect, Rect2(src * Vector2(0.2, 0.2), src * 0.6), Color(0.62, 0.62, 0.66))
	match kind:
		GameSettings.PAINT_OFF:
			_draw_elimination()
		GameSettings.PAINT_ON:
			_draw_paint()
		_:
			_draw_capture()
	draw_rect(rect, Color(1, 1, 1, 0.25), false, 3.0)


# --- Elimination: launch, smash, KO -------------------------------------------------

func _draw_elimination() -> void:
	var t: float = _t
	var r: float = size.y * 0.13
	var start := Vector2(size.x * 0.2, size.y * 0.62)
	var target := Vector2(size.x * 0.68, size.y * 0.45)
	var hit_at: float = 1.15
	var a_pos: Vector2 = start
	var shake := Vector2.ZERO
	if t < 0.7:
		# Pull back: joystick arrow grows
		var pull: float = t / 0.7
		a_pos = start - (target - start).normalized() * r * 0.6 * pull
		_arrow(a_pos, a_pos + (target - start).normalized() * size.x * 0.35 * pull, Color(1, 1, 1, 0.8))
	elif t < hit_at:
		var k: float = (t - 0.7) / (hit_at - 0.7)
		a_pos = start.lerp(target - (target - start).normalized() * r * 2.0, k * k)
		_streaks(a_pos, (target - start).normalized(), r, RED)
	else:
		var k: float = minf((t - hit_at) / 0.6, 1.0)
		var hit_point: Vector2 = target - (target - start).normalized() * r * 2.0
		a_pos = hit_point.lerp(hit_point - (target - start).normalized() * r * 1.2, 1.0 - pow(1.0 - k, 3.0))
		if t - hit_at < 0.25:
			shake = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 6.0
	# Victim: flies off and shatters after the hit
	var b_health: float = 1.0
	if t >= hit_at:
		var since: float = t - hit_at
		b_health = 0.0
		if since < 0.5:
			var b_pos: Vector2 = target + (target - start).normalized() * size.x * 0.12 * since / 0.5 + shake
			_token(_b, b_pos, r * (1.0 - since * 0.5), BLUE, b_health, since * 9.0)
			_burst(target - (target - start).normalized() * r, since / 0.5, Color("ffc23d"))
			_text("-100", b_pos + Vector2(0, -r * 1.9), 34, Color("ffc23d"))
		elif since < 1.1:
			_shards(target + (target - start).normalized() * size.x * 0.12, (since - 0.5) / 0.6, BLUE)
			_text("KO!", Vector2(size.x * 0.75, size.y * 0.3), 52, RED)
	else:
		_token(_b, target, r, BLUE, b_health)
	_token(_a, a_pos + shake, r, RED, 1.0)
	if t > hit_at + 1.0:
		_crown(a_pos + Vector2(0, -r * 1.55))
		_banner("LAST ONE STANDING WINS", RED)


# --- Paint Brawl: trails and %, but the KO decides ----------------------------------

func _paint_path(which: int, t: float) -> Vector2:
	var u: float = clampf(t / 2.6, 0.0, 1.0)
	if which == 0:
		return Vector2(size.x * (0.12 + 0.5 * u), size.y * (0.5 + 0.28 * sin(u * TAU * 1.2)))
	return Vector2(size.x * (0.88 - 0.25 * u), size.y * (0.28 + 0.45 * u + 0.1 * sin(u * TAU * 2.0)))


func _draw_paint() -> void:
	var t: float = _t
	var r: float = size.y * 0.11
	var trail_t: float = minf(t, 2.6)
	for which: int in 2:
		# Overlapping round dabs read as a painted stripe without polyline joint spikes
		var col := Color(RED if which == 0 else BLUE, 0.55)
		var step: float = 0.02
		var u: float = 0.0
		while u <= trail_t:
			draw_circle(_paint_path(which, u), r * 0.85, col)
			u += step
	var a_pos: Vector2 = _paint_path(0, t)
	var b_pos: Vector2 = _paint_path(1, t)
	var b_health: float = 1.0
	var a_pct: int = int(lerpf(0.0, 31.0, trail_t / 2.6))
	var b_pct: int = int(lerpf(0.0, 38.0, trail_t / 2.6))
	if t >= 2.6:
		# The fighter with LESS paint smashes the leader: knockouts decide
		var since: float = t - 2.6
		var k: float = minf(since / 0.35, 1.0)
		a_pos = _paint_path(0, 2.6).lerp(_paint_path(1, 2.6) - Vector2(r * 1.9, 0), k * k)
		if since > 0.35:
			b_health = 0.0
			if since < 0.9:
				_burst(b_pos - Vector2(r, 0), (since - 0.35) / 0.55, Color("ffc23d"))
				_token(_b, b_pos + Vector2((since - 0.35) * 120.0, 0), r * (1.0 - (since - 0.35)), BLUE, 0.0, since * 9.0)
			else:
				_shards(b_pos + Vector2(66, 0), minf((since - 0.9) / 0.6, 1.0), BLUE)
			_crown(a_pos + Vector2(0, -r * 1.55))
			_text("KO BEATS PAINT!", Vector2(size.x * 0.5, size.y * 0.16), 34, Color("ffc23d"))
	if b_health > 0.0:
		_token(_b, b_pos, r, BLUE, b_health)
	_token(_a, a_pos, r, RED, 1.0)
	_pct_chip(Vector2(12, size.y - 52), "%d%%" % a_pct, RED)
	_pct_chip(Vector2(size.x - 110, size.y - 52), "%d%%" % b_pct, BLUE)
	if t > 3.3:
		_banner("PAINT IS A BONUS  •  KO WINS", Color("b06bff"))


# --- Capture: claim tiles against the clock -----------------------------------------

## Capture paths as fractions of the preview (0..1 on both axes).
func _cap_frac(which: int, t: float) -> Vector2:
	var u: float = t / 3.4
	if which == 0:
		return Vector2(0.1 + 0.4 * absf(sin(u * PI * 1.5)), 0.15 + 0.7 * fmod(u * 1.8, 1.0))
	return Vector2(0.92 - 0.35 * fmod(u * 1.3, 1.0), 0.5 + 0.38 * sin(u * TAU))


func _cap_path(which: int, t: float) -> Vector2:
	return _cap_frac(which, t) * size


func _build_claims() -> void:
	_claims.clear()
	for i: int in GRID.x * GRID.y:
		_claims.append([])
	var t: float = 0.0
	var last: Array[int] = [-1, -1]
	while t <= 3.4:
		for which: int in 2:
			var p: Vector2 = _cap_frac(which, t) * Vector2(GRID)
			var cell := Vector2i(clampi(int(p.x), 0, GRID.x - 1), clampi(int(p.y), 0, GRID.y - 1))
			var idx: int = cell.y * GRID.x + cell.x
			if idx != last[which]:
				(_claims[idx] as Array).append([t, which])
				last[which] = idx
		t += 0.02


func _draw_capture() -> void:
	var t: float = minf(_t, 3.4)
	var cell := Vector2(size.x / GRID.x, size.y / GRID.y)
	var counts: Array[int] = [0, 0]
	for i: int in _claims.size():
		var owner: int = -1
		for c: Array in _claims[i]:
			if float(c[0]) <= t:
				owner = int(c[1])
		var at := Vector2(i % GRID.x, i / GRID.x) * cell
		if owner >= 0:
			counts[owner] += 1
			draw_rect(Rect2(at + Vector2(2, 2), cell - Vector2(4, 4)), Color(RED if owner == 0 else BLUE, 0.6))
		else:
			draw_rect(Rect2(at + Vector2(2, 2), cell - Vector2(4, 4)), Color(1, 1, 1, 0.08))
	var r: float = size.y * 0.1
	var a_pos: Vector2 = _cap_path(0, t)
	var b_pos: Vector2 = _cap_path(1, t)
	# A light bump mid-way: small damage, nobody is knocked out
	var a_hp: float = 1.0 if t < 1.7 else 0.8
	var b_hp: float = 1.0 if t < 1.7 else 0.85
	if t > 1.7 and t < 2.1:
		_text("-15", b_pos + Vector2(0, -r * 1.9), 26, Color("ffc23d"))
	_token(_a, a_pos, r, RED, a_hp)
	_token(_b, b_pos, r, BLUE, b_hp)
	# Clock: 45 seconds shown counting down fast
	var left: float = maxf(0.0, 45.0 * (1.0 - t / 3.4))
	var clock_c := Vector2(size.x / 2.0, 34)
	draw_circle(clock_c, 28, Color(0.07, 0.09, 0.13, 0.9))
	draw_arc(clock_c, 28, -PI / 2.0, -PI / 2.0 + TAU * left / 45.0, 32, Color("54e38e"), 6.0)
	_text("%d" % ceili(left), clock_c + Vector2(0, 10), 26, Color.WHITE)
	var total: int = GRID.x * GRID.y
	_pct_chip(Vector2(12, size.y - 52), "%d%%" % (100 * counts[0] / total), RED)
	_pct_chip(Vector2(size.x - 110, size.y - 52), "%d%%" % (100 * counts[1] / total), BLUE)
	if _t > 3.4:
		var winner: Vector2 = a_pos if counts[0] >= counts[1] else b_pos
		_crown(winner + Vector2(0, -r * 1.6))
		_banner("TIME! MOST FLOOR WINS", Color("54e38e"))


# --- Drawing helpers ----------------------------------------------------------------

func _token(tex: Texture2D, pos: Vector2, r: float, ring: Color, health: float, spin: float = 0.0) -> void:
	if r <= 1.0:
		return
	draw_circle(pos + Vector2(0, r * 0.18), r, Color(0, 0, 0, 0.35))
	draw_set_transform(pos, spin, Vector2.ONE)
	draw_texture_rect(tex, Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0), false)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	draw_arc(pos, r, 0.0, TAU, 40, ring, 4.0)
	var bar := Rect2(pos + Vector2(-r, -r - 16), Vector2(r * 2.0, 9))
	draw_rect(bar, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * health, bar.size.y)), UiKit.health_color(health))


func _arrow(from: Vector2, to: Vector2, col: Color) -> void:
	if from.distance_to(to) < 4.0:
		return
	draw_line(from, to, col, 6.0, true)
	var d: Vector2 = (to - from).normalized()
	draw_colored_polygon(PackedVector2Array([to + d * 14, to + d.orthogonal() * 12, to - d.orthogonal() * 12]), col)


func _streaks(pos: Vector2, dir: Vector2, r: float, col: Color) -> void:
	for i: int in 4:
		var off: Vector2 = dir.orthogonal() * (i - 1.5) * r * 0.45
		draw_line(pos - dir * r * 1.2 + off, pos - dir * r * (2.6 + i * 0.3) + off, Color(col, 0.6), 4.0)


func _burst(at: Vector2, k: float, col: Color) -> void:
	for i: int in 10:
		var d := Vector2.from_angle(TAU * i / 10.0 + 0.3)
		draw_line(at + d * 20.0 * (1.0 + k * 2.0), at + d * 44.0 * (1.0 + k * 2.2), Color(col, 1.0 - k), 6.0)
	draw_circle(at, 30.0 * (1.0 - k), Color(1, 1, 1, 0.9 * (1.0 - k)))


func _shards(at: Vector2, k: float, col: Color) -> void:
	for i: int in 9:
		var d := Vector2.from_angle(TAU * i / 9.0)
		var p: Vector2 = at + d * 70.0 * k
		draw_rect(Rect2(p - Vector2(6, 6), Vector2(12, 12)), Color(col, 1.0 - k))


func _crown(at: Vector2) -> void:
	var w: float = 26.0
	draw_colored_polygon(PackedVector2Array([
		at + Vector2(-w, 10), at + Vector2(-w, -8), at + Vector2(-w * 0.5, 2), at + Vector2(0, -14),
		at + Vector2(w * 0.5, 2), at + Vector2(w, -8), at + Vector2(w, 10)]), Color("ffc23d"))


func _pct_chip(at: Vector2, text: String, col: Color) -> void:
	draw_rect(Rect2(at, Vector2(98, 40)), Color(0.07, 0.09, 0.13, 0.85))
	draw_rect(Rect2(at, Vector2(98, 40)), col, false, 3.0)
	_text(text, at + Vector2(49, 30), 26, col)


func _banner(text: String, col: Color) -> void:
	var h: float = 44.0
	var y: float = size.y * 0.5 - h / 2.0
	draw_rect(Rect2(0, y, size.x, h), Color(0.07, 0.09, 0.13, 0.85))
	_text(text, Vector2(size.x / 2.0, y + 31), 24, col)


func _text(text: String, center: Vector2, font_size: int, col: Color) -> void:
	var font: Font = UiKit.font()
	var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	var pos := Vector2(center.x - w / 2.0, center.y)
	draw_string_outline(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 8, Color(0, 0, 0, 0.85))
	draw_string(font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, col)
