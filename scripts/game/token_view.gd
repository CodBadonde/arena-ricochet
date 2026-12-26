class_name TokenView
extends Node2D
## Draws and animates one character token. Reads SimBody state; never changes it.
## All animation is procedural: roll-spin, squash and stretch, idle breathing,
## impact wobble, hit flash, ready ring, low-health pulse and elimination.
## Fighters with a token strip (D-041) change expression: the face in the middle
## stays upright and swaps, while the ring around it spins (a few turn as one, see
## TokenFace.SPINS_WHOLE). TokenFace decides which face shows. Fighters without a
## strip look exactly as painted.

## Knock-out: hold the dizzy face, then spin away.
const KO_HOLD: float = 0.3
const KO_SPIN: float = 0.6
## Kept free above your own name for the arrow of OwnMark.
const ARROW_ROOM: float = 52.0

## A knocked out token has finished flying and is gone.
signal vanished(at: Vector2)

var body: SimBody
var is_player: bool = false
var accent: Color = Color.WHITE
## Position before the last physics step, for smooth rendering between ticks.
## A longer move than this in one step is a vortex trip: jump, don't streak across.
const JUMP_DIST: float = 400.0
var prev_position: Vector2 = Vector2.ZERO
var show_ready: bool = true
## Name and health bar.
var show_tag: bool = true
## Screen height the HUD covers at the top; names stay below it.
var top_inset: float = 0.0
## Pushes the name and health up to make room for the crown.
var tag_lift: float = 0.0
## Off in Crown Rush for everyone but you and the holder, so those two stand out.
## The chips along the edge still say who is who.
var show_name: bool = true
## Below 1 in slow motion (set by Match).
var speed_scale: float = 1.0

var _squash_node: Node2D
var _sprite: Sprite2D
var _strip: Texture2D  # null: single painted token
var _face_disc: Polygon2D
var _face := TokenFace.new()
var _face_shown: int = -1
var _face_pop: float = 0.0  # 1 when the face just changed .. 0 settled
var _seen_health: float = 0.0
var _overlay: Node2D
var _trail: Line2D
var _font: Font

var _time: float = 0.0
var _phase: float = 0.0
var _spin: float = 0.0
var _spin_dir: float = 1.0
var _wobble: float = 0.0
var _wobble_vel: float = 0.0
var _wobble_axis: float = 0.0
var _flash: float = 0.0
var _flash_color: Color = Color.WHITE
var _shake: float = 0.0
var _shown_health: float = 1.0
var _ghost_health: float = 1.0
var _ghost_hold: float = 0.0
var _death_t: float = -1.0
var _death_rate: float = 1.0
var _fling: Vector2 = Vector2.ZERO  # where a knocked out token flies to, from where it was hit
var _win_t: float = -1.0  # seconds since the winner's moment began
var _launch_pop: float = 0.0
var _settle_pop: float = 0.0
var _aim_power: float = 0.0
var _aim_dir: Vector2 = Vector2.ZERO
var _tag_shown: Vector4 = Vector4.INF  # the bar on screen: ghost, health, side and lift
var _tag_below: bool = false  # name and health hang under the token near the top edge


