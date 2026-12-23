class_name HeroTile
extends RefCounted
## A hero in Conor's painted rarity frame with the name below, as the shop and
## MASTERY show them. The art fills the frame, so nothing looks cut off.

const SIZE := Vector2(264, 316)


static func make(id: String, dim: bool = false) -> Control:
	var tile := Control.new()
	tile.custom_minimum_size = SIZE
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var back := Panel.new()
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(back)
	back.offset_left = 14
	back.offset_right = -14
	back.offset_top = 14
	back.offset_bottom = -14
	back.add_theme_stylebox_override("panel", UiKit.box(CharacterRoster.accent(id).darkened(0.6), 14, Color.TRANSPARENT, 0))
	tile.add_child(back)
	var art: TextureRect = GameArt.rect(GameArt.portrait(id))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	art.clip_contents = true
	UiKit.full_rect(art)
	art.offset_left = 22
	art.offset_right = -22
	art.offset_top = 22
	art.offset_bottom = -64
	if dim:
		art.modulate = Color(0.7, 0.7, 0.75)
	tile.add_child(art)
	var frame: TextureRect = GameArt.rect(GameArt.card_frame(EconomyCatalog.rarity(id)))
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	UiKit.full_rect(frame)
	tile.add_child(frame)
	var n := UiKit.label(CharacterRoster.display_name(id), 30, Color.WHITE, 8)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.place(n, Vector2(0, 1), Vector2(0, -62), Vector2(SIZE.x, 40))
	tile.add_child(n)
	return tile
