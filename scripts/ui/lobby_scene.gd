class_name LobbyScene
extends Control
## The room behind the title screen (D-052, D-053): Conor's painted stone hall
## with burning torches, floating embers and light in the colour of the selected
## fighter. The picture is placed so that its floor circle lies under the
## fighter, wherever the layout puts them. Presentation only.

## Places in assets/ui/lobby.jpg (tools/art/import_lobby.py), in its own pixels.
const ART := Vector2(2880, 1620)
const CIRCLE := Vector2(1440, 1207)
const TORCHES: Array[Vector2] = [Vector2(257, 530), Vector2(1037, 610), Vector2(1841, 610), Vector2(2621, 530)]
## The grooves around the circle: centre height, then half width and height.
const GROOVES: Array[Vector3] = [Vector3(1207, 343, 61), Vector3(1217, 569, 102), Vector3(1227, 757, 138)]

var accent: Color = UiKit.ACCENT
## Where the fighter stands, in this control's coordinates.
var spot := Vector2(1200, 760):
	set(value):
		spot = value
		if _aura != null:
			_aura.position = value
			_fit()
			_fit()

var _room: Node2D
var _light: Node2D
var _soft: Texture2D
var _add := CanvasItemMaterial.new()
var _sparks: CPUParticles2D
var _aura: CPUParticles2D  # wisps rising behind the fighter
var _t: float = 0.0


func _init(p_accent: Color) -> void:
	accent = p_accent


func _ready() -> void:
	UiKit.full_rect(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	_soft = HeroStage._radial_texture()
	_add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_room = Node2D.new()
	add_child(_room)
	var art := Sprite2D.new()
	art.texture = GameArt.ui("lobby")
	art.centered = false
	_room.add_child(art)
	for at: Vector2 in TORCHES:
		var flame := _particles(22, 0.75, 30.0)
		flame.position = at
		flame.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		flame.emission_rect_extents = Vector2(14, 3)
		flame.initial_velocity_min = 60.0
		flame.initial_velocity_max = 130.0
		flame.scale_amount_min = 0.18
		flame.scale_amount_max = 0.34
		flame.color_ramp = _ramp([Color(1, 0.85, 0.45, 0.0), Color(1, 0.7, 0.25, 0.75), Color(1, 0.3, 0.08, 0.45), Color(0.6, 0.1, 0.05, 0.0)])
		_room.add_child(flame)
	_light = Node2D.new()
	_light.material = _add
	_light.draw.connect(_draw_light)
	add_child(_light)
	_aura = _particles(30, 1.9, 12.0)
	_aura.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_aura.emission_rect_extents = Vector2(210, 16)
	_aura.initial_velocity_min = 130.0
	_aura.initial_velocity_max = 330.0
	_aura.scale_amount_min = 0.45
	_aura.scale_amount_max = 0.95
	_aura.color_ramp = _ramp([Color(accent, 0), Color(accent, 0.3), Color(accent, 0.16), Color(accent, 0)])
	_aura.position = spot
	add_child(_aura)
	_sparks = _particles(34, 7.0, 40.0)
	_sparks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_sparks.initial_velocity_min = 20.0
	_sparks.initial_velocity_max = 70.0
	_sparks.scale_amount_min = 0.02
	_sparks.scale_amount_max = 0.05
	var light: Color = accent.lightened(0.4)
	_sparks.color_ramp = _ramp([Color(light, 0), Color(light, 0.9), Color(light, 0.7), Color(light, 0)])
	add_child(_sparks)
	resized.connect(_fit)
	_fit()


func _particles(amount: int, life: float, spread: float) -> CPUParticles2D:
	var p := CPUParticles2D.new()
	p.texture = _soft
	p.material = _add
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	p.direction = Vector2(0, -1)
	p.spread = spread
	p.gravity = Vector2.ZERO
	return p


static func _ramp(colors: Array[Color]) -> Gradient:
	var g := Gradient.new()
	g.colors = PackedColorArray(colors)
	g.offsets = PackedFloat32Array([0.0, 0.2, 0.6, 1.0])
	return g


func _fit() -> void:
	# Just large enough to reach every edge with the circle under the fighter
	var after: Vector2 = ART - CIRCLE
	var s: float = maxf(maxf(spot.x / CIRCLE.x, (size.x - spot.x) / after.x), maxf(spot.y / CIRCLE.y, (size.y - spot.y) / after.y))
	_room.scale = Vector2.ONE * s
	_room.position = spot - CIRCLE * s
	_sparks.position = Vector2(size.x / 2.0, size.y * 0.75)
	_sparks.emission_rect_extents = Vector2(size.x / 2.0, size.y * 0.3)


func _process(delta: float) -> void:
	_t += delta
	_light.queue_redraw()


## Coloured light behind and under the fighter, breathing slowly.
func _draw_light() -> void:
	var breathe: float = 1.0 + 0.06 * sin(_t * 1.4)
	_blob(spot - Vector2(0, 330), Vector2(560, 560) * breathe, Color(accent, 0.34))
	_blob(spot, Vector2(780, 142) * breathe, Color(accent, 0.45))
	for i: int in GROOVES.size():  # the painted grooves light up, wave after wave
		var g: Vector3 = GROOVES[i]
		var at: Vector2 = _room.position + Vector2(CIRCLE.x, g.x) * _room.scale
		var pts := PackedVector2Array()
		for k: int in 97:
			pts.append(at + Vector2(cos(TAU * k / 96.0) * g.y, sin(TAU * k / 96.0) * g.z) * _room.scale)
		var pulse: float = 0.5 + 0.5 * sin(_t * 1.8 - i * 1.1)
		_light.draw_polyline(pts, Color(accent, 0.08 + 0.10 * pulse), 13.0, true)
		_light.draw_polyline(pts, Color(accent.lightened(0.4), 0.2 + 0.28 * pulse), 3.5, true)
	for i: int in 5:  # drifting mist
		var x: float = sin(_t * 0.13 + i * 2.1) * 420.0
		_blob(spot + Vector2(x, -20.0 + 18.0 * i), Vector2(420, 90), Color(accent, 0.12 + 0.05 * sin(_t * 0.6 + i * 1.3)))


func _blob(at: Vector2, radius: Vector2, col: Color) -> void:
	_light.draw_texture_rect(_soft, Rect2(at - radius, radius * 2.0), false, col)