func setup(p_body: SimBody, p_is_player: bool, skin: String = "") -> void:
	body = p_body
	is_player = p_is_player
	accent = CharacterRoster.accent(body.character_id)
	prev_position = body.position
	position = body.position
	_phase = float(body.id) * 1.7
	_spin_dir = 1.0 if body.id % 2 == 0 else -1.0
	_font = UiKit.font()
	material = Brush.material()

	_trail = Line2D.new()
	_trail.top_level = true
	_trail.width = body.radius * 1.3
	_trail.joint_mode = Line2D.LINE_JOINT_ROUND
	_trail.begin_cap_mode = Line2D.LINE_CAP_ROUND
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.05))
	curve.add_point(Vector2(1, 1))
	_trail.width_curve = curve
	var grad := Gradient.new()
	_trail.gradient = grad
	add_child(_trail)
	reset_trail()

	_squash_node = Node2D.new()
	add_child(_squash_node)
	_sprite = Sprite2D.new()
	_squash_node.add_child(_sprite)
	_strip = GameArt.token_faces(body.character_id, skin)
	if _strip == null:
		_sprite.texture = CharacterRoster.texture(body.character_id)
	else:
		_sprite.texture = _strip
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_sprite.region_enabled = true
		_sprite.region_rect = TokenFace.region(_strip.get_size(), TokenFace.NORMAL)
		_face_disc = Polygon2D.new()
		_face_disc.texture = _strip
		_face_disc.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_squash_node.add_child(_face_disc)
		_show_face(TokenFace.NORMAL)
		_face_pop = 0.0
	_seen_health = body.health

	_overlay = Node2D.new()
	_overlay.z_index = 6 if is_player else 5  # YOU is never under another name
	_overlay.draw.connect(_draw_overlay)
	add_child(_overlay)
	_update_scale()


func reset_trail() -> void:
	tint_trail(OwnMark.COLOR if is_player else accent, 0.6 if is_player else 0.45)


func tint_trail(color: Color, strength: float) -> void:
	_trail.gradient.set_color(0, Color(color, 0.0))
	_trail.gradient.set_color(1, Color(color, strength))


## Whether name and health hang under the token, and where they end.
func tag_below() -> bool:
	return _tag_below


func tag_edge() -> float:
	return body.radius + 72.0 if _tag_below else -body.radius - 68.0 - tag_lift


## How much bigger than normal it is drawn (the winner's moment).
func grown() -> float:
	return _squash_node.scale.x if _win_t >= 0.0 else 1.0


func _update_scale() -> void:
	var tex_size: float = _sprite.region_rect.size.x * TokenFace.BODY_FILL if _strip != null else float(_sprite.texture.get_width())
	_sprite.scale = Vector2.ONE * (body.radius * 2.0 / tex_size)


# --- Events from the match ------------------------------------------------------

func on_launched() -> void:
	_launch_pop = 1.0
	_face.on_launched()
	_spin_dir = 1.0 if randf() < 0.5 else -1.0
	_aim_power = 0.0


func on_impact(normal: Vector2, strength: float, took_damage: bool) -> void:
	var s: float = clampf(strength, 0.0, 1.0)
	_wobble_axis = normal.angle()
	_wobble_vel -= 9.0 * s
	if took_damage:
		_flash = 1.0
		_flash_color = Color(3.0, 1.2, 1.2)
		_shake = 0.25 + 0.6 * s
	else:
		_flash = maxf(_flash, 0.4 * s)
		_flash_color = Color(2.2, 2.2, 2.2)
	# Glancing hits flip the spin
	if body.velocity.length() > 1.0:
		var tangent: float = normal.orthogonal().dot(body.velocity.normalized())
		if absf(tangent) > 0.3:
			_spin_dir = signf(tangent)


## A collision between fighters, with the damage each way.
func on_hit(dealt: float, taken: float) -> void:
	_face.on_hit(dealt, taken)


func on_won() -> void:
	_face.on_won()


## The winner's moment (D-068): the token swells up and hops on the spot.
func celebrate() -> void:
	_win_t = 0.0
	_face.on_won()
	_trail.clear_points()
	z_index = 8


## Fully settled: the next launch hits at full strength (D-046).
func on_settled() -> void:
	_settle_pop = 1.0


func on_ability() -> void:
	_launch_pop = 1.0
	_flash = maxf(_flash, 0.7)
	_flash_color = Color(accent.r * 2.5, accent.g * 2.5, accent.b * 2.5)


## `fling` is how far the last hit throws it before it is gone. `rate` above 1 gets
## it over with sooner, so the slow motion of the last knockout shows all of it.
func on_eliminated(fling: Vector2 = Vector2.ZERO, rate: float = 1.0) -> void:
	z_index = 7 if rate > 1.0 else 0  # over the sparks
	_death_t = 0.0
	_death_rate = rate
	_fling = fling
	_face.on_eliminated()
	_trail.clear_points()


