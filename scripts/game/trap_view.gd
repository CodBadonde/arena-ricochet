class_name TrapView
extends Node2D
## Draws the floor traps with Conor's painted props and shows their state:
## a resting gear or closed vortex goes dim, then lights up again. Breakables swap
## to their cracked and broken pictures; the pieces fade away, because nothing on
## the floor should look usable when it isn't. Presentation only.

## Drawn width of each prop in world px.
const SIZES: Dictionary = {
	SimTraps.VINE: 170.0, SimTraps.GEAR: 150.0, SimTraps.VORTEX: 150.0,
	SimTraps.TABLET: 134.0, SimTraps.CRYSTAL: 154.0,
	"crate": 136.0, SimTraps.EMBER: 136.0, "chest": 136.0, "urn": 132.0,
}
## Seconds the pieces of a broken one lie there, and take to fade.
const PIECES_STAY: float = 1.0
const PIECES_FADE: float = 0.8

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
var _state: PackedInt32Array = PackedInt32Array()  # SimTraps.damage_state on screen
var _broken_for: PackedFloat32Array = PackedFloat32Array()


func _ready() -> void:
	material = Brush.material()
	for t: Dictionary in world.layout.traps:
		var s := Sprite2D.new()
		s.texture = GameArt.prop(String(t["art"]))
		s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		s.position = t["c"]
		add_child(s)
		_sprites.append(s)
	_pulse.resize(_sprites.size())
	_spin.resize(_sprites.size())
	_state.resize(_sprites.size())
	_broken_for.resize(_sprites.size())
	_broken_for.fill(PIECES_STAY + PIECES_FADE)  # already smashed when we came back: nothing to see


## A trap went off or a solid one was hit.
func pulse(index: int, strength: float = 1.0) -> void:
	_pulse[index] = maxf(_pulse[index], strength)
	if world.layout.traps[index]["kind"] == SimTraps.GEAR:
		_spin[index] = 16.0


## The solid trap touching `point`, or -1.
func solid_at(point: Vector2) -> int:
	for i: int in world.layout.traps.size():
		var t: Dictionary = world.layout.traps[i]
		if not t.has("r") and not world.traps.is_broken(i) and point.distance_to(t["c"]) < 90.0:
			return i
	return -1


func _update_damage(i: int, delta: float) -> void:
	var s: Sprite2D = _sprites[i]
	var now: int = world.traps.damage_state(i)
	if now != _state[i]:
		if now == 2 and _time > 0.1:
			_broken_for[i] = 0.0
		_state[i] = now
		var art: Texture2D = GameArt.prop(String(world.layout.traps[i]["art"]) + ["", "_cracked", "_broken"][now])
		if art != null:
			s.texture = art
	s.modulate.a = 1.0
	if now == 2:
		_broken_for[i] += delta
		s.modulate.a = 1.0 - clampf((_broken_for[i] - PIECES_STAY) / PIECES_FADE, 0.0, 1.0)


func _draw() -> void:
	for i: int in _sprites.size():
		var kind: String = world.layout.traps[i]["kind"]
		if not GLOW.has(kind) or not world.traps.is_ready(i):
			continue
		var c: Vector2 = world.layout.traps[i]["c"]
		var r: float = float(SIZES[kind]) * 0.5
		var a: float = 0.3 + 0.12 * sin(_time * 3.0)
		Brush.disc(self, c, r + 14.0, Color(GLOW[kind], a * 0.5))
		Brush.ring(self, c, r + 10.0, Color(GLOW[kind], a + 0.25), 5.0)


func _process(delta: float) -> void:
	_time += delta
	queue_redraw()
	for i: int in _sprites.size():
		var s: Sprite2D = _sprites[i]
		var kind: String = world.layout.traps[i]["kind"]
		if world.layout.traps[i].has("hits"):
			_update_damage(i, delta)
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
