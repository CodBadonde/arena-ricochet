class_name SeatCard
extends Control
## One seat in the online lobby (D-040): empty seats pulse while the game looks
## for someone, and a player pops in with their fighter, and under it their own
## avatar, border, name and title (D-062).

var who: Dictionary = {}  # {"name", "character", "look", "you", "host", "bot"}; empty = free seat
var empty_text: String = "SEARCHING"

var _t: float = 0.0
var _pop: float = 0.0  # 1 -> 0 after someone sits down


func _init() -> void:
	custom_minimum_size = Vector2(230, 210)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


func set_player(info: Dictionary) -> void:
	if info == who:
		return
	var joined: bool = not info.is_empty() and str(info.get("name", "")) != str(who.get("name", ""))
	who = info
	if joined:
		_pop = 1.0
		Sound.play("ui_confirm", 0.6)


func _process(delta: float) -> void:
	_t += delta
	_pop = maxf(0.0, _pop - delta * 2.8)
	queue_redraw()


func _draw() -> void:
	var font: Font = UiKit.font()
	var k: float = 1.0 + 0.12 * sin(_pop * PI)
	draw_set_transform(size / 2.0 * (1.0 - k), 0.0, Vector2.ONE * k)
	var r := Rect2(Vector2.ZERO, size)
	if who.is_empty():
		var pulse: float = 0.5 + 0.5 * sin(_t * 3.0 - position.x * 0.004)
		draw_style_box(UiKit.box(Color(UiKit.BG, 0.6), 20, Color(UiKit.ACCENT_2, 0.2 + 0.35 * pulse), 3), r)
		draw_string(font, Vector2(0, size.y * 0.5 + 16.0), "?", HORIZONTAL_ALIGNMENT_CENTER, size.x, 84, Color(1, 1, 1, 0.12 + 0.18 * pulse))
		draw_string(font, Vector2(0, size.y - 24.0), empty_text, HORIZONTAL_ALIGNMENT_CENTER, size.x, 22, Color(UiKit.TEXT_DIM, 0.6 + 0.4 * pulse))
		return
	var bot: bool = who.get("bot", false)
	var id: String = str(who.get("character", "rammer"))
	var accent: Color = UiKit.TEXT_DIM if bot else CharacterRoster.accent(id)
	draw_style_box(UiKit.framed_box(accent, 0.55, 0.5), r)
	var look: Dictionary = who.get("look", {})
	var art: Texture2D = GameArt.ui("coach") if bot else GameArt.portrait(id, PlayerLook.skin_for(look, id))
	var foot: float = 78.0 if look.is_empty() else clampf(size.y * 0.24, 84.0, 124.0) + 14.0
	var side: float = minf(size.x - 40.0, size.y - foot)
	var scale_f: float = side / maxf(art.get_width(), art.get_height())
	var s: Vector2 = art.get_size() * scale_f
	draw_circle(Vector2(size.x / 2.0, 16.0 + side / 2.0), side * 0.48, Color(accent, 0.22))
	draw_texture_rect(art, Rect2(Vector2((size.x - s.x) / 2.0, 16.0 + side - s.y), s), false)
	var title: String = str(who.get("name", ""))
	var you: bool = who.get("you", false)
	if look.is_empty():
		var fs: int = UiKit.fit_size(title, 30, size.x - 30.0)
		var y: float = size.y - 36.0
		draw_string_outline(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, 8, Color(0, 0, 0, 0.85))
		draw_string(font, Vector2(0, y), title, HORIZONTAL_ALIGNMENT_CENTER, size.x, fs, UiKit.ACCENT if you else UiKit.TEXT)
		var sub: String = "FILLS THE SEAT" if bot else CharacterRoster.display_name(id)
		draw_string(font, Vector2(0, size.y - 14.0), sub, HORIZONTAL_ALIGNMENT_CENTER, size.x, 18, accent.lightened(0.4))
	else:
		# Which fighter they brought, in the corner away from the HOST and YOU tags
		var fighter: String = CharacterRoster.display_name(id)
		draw_string_outline(font, Vector2(100, 34), fighter, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 116.0, 20, 6, Color(0, 0, 0, 0.8))
		draw_string(font, Vector2(100, 34), fighter, HORIZONTAL_ALIGNMENT_RIGHT, size.x - 116.0, 20, accent.lightened(0.4))
		NamePlate.paint(self, Rect2(8, size.y - foot + 2.0, size.x - 16.0, foot - 10.0), look, title, UiKit.ACCENT if you else UiKit.TEXT)
	var tag: String = "HOST" if who.get("host", false) else ("YOU" if you else "")
	if tag != "":
		var tr := Rect2(12, 12, 82, 32)
		draw_style_box(UiKit.box(UiKit.ACCENT, 10, Color.TRANSPARENT, 0), tr)
		draw_string(font, Vector2(tr.position.x, tr.end.y - 8.0), tag, HORIZONTAL_ALIGNMENT_CENTER, tr.size.x, 21, UiKit.BG)
	if _pop > 0.0:
		draw_style_box(UiKit.box(Color(1, 1, 1, 0.6 * _pop), 20, Color.TRANSPARENT, 0), r)
