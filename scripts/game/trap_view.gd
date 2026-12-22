class_name TrapView
extends Node2D
## Draws the floor traps with Conor's painted props and shows their state:
## a resting gear or closed vortex goes dim, then lights up again. Presentation only.

## Drawn width of each prop in world px.
const SIZES: Dictionary = {
	SimTraps.VINE: 170.0, SimTraps.GEAR: 150.0, SimTraps.VORTEX: 150.0,
	SimTraps.TABLET: 134.0, SimTraps.CRYSTAL: 154.0,
}

## Glow under pads you can roll over, and power blocks, so they stand apart from the floor.
const GLOW: Dictionary = {
	SimTraps.VINE: Color(0.45, 1.0, 0.4), SimTraps.GEAR: Color(1.0, 0.75, 0.25), SimTraps.VORTEX: Color(0.72, 0.45, 1.0),
	SimTraps.TABLET: Color(1.0, 0.6, 0.15),
}

var world: SimWorld

var _sprites: Array[Sprite2D] = []
var _pulse: PackedFloat32Array = PackedFloat32Array()
var _spin: PackedFloat32Array = PackedFloat32Array()
var _time: float = 0.0


func _ready() -> void:
	for t: Dictionary in world.layout.traps:
		var s := Sprite2D.new()
		s.texture = GameArt.prop(String(t["art"]))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.position = t["c"]
		add_child(s)
		_sprites.append(s)
	_pulse.resize(_sprites.size())
	_spin.resize(_sprites.size())


## A trap went off or a solid one was hit.
func pulse(index: int, strength: float = 1.0) -> void:
	_pulse[index] = maxf(_pulse[index], strength)
	if world.layout.traps[index]["kind"] == SimTraps.GEAR:
		_spin[index] = 16.0


## The solid trap touching `point`, or -1.
func solid_at(point: Vector2) -> int:
	for i: int in world.layout.traps.size():
		var t: Dictionary = world.layout.traps[i]
		if not t.has("r") and point.distance_to(t["c"]) < 90.0:
			return i
	return -1


func _draw() -> void:
	for i: int in _sprites.size():
		var kind: String = world.layout.traps[i]["kind"]
		if not GLOW.has(kind) or not world.traps.is_ready(i):
			continue
		var c: Vector2 = world.layout.traps[i]["c"]
		var r: float = float(SIZES[kind]) * 0.5
		var a: float = 0.3 + 0.12 * sin(_time * 3.0)
		draw_circle(c, r + 14.0, Color(GLOW[kind], a * 0.5))
		draw_arc(c, r + 10.0, 0.0, TAU, 56, Color(GLOW[kind], a + 0.25), 5.0, true)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	for i: int in _sprites.size():
		var s: Sprite2D = _sprites[i]
		var kind: String = world.layout.traps[i]["kind"]
		_pulse[i] = maxf(0.0, _pulse[i] - delta * 3.5)
		_spin[i] = move_toward(_spin[i], 0.0, delta * 9.0)
		var size: float = float(SIZES[kind]) / s.texture.get_width()
		s.scale = Vector2.ONE * size * (1.0 + 0.14 * _pulse[i])
		var ready: bool = world.traps.is_ready(i)
		var target: Color = Color.WHITE if ready else Color(0.45, 0.45, 0.5)
		if kind == SimTraps.VORTEX:
			s.rotation -= delta * (0.9 if ready else 0.15)
			if ready:
				target = target * (1.08 + 0.12 * sin(_time * 3.0))
				target.a = 1.0
		elif kind == SimTraps.GEAR:
			s.rotation += _spin[i] * delta
		s.self_modulate = s.self_modulate.lerp(target, minf(1.0, delta * 8.0)).lerp(Color(1.8, 1.8, 1.8), 0.4 * _pulse[i])
