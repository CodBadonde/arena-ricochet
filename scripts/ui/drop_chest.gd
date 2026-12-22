class_name DropChest
extends Control
## The Free Drop crate on the title screen (D-054). With Drops waiting it hops,
## glows, throws sparks and turns light rays; otherwise it rests. poke() is its
## answer to a tap.

## The crate has burst and the Drop can be shown.
signal opened

const RAYS: int = 10

var ready_now: bool = false

var _t: float = 0.0
var _poke: float = -1.0  # seconds since the tap, below 0 when not tapped
var _soft: Texture2D
var _fx: Control
var _sparks: CPUParticles2D


func _init(p_ready: bool) -> void:
	ready_now = p_ready
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func _ready() -> void:
	_soft = HeroStage._radial_texture()
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_fx = UiKit.full_rect(Control.new())
	_fx.show_behind_parent = true
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.material = add
	_fx.draw.connect(_draw_light)
	add_child(_fx)
	_sparks = CPUParticles2D.new()
	_sparks.texture = _soft
	_sparks.material = add
	_sparks.amount = 14
	_sparks.lifetime = 1.3
	_sparks.direction = Vector2(0, -1)
	_sparks.spread = 45.0
	_sparks.gravity = Vector2(0, 60)
	_sparks.initial_velocity_min = 50.0
	_sparks.initial_velocity_max = 130.0
	_sparks.scale_amount_min = 0.03
	_sparks.scale_amount_max = 0.08
	_sparks.color = Color(1.0, 0.75, 0.25)
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.emission_rect_extents = Vector2(50, 20)
	_sparks.emitting = ready_now
	add_child(_sparks)


func poke() -> void:
	if _poke >= 0.0:
		return
	_poke = 0.0
	if not ready_now:
		return
	_sparks.amount = 40
	_sparks.initial_velocity_max = 320.0
	get_tree().create_timer(0.42).timeout.connect(func() -> void: opened.emit())


func _process(delta: float) -> void:
	_t += delta
	if _poke >= 0.0:
		_poke += delta
		if _poke > 0.6:
			_poke = -1.0
	_sparks.position = size * Vector2(0.5, 0.45)
	queue_redraw()
	_fx.queue_redraw()


func _draw_light() -> void:
	if not ready_now:
		return
	var c: Vector2 = size * Vector2(0.5, 0.52)
	var burst: float = clampf(_poke / 0.42, 0.0, 1.0) if _poke >= 0.0 else 0.0
	var r: float = size.y * (1.0 + 0.08 * sin(_t * 2.6) + 0.7 * burst)
	_fx.draw_texture_rect(_soft, Rect2(c - Vector2(r, r), Vector2(r, r) * 2.0), false, Color(1.0, 0.65, 0.15, 0.85 + 0.15 * burst))
	for i: int in RAYS:
		var a: float = _t * 0.35 + TAU * i / RAYS
		var w: float = 0.13 + 0.04 * sin(_t * 1.7 + i * 2.0)
		var gold := Color(1.0, 0.8, 0.35, 0.6 + 0.4 * burst)
		_fx.draw_polygon(PackedVector2Array([c, c + Vector2.from_angle(a - w) * r, c + Vector2.from_angle(a + w) * r]),
			PackedColorArray([gold, Color(gold, 0.0), Color(gold, 0.0)]))


func _draw() -> void:
	var tex: Texture2D = GameArt.ui("drop_closed")
	if tex == null:
		return
	var h: float = size.y
	var w: float = h * tex.get_width() / tex.get_height()
	var lift: float = 0.0
	var squash: float = 0.0
	var turn: float = 0.0
	if ready_now:  # a double hop every 2.4 seconds
		var k: float = fmod(_t, 2.4)
		if k < 0.7:
			lift = absf(sin(k / 0.35 * PI)) * h * (0.13 if k < 0.35 else 0.06)
			turn = sin(k / 0.7 * TAU) * 0.07
		elif k < 0.95:
			squash = sin((k - 0.7) / 0.25 * PI) * 0.07
	if _poke >= 0.0:
		var fade: float = 1.0 - _poke / 0.6
		turn = sin(_poke * 48.0) * 0.12 * fade
		squash = -0.22 * sin(minf(_poke / 0.42, 1.0) * PI * 0.5) if ready_now else 0.1 * sin(_poke * 24.0) * fade
	var foot := Vector2(size.x / 2.0, h)
	var shade := Vector2(w * 0.5, h * 0.1) * (1.0 - lift / h)
	draw_texture_rect(_soft, Rect2(foot - Vector2(0, h * 0.06) - shade, shade * 2.0), false, Color(0, 0, 0, 0.7))
	draw_set_transform(foot - Vector2(0, lift), turn, Vector2(1.0 + squash, 1.0 - squash))
	draw_texture_rect(tex, Rect2(-w / 2.0, -h, w, h), false)
	draw_set_transform(Vector2.ZERO)