func set_aim(dir: Vector2, power: float) -> void:
	_aim_dir = dir
	_aim_power = power


# --- Animation --------------------------------------------------------------------

func _process(delta: float) -> void:
	if body == null:
		return
	delta *= speed_scale
	_time += delta
	var frac: float = Engine.get_physics_interpolation_fraction()
	if prev_position.distance_to(body.position) > JUMP_DIST:
		prev_position = body.position
		_trail.clear_points()
	position = prev_position.lerp(body.position, frac)
	_update_scale()

	if _death_t >= 0.0:
		_animate_death(delta)
		return

	var speed: float = body.velocity.length()
	var max_speed: float = maxf(1.0, GameSettings.tuning.max_launch_speed)
	var speed_ratio: float = clampf(speed / max_speed, 0.0, 1.0)

	# Roll-spin while moving, settle upright at rest
	if speed > 1.0:
		_spin += _spin_dir * speed * delta / body.radius * 0.45
	else:
		_spin = lerp_angle(_spin, 0.0, 1.0 - exp(-6.0 * delta))

	# Impact wobble: damped spring
	_wobble_vel += (-140.0 * _wobble - 9.0 * _wobble_vel) * delta
	_wobble += _wobble_vel * delta

	_launch_pop = maxf(0.0, _launch_pop - delta * 4.0)
	_settle_pop = maxf(0.0, _settle_pop - delta * 2.5)
	_flash = maxf(0.0, _flash - delta * 5.0)
	_shake = maxf(0.0, _shake - delta * 2.5)

	var axis: float = 0.0
	var stretch: float = 1.0
	if absf(_wobble) > 0.01:
		axis = _wobble_axis
		stretch = 1.0 + _wobble * 0.35
	elif _aim_power > 0.0:
		axis = _aim_dir.angle()
		stretch = 1.0 - 0.18 * _aim_power
	elif speed > 1.0:
		axis = body.velocity.angle()
		stretch = 1.0 + 0.2 * speed_ratio + 0.15 * _launch_pop
	var breathe: float = 1.0
	if body.at_rest:
		breathe = 1.0 + 0.03 * sin(_time * 2.4 + _phase)
	stretch = clampf(stretch, 0.6, 1.5)
	_squash_node.rotation = axis
	_squash_node.scale = Vector2(stretch, 1.0 / sqrt(stretch)) * breathe
	_sprite.rotation = _spin - axis
	_squash_node.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * _shake * 10.0
	if _win_t >= 0.0:
		_win_t += delta
		var k: float = clampf(_win_t / 0.45, 0.0, 1.0) - 1.0
		var grown: float = 1.0 + 0.6 * (1.0 + 2.7 * k * k * k + 1.7 * k * k)  # overshoots, then settles
		var hop: float = absf(sin(maxf(0.0, _win_t - 0.45) * 6.0)) * exp(-maxf(0.0, _win_t - 0.45) * 0.9)
		_squash_node.scale *= grown
		_squash_node.position.y -= 34.0 * hop

	var mod: Color = Color.WHITE.lerp(_flash_color, _flash)
	var ratio: float = body.health_ratio()
	if ratio < 0.3:
		mod = mod.lerp(Color(1.6, 0.6, 0.6), 0.35 + 0.35 * sin(_time * 9.0))
	if body.freeze_time > 0.0:
		mod = mod * Color(0.6, 0.9, 1.6)
	elif body.burn_time > 0.0:
		mod = mod.lerp(Color(1.8, 0.9, 0.4), 0.3 + 0.2 * sin(_time * 20.0))
	_sprite.self_modulate = mod
	_update_face(delta, axis, mod)
	# Shadow's Vanish: almost invisible to others, see-through to yourself
	var target_alpha: float = 1.0
	if body.is_hidden():
		target_alpha = 0.4 if is_player else 0.1 + 0.05 * sin(_time * 12.0)
	modulate.a = move_toward(modulate.a, target_alpha, delta * 6.0)

	_update_health_display(delta)
	_update_trail(speed)
	queue_redraw()
	_update_tag()


