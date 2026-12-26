class_name StatusStrip
extends Control
## Player chips: token, name and health, plus floor coverage in paint modes
## (the leader's is highlighted). Placed clear of the floor (D-040): on wide
## phones they stack down the left and right walls, on 16:9 screens they sit in
## a row on the top wall.

const ROW_CHIP := Vector2(196, 70)
const SIDE_CHIP := Vector2(146, 62)
const PAINT_H: float = 24.0
const GAP: float = 10.0
## Below this many players everyone fits down the left wall.
const LEFT_MAX: int = 5
const TOP: float = 16.0
const SIDE: float = 8.0

var world: SimWorld
var player: SimBody
## Body id -> PlayerLook, for the skins.
var looks: Dictionary = {}
## Set by MatchHud: use the side walls instead of the top row.
var side_layout: bool = false
## Where the right-hand column starts (below the pause button and clock).
var right_top: float = 130.0

var _font: Font
var _shown: Array = []
var _card: StyleBoxTexture  # Conor's HUD card (D-039), null if missing
var _bar_frame: StyleBoxTexture


func _ready() -> void:
	material = Brush.material()
	_font = UiKit.font()
	_card = GameArt.slice("hud_card", Vector4(100, 22, 34, 22), ROW_CHIP.y / 91.0)
	_bar_frame = GameArt.slice("healthbar_frame", Vector4(14, 12, 14, 12), 0.5)


## Room under the health bar for floor coverage or time with the crown.
func _extra() -> float:
	return PAINT_H if world.paint != null or world.crown != null else 0.0


func _chip_size() -> Vector2:
	var s: Vector2 = SIDE_CHIP if side_layout else ROW_CHIP
	return s + Vector2(0, _extra())


## Every chip's place on screen, in body order.
func chip_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	var s: Vector2 = _chip_size()
	var n: int = world.bodies.size()
	if not side_layout:
		var total: float = n * s.x + (n - 1) * GAP
		var x0: float = maxf(8.0, (size.x - total) / 2.0)
		for i: int in n:
			out.append(Rect2(Vector2(x0 + i * (s.x + GAP), 5.0), s))
		return out
	for i: int in n:
		if i < LEFT_MAX:
			out.append(Rect2(Vector2(SIDE, TOP + i * (s.y + GAP)), s))
		else:
			out.append(Rect2(Vector2(size.x - SIDE - s.x, right_top + (i - LEFT_MAX) * (s.y + GAP)), s))
	return out


## Called every frame; draws again only when something on a chip changed.
func refresh() -> void:
	var now: Array = [side_layout, right_top, size]
	for b: SimBody in world.bodies:
		now.append(b.health_ratio())
		now.append(b.alive)
		if world.paint != null:
			now.append(roundi(world.coverage(b) * 1000.0))
		if world.crown != null:
			now.append(floori(b.crown_time * 10.0 + 0.001))
			now.append(world.crown.holder == b.id)
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var leader: int = _paint_leader() if world.paint != null else -1
	var rects: Array[Rect2] = chip_rects()
	for i: int in world.bodies.size():
		_draw_chip(rects[i], world.bodies[i], leader)


func _paint_leader() -> int:
	var best: int = -1
	var best_cells: int = 0
	for b: SimBody in world.bodies:
		var cells: int = world.paint.cells_owned(b.id)
		if cells > best_cells:
			best_cells = cells
			best = b.id
	return best


