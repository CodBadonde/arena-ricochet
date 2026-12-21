class_name StatusStrip
extends Control
## Row of player chips across the top of the screen: token, name and health,
## plus floor coverage when paint mode is on (the leader's is highlighted).

const CHIP_W: float = 196.0
const CHIP_H: float = 70.0
const PAINT_H: float = 26.0
const GAP: float = 10.0

var world: SimWorld
var player: SimBody
var _font: Font
var _card: StyleBoxTexture  # Conor's HUD card (D-039), null if missing
var _bar_frame: StyleBoxTexture


static func size_for(count: int, with_paint: bool = false) -> Vector2:
	return Vector2(count * CHIP_W + (count - 1) * GAP, CHIP_H + (PAINT_H if with_paint else 0.0))


func _ready() -> void:
	_font = UiKit.font()
	_card = GameArt.slice("hud_card", Vector4(100, 22, 34, 22), CHIP_H / 91.0)
	_bar_frame = GameArt.slice("healthbar_frame", Vector4(14, 12, 14, 12), 0.5)


func _draw() -> void:
	var with_paint: bool = world.paint != null
	var h: float = CHIP_H + (PAINT_H if with_paint else 0.0)
	var leader: int = _paint_leader() if with_paint else -1
	var x: float = 0.0
	for b: SimBody in world.bodies:
		_draw_chip(Rect2(x, 0, CHIP_W, h), b)
		if with_paint:
			_draw_coverage(Rect2(x, CHIP_H - 6.0, CHIP_W, PAINT_H), b, b.id == leader)
		x += CHIP_W + GAP


func _paint_leader() -> int:
	var best: int = -1
	var best_cells: int = 0
	for b: SimBody in world.bodies:
		var cells: int = world.paint.cells_owned(b.id)
		if cells > best_cells:
			best_cells = cells
			best = b.id
	return best


func _draw_coverage(r: Rect2, b: SimBody, leading: bool) -> void:
	var accent: Color = CharacterRoster.accent(b.character_id)
	var alpha: float = 1.0 if b.alive else 0.5
	var swatch := Rect2(r.position + Vector2(10, 4), Vector2(50, r.size.y - 10))
	draw_rect(swatch, Color(accent, 0.75 * alpha))
	var pct: float = world.coverage(b) * 100.0
	var text: String = ("%.1f%%" % pct) + ("  TOP" if leading else "")
	var col: Color = UiKit.ACCENT if leading else UiKit.TEXT
	draw_string(_font, r.position + Vector2(72, r.size.y - 6), text, HORIZONTAL_ALIGNMENT_LEFT, CHIP_W - 80, 20, Color(col, alpha))


func _draw_chip(r: Rect2, b: SimBody) -> void:
	var accent: Color = CharacterRoster.accent(b.character_id)
	var alpha: float = 1.0 if b.alive else 0.4
	var icon := Rect2(r.position + Vector2(6, 6), Vector2(58, 58))
	if _card != null:
		# Painted card: the round socket on the left holds the token
		if r.size.y > CHIP_H:
			draw_rect(Rect2(r.position + Vector2(20, CHIP_H - 10), Vector2(r.size.x - 20, r.size.y - CHIP_H + 10)), Color(0.06, 0.08, 0.12, 0.8 * alpha))
		_card.modulate_color = Color(1.3, 1.12, 0.75, alpha) if b == player else Color(1, 1, 1, 0.55 + 0.45 * alpha)
		draw_style_box(_card, Rect2(r.position, Vector2(r.size.x, CHIP_H)))
		icon = Rect2(r.position + Vector2(10, 10), Vector2(50, 50))
	else:
		var bg := Color(0.06, 0.08, 0.12, 0.82 * alpha + 0.1)
		draw_rect(r, bg)
		if b == player:
			draw_rect(r, Color(UiKit.ACCENT, alpha), false, 3.0)
	draw_texture_rect(CharacterRoster.texture(b.character_id), icon, false, Color(1, 1, 1, alpha))
	var name_text: String = "YOU" if b == player else b.display_name
	draw_string(_font, r.position + Vector2(72, 28), name_text, HORIZONTAL_ALIGNMENT_LEFT, CHIP_W - 84, 20, Color(UiKit.ACCENT if b == player and _card != null else accent, alpha))
	var bar := Rect2(r.position + Vector2(72, 40), Vector2(CHIP_W - 88, 14))
	draw_rect(bar, Color(0, 0, 0, 0.7))
	var ratio: float = b.health_ratio()
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(UiKit.health_color(ratio), alpha))
	if _bar_frame != null:
		_bar_frame.modulate_color = Color(1, 1, 1, alpha)
		draw_style_box(_bar_frame, bar.grow(3.0))
	if not b.alive:
		draw_line(icon.position, icon.end, UiKit.DANGER, 5.0, true)
		draw_line(Vector2(icon.end.x, icon.position.y), Vector2(icon.position.x, icon.end.y), UiKit.DANGER, 5.0, true)