func _update_face(delta: float, axis: float, tint: Color) -> void:
	if body.health < _seen_health:
		_face.on_damage(_seen_health - body.health)
	_seen_health = body.health
	_face.update(delta)
	var face: int = _face.current(body.health_ratio(), _aim_power > 0.0)
	if _strip == null:
		return
	if face != _face_shown:
		_show_face(face)
	_face_pop = move_toward(_face_pop, 0.0, delta * 5.0)
	# Each mood moves in its own way
	var tilt: float = 0.0
	match face:
		TokenFace.HIT:
			tilt = 0.12 * sin(_time * 16.0)
		TokenFace.HURT:
			tilt = 0.07 * sin(_time * 45.0)
		TokenFace.LOW:
			tilt = 0.05 * sin(_time * 3.0 + _phase)
	var turn: float = _sprite.rotation if TokenFace.SPINS_WHOLE.has(body.character_id) else -axis
	_face_disc.rotation = turn + tilt
	_face_disc.scale = _sprite.scale * (1.0 + 0.1 * sin(_face_pop * PI))
	_face_disc.self_modulate = tint


## Points the middle disc at another cell of the strip.
func _show_face(face: int) -> void:
	_face_shown = face
	_face_pop = 1.0
	var cell: Rect2 = TokenFace.region(_strip.get_size(), face)
	var radius: float = cell.size.x * 0.5 * TokenFace.BODY_FILL * float(TokenFace.FACE_RADII.get(body.character_id, TokenFace.FACE_RADIUS))
	var ring := PackedVector2Array()
	var uv := PackedVector2Array()
	for i: int in 48:
		var p: Vector2 = Vector2.from_angle(TAU * i / 48.0) * radius
		ring.append(p)
		uv.append(cell.get_center() + p)
	_face_disc.polygon = ring
	_face_disc.uv = uv


func _update_health_display(delta: float) -> void:
	var target: float = body.health_ratio()
	_shown_health = move_toward(_shown_health, target, delta * 2.5)
	if target < _ghost_health:
		if _ghost_hold <= 0.0:
			_ghost_hold = 0.45
		_ghost_hold -= delta
		if _ghost_hold <= 0.0:
			_ghost_health = move_toward(_ghost_health, target, delta * 0.9)
			_ghost_hold = 0.0001
	else:
		_ghost_health = target
		_ghost_hold = 0.0


func _update_trail(speed: float) -> void:
	_trail.width = body.radius * 1.3
	if speed > 350.0:
		_trail.add_point(global_position)
		while _trail.get_point_count() > 16:
			_trail.remove_point(0)
	elif _trail.get_point_count() > 0:
		_trail.remove_point(0)


func _animate_death(delta: float) -> void:
	_death_t += delta * _death_rate
	var hold: float = KO_HOLD if _strip != null else 0.0
	var t: float = clampf((_death_t - hold) / KO_SPIN, 0.0, 1.0)
	_spin += delta * 18.0
	_sprite.rotation = _spin
	if _fling != Vector2.ZERO:
		var gone: float = clampf(_death_t / (hold + KO_SPIN), 0.0, 1.0)
		position += _fling * (1.0 - (1.0 - gone) * (1.0 - gone))
		if speed_scale > 0.0:
			_trail.add_point(position)
			while _trail.get_point_count() > 14:
				_trail.remove_point(0)
	_squash_node.rotation = 0.0
	if hold > 0.0:
		_squash_node.position = Vector2(randf_range(-1, 1), randf_range(-1, 1)) * 7.0 * (1.0 - t)
		_update_face(delta, 0.0, Color(1, 1, 1, 1.0 - t * t))
	if _death_rate > 1.0:  # the last knockout: stay whole for most of the flight
		t = t * t * t
	var s: float = (1.0 + 0.35 * sin(t * PI)) * (1.0 - t)
	_squash_node.scale = Vector2.ONE * maxf(0.0, s)
	_sprite.self_modulate = (Color(3, 3, 3).lerp(Color.WHITE, clampf(_death_t / hold, 0.0, 1.0)) if hold > 0.0 else Color(3, 3, 3)).lerp(Color(1, 1, 1, 0), t)
	if _fling == Vector2.ZERO and _trail.get_point_count() > 0:
		_trail.remove_point(0)
	_trail.modulate.a = 1.0 - t
	queue_redraw()
	_overlay.queue_redraw()
	if t >= 1.0:
		vanished.emit(position)
		visible = false
		set_process(false)