func _draw_chip(r: Rect2, b: SimBody, leader: int) -> void:
	var accent: Color = CharacterRoster.accent(b.character_id)
	var alpha: float = 1.0 if b.alive else 0.45
	var mine: bool = b == player
	var base_h: float = r.size.y - _extra()
	var icon_s: float = base_h - 20.0
	var icon := Rect2(r.position + Vector2(10, 10), Vector2(icon_s, icon_s))
	var text_x: float = 72.0
	if side_layout:
		icon = Rect2(r.position + Vector2(6, 8), Vector2(46, 46))
		text_x = 58.0
	if side_layout or _card == null:
		var edge: Color = OwnMark.COLOR if mine else accent
		draw_style_box(UiKit.box(Color(0.05, 0.07, 0.12, 0.84 * alpha), 14, Color(edge, (1.0 if mine else 0.65) * alpha), 3 if mine else 2), r)
	else:
		# Painted card: the round socket on the left holds the token
		if r.size.y > base_h:
			draw_rect(Rect2(r.position + Vector2(20, base_h - 10), Vector2(r.size.x - 20, r.size.y - base_h + 10)), Color(0.06, 0.08, 0.12, 0.8 * alpha))
		_card.modulate_color = Color(0.75, 1.1, 1.35, alpha) if mine else Color(1, 1, 1, 0.55 + 0.45 * alpha)
		draw_style_box(_card, Rect2(r.position, Vector2(r.size.x, base_h)))
	var faces: Texture2D = GameArt.token_faces(b.character_id, PlayerLook.skin_for(looks.get(b.id, {}), b.character_id))
	if faces != null:
		draw_texture_rect_region(faces, icon, TokenFace.body_region(faces.get_size(), TokenFace.NORMAL), Color(1, 1, 1, alpha))
	else:
		draw_texture_rect(CharacterRoster.texture(b.character_id), icon, false, Color(1, 1, 1, alpha))

	var text_w: float = r.size.x - text_x - 10.0
	var name_text: String = "YOU" if mine else b.display_name
	var fs: int = 21
	while fs > 13 and _font.get_string_size(name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > text_w:
		fs -= 1
	var name_col: Color = OwnMark.COLOR if mine else accent.lerp(Color.WHITE, 0.65)
	var name_at: Vector2 = r.position + Vector2(text_x, 27)
	draw_string_outline(_font, name_at, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 5, Color(0, 0, 0, 0.8 * alpha))
	draw_string(_font, name_at, name_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(name_col, alpha))
	var bar := Rect2(r.position + Vector2(text_x, 38), Vector2(text_w - 2.0, 13))
	draw_rect(bar, Color(0, 0, 0, 0.7))
	var ratio: float = b.health_ratio()
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * ratio, bar.size.y)), Color(UiKit.health_color(ratio), alpha))
	if _bar_frame != null:
		_bar_frame.modulate_color = Color(1, 1, 1, alpha)
		draw_style_box(_bar_frame, bar.grow(3.0))
	if world.paint != null:
		var leading: bool = b.id == leader
		var y: float = r.end.y - 9.0
		draw_rect(Rect2(r.position.x + 10.0, y - 13.0, text_x - 18.0, 14.0), Color(accent, 0.9 * alpha))
		draw_string(_font, Vector2(r.position.x + text_x, y), "%.1f%%%s" % [world.coverage(b) * 100.0, "  TOP" if leading and not side_layout else ""],
			HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color(UiKit.ACCENT if leading else UiKit.TEXT, alpha))
	if world.crown != null:
		_draw_crown_row(r, b, text_x, alpha)
	if not b.alive:
		Brush.line(self, icon.position, icon.end, UiKit.DANGER, 5.0)
		Brush.line(self, Vector2(icon.end.x, icon.position.y), Vector2(icon.position.x, icon.end.y), UiKit.DANGER, 5.0)


## How close to the win on the crown alone, and the crown itself for its holder.
func _draw_crown_row(r: Rect2, b: SimBody, text_x: float, alpha: float) -> void:
	var goal: float = world.tuning.crown_goal
	var y: float = r.end.y - 9.0
	var holds: bool = world.crown.holder == b.id
	if holds:
		var art: Texture2D = GameArt.ui("crown")
		var w: float = 34.0
		draw_texture_rect(art, Rect2(Vector2(r.position.x + text_x - w - 7.0, y - 20.0), Vector2(w, w * art.get_height() / art.get_width())), false)
	var bar := Rect2(r.position.x + text_x, y - 11.0, r.size.x - text_x - 48.0, 10.0)
	draw_rect(bar, Color(0, 0, 0, 0.7))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(b.crown_time / goal, 0.0, 1.0), bar.size.y)), Color(UiKit.ACCENT, alpha))
	draw_string(_font, Vector2(bar.end.x + 8.0, y), str(floori(b.crown_time + 0.001)), HORIZONTAL_ALIGNMENT_LEFT, -1, 19,
		Color(UiKit.ACCENT if holds else UiKit.TEXT, alpha))
