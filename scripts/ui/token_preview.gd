class_name TokenPreview
extends Control
## Big animated token for the character select screen: bobbing, breathing,
## a slow wobble and a glow ring in the character's colour.

var _texture: Texture2D
var _accent: Color = Color.WHITE
var _t: float = 0.0
var _pop: float = 0.0


func set_character(id: String) -> void:
	_texture = CharacterRoster.texture(id)
	_accent = CharacterRoster.accent(id)
	_pop = 1.0


func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 3.0)
	queue_redraw()


func _draw() -> void:
	if _texture == null:
		return
	var c: Vector2 = size / 2.0
	var r: float = minf(size.x, size.y) * 0.4
	var bob: float = sin(_t * 2.0) * 8.0
	var breathe: float = 1.0 + 0.03 * sin(_t * 2.6) + 0.18 * _pop * sin(_pop * PI)
	for i: int in 3:
		var rr: float = r + 18.0 + i * 14.0 + sin(_t * 3.0 + i) * 4.0
		draw_arc(c, rr, 0.0, TAU, 64, Color(_accent, 0.35 - i * 0.1), 6.0, true)
	draw_circle(c + Vector2(8, 16), r, Color(0, 0, 0, 0.4))
	draw_set_transform(c + Vector2(0, bob), sin(_t * 1.5) * 0.12, Vector2.ONE * breathe)
	draw_texture_rect(_texture, Rect2(Vector2(-r, -r), Vector2(r, r) * 2.0), false)
	draw_set_transform(Vector2.ZERO)