# --- Drawing ----------------------------------------------------------------------

func _draw() -> void:
	if body == null or _death_t >= 0.0:
		return
	var r: float = body.radius
	if _win_t >= 0.0:
		var grown: float = _squash_node.scale.x
		Brush.disc(self, Vector2(0, 14), r * grown, Color(0, 0, 0, 0.4))
		return
	# Soft shadow
	Brush.disc(self, Vector2(5, 9), r * 1.02, Color(0, 0, 0, 0.35))
	Brush.disc(self, Vector2(3, 6), r * 1.06, Color(0, 0, 0, 0.18))
	# Accent rim
	Brush.ring(self, Vector2.ZERO, r + 3.0, Color(accent, 0.9), 5.0)
	# Hitting harder than normal for the rest of this flight (power block, Blink, Swerve)
	if body.flight_power > 1.05 and not body.at_rest:
		var flare: float = 0.5 + 0.5 * sin(_time * 18.0)
		Brush.disc(self, Vector2.ZERO, r + 16.0 + 5.0 * flare, Color(1.0, 0.55, 0.1, 0.35))
		Brush.ring(self, Vector2.ZERO, r + 12.0 + 5.0 * flare, Color(1.0, 0.75, 0.2, 0.95), 7.0)
	# Ready ring. With steady power it fills as the token settles: full = full damage
	if show_ready and body.alive and GameSettings.tuning.steady_power and body.steady < 1.0 and (body.at_rest or body.knocked):
		var w: float = 11.0 if is_player else 5.0
		Brush.ring(self, Vector2.ZERO, r + 15.0, Color(0, 0, 0, 0.5), w + 3.0)
		Brush.arc(self, Vector2.ZERO, r + 15.0, -PI / 2.0, -PI / 2.0 + TAU * body.steady, UiKit.DANGER.lerp(UiKit.ACCENT, body.steady), w)
	elif show_ready and body.alive and body.at_rest:
		var pulse: float = 0.5 + 0.5 * sin(_time * 5.0 + _phase)
		var width: float = 6.0 if is_player else 3.0
		var col := Color(accent, 0.55 + 0.4 * pulse) if is_player else Color(accent, 0.35)
		Brush.ring(self, Vector2.ZERO, r + 12.0 + pulse * 5.0, col, width)
	if _settle_pop > 0.0:
		Brush.ring(self, Vector2.ZERO, r + 15.0 + 50.0 * (1.0 - _settle_pop), Color(UiKit.ACCENT, _settle_pop), 10.0 * _settle_pop + 2.0)
	_draw_status(r)


