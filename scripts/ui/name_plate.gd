class_name NamePlate
extends RefCounted
## A player as others see them (D-062): avatar in its border, then name and
## title. Painted, for screens that draw themselves (lobby seats, podium).


static func paint(on: CanvasItem, box: Rect2, look: Dictionary, player_name: String, name_color: Color) -> void:
	var font: Font = UiKit.font()
	on.draw_style_box(UiKit.box(Color(UiKit.BG, 0.88), 14, Color(1, 1, 1, 0.12), 2), box)
	var side: float = box.size.y
	GameArt.draw_avatar(on, look, Rect2(box.position, Vector2(side, side)))
	var left: float = box.position.x + side + 4.0
	var room: float = box.end.x - 10.0 - left
	var title: String = PlayerLook.title_of(look)
	var name_size: int = UiKit.fit_size(player_name, int(side * 0.36), room)
	var title_size: int = UiKit.fit_size(title, int(side * 0.25), room, 11)
	var gap: float = side * 0.1
	var tall: float = name_size * 0.72 + (gap + title_size * 0.72 if title != "" else 0.0)
	var y: float = box.get_center().y - tall / 2.0 + name_size * 0.72
	on.draw_string(font, Vector2(left, y), player_name, HORIZONTAL_ALIGNMENT_LEFT, room, name_size, name_color)
	if title != "":
		on.draw_string(font, Vector2(left, y + gap + title_size * 0.72), title, HORIZONTAL_ALIGNMENT_LEFT, room, title_size, PlayerProgress.title_color(String(look["title"])))