## Ability states that other players need to read at a glance.
func _draw_status(r: float) -> void:
	if body.armed or (body.flight_effect and not body.at_rest):
		var p: float = 0.5 + 0.5 * sin(_time * 12.0)
		Brush.ring(self, Vector2.ZERO, r + 7.0, Color(accent.lightened(0.4), 0.6 + 0.4 * p), 7.0)
		Brush.disc(self, Vector2.ZERO, r + 4.0, Color(accent, 0.12 + 0.1 * p))
	if body.shell_time > 0.0:
		for i: int in 12:
			var a: float = TAU * i / 12.0
			var d := Vector2.from_angle(a)
			var s := d.orthogonal() * 9.0
			Brush.triangle(self, d * (r + 26.0), d * (r + 2.0) + s, d * (r + 2.0) - s, Color(0.9, 0.9, 0.95))
	if body.buzz_time > 0.0:
		var spin: float = _time * 14.0
		for i: int in 16:
			var a2: float = spin + TAU * i / 16.0
			var d2 := Vector2.from_angle(a2)
			Brush.triangle(self, d2 * (r + 2.0), d2.rotated(0.2) * (r + 18.0), d2.rotated(0.39) * (r + 2.0), Color(0.85, 0.85, 0.9))
	if body.freeze_time > 0.0:
		draw_arc(Vector2.ZERO, r + 5.0, 0.0, TAU, 6, Color(0.75, 0.95, 1.0, 0.9), 6.0, true)
	if body.stun_time > 0.0:
		for i: int in 3:
			var a3: float = _time * 6.0 + TAU * i / 3.0
			Brush.disc(self, Vector2(cos(a3) * 30.0, -r - 52.0 + sin(a3) * 8.0), 7.0, Color(1.0, 0.95, 0.4))
	if body.scales_time > 0.0:
		draw_arc(Vector2.ZERO, r + 6.0, 0.0, TAU, 8, Color(1.0, 0.55, 0.1, 0.95), 8.0, true)
	if body.bulwark_time > 0.0:
		Brush.ring(self, Vector2.ZERO, r + 8.0, Color(0.8, 0.85, 0.9, 0.95), 12.0)
	if body.gum_time > 0.0:
		var g: float = 0.5 + 0.5 * sin(_time * 8.0)
		Brush.ring(self, Vector2.ZERO, r + 8.0 + g * 6.0, Color(1.0, 0.5, 0.75, 0.8), 6.0)
	if body.hot_time > 0.0 or body.frenzy_time > 0.0:
		var hc: Color = Color(1.0, 0.35, 0.1, 0.8) if body.hot_time > 0.0 else Color(0.9, 0.1, 0.15, 0.8)
		for i: int in 10:
			var ah: float = TAU * i / 10.0 + _time * 3.0
			Brush.disc(self, Vector2.from_angle(ah) * (r + 10.0), 6.0 + 3.0 * sin(_time * 15.0 + i), hc)
	if body.glide_time > 0.0:
		for i: int in 3:
			var off: float = fmod(_time * 2.0 + i * 0.33, 1.0)
			Brush.ring(self, Vector2.ZERO, r + 10.0 + off * 30.0, Color(0.8, 0.95, 1.0, 0.6 * (1.0 - off)), 3.0)
	if body.groove_time > 0.0:
		var t2: AbilityTuning = GameSettings.tuning.abilities
		Brush.ring(self, Vector2.ZERO, t2.groove_radius, Color.from_hsv(fmod(_time * 0.5, 1.0), 0.6, 1.0, 0.5), 4.0)
		for i: int in 8:
			var ad: float = TAU * i / 8.0 + _time
			Brush.disc(self, Vector2.from_angle(ad) * t2.groove_radius, 6.0, Color.from_hsv(fmod(i * 0.125 + _time, 1.0), 0.7, 1.0, 0.8))
	if body.curse_time > 0.0:
		var cc := Vector2(0, -r - 62.0)
		Brush.disc(self, cc, 12.0, Color(0.55, 0.2, 0.8, 0.9))
		Brush.ring(self, cc, 16.0, Color(0.85, 0.7, 1.0, 0.9), 3.0)
	if body.repair_left > 0.0:
		var k: float = fmod(_time * 1.5, 1.0)
		var c := Vector2(r * 0.6, -r * 0.4 - 40.0 * k)
		var col := Color(UiKit.GOOD, 1.0 - k)
		Brush.line(self, c - Vector2(10, 0), c + Vector2(10, 0), col, 6.0)
		Brush.line(self, c - Vector2(0, 10), c + Vector2(0, 10), col, 6.0)


static var _pills: Dictionary = {}  # accent -> StyleBoxFlat


static func _name_pill(accent_color: Color) -> StyleBox:
	if not _pills.has(accent_color):
		_pills[accent_color] = UiKit.box(Color(0.03, 0.04, 0.07, 0.72), 9, Color(accent_color.lightened(0.15), 0.9), 2)
	return _pills[accent_color]


static var _own_box: StyleBoxFlat


## YOU is the only name on a coloured plate.
static func _own_pill() -> StyleBox:
	if _own_box == null:
		_own_box = UiKit.box(OwnMark.COLOR.darkened(0.45), 9, OwnMark.COLOR.lightened(0.3), 3)
	return _own_box


static var _frame_box: StyleBox
static var _frame_loaded: bool = false


## Conor's painted health bar frame (D-039), shared by every token.
static func _health_frame() -> StyleBox:
	if not _frame_loaded:
		_frame_loaded = true
		_frame_box = GameArt.slice("healthbar_frame", Vector4(14, 12, 14, 12), 0.5)
	return _frame_box


## The name and bar are drawn again only when something about them changed.
func _update_tag() -> void:
	# Against the top wall the name would leave the screen, so it moves below.
	# The gap between the two limits stops it flickering back and forth.
	var canvas: Transform2D = get_global_transform_with_canvas()
	var name_top: float = canvas.origin.y - (body.radius + 72.0 + tag_lift + (ARROW_ROOM if is_player else 0.0)) * canvas.get_scale().y
	_tag_below = name_top < top_inset + (24.0 if _tag_below else 4.0)
	var now := Vector4(_ghost_health, _shown_health, (body.radius + 1000.0) * (1.0 if _tag_below else -1.0) * (1.0 if show_tag else 2.0), tag_lift + (0.0 if show_name else 1000.0))
	if now != _tag_shown:
		_tag_shown = now
		_overlay.queue_redraw()


func _draw_overlay() -> void:
	if body == null or _death_t >= 0.0 or not show_tag:
		return
	var r: float = body.radius
	var w: float = 96.0
	var h: float = 12.0
	var top: Vector2 = Vector2(-w / 2.0, r + 52.0 if _tag_below else -r - 30.0 - tag_lift)
	_overlay.draw_rect(Rect2(top - Vector2(3, 3), Vector2(w + 6, h + 6)), Color(0, 0, 0, 0.7))
	_overlay.draw_rect(Rect2(top, Vector2(w * _ghost_health, h)), Color(1, 1, 1, 0.85))
	_overlay.draw_rect(Rect2(top, Vector2(w * _shown_health, h)), UiKit.health_color(body.health_ratio()))
	var frame: StyleBox = _health_frame()
	if frame != null:
		_overlay.draw_style_box(frame, Rect2(top, Vector2(w, h)).grow(4.0))
	if not show_name:
		return
	var tag: String = "YOU" if is_player else body.display_name
	# Bright name on a dark pill with the fighter's colour as its edge (D-040):
	# readable on every floor, even for dark-coloured fighters.
	var size: int = 26 if is_player else 23
	var col: Color = Color.WHITE if is_player else accent.lerp(Color.WHITE, 0.72)
	var text_w: float = _font.get_string_size(tag, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var pos := Vector2(-text_w / 2.0, top.y - 13.0)
	var pill := Rect2(pos.x - 10.0, pos.y - size * 0.86, text_w + 20.0, size * 1.12)
	_overlay.draw_style_box(_own_pill() if is_player else _name_pill(accent), pill)
	_overlay.draw_string_outline(_font, pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 6, Color(0, 0, 0, 0.9))
	_overlay.draw_string(_font, pos, tag, HORIZONTAL_ALIGNMENT_LEFT, -1, size, col)
