class_name TitleCard
extends RefCounted
## What the shop and the profile show for a title (D-074): its name in its
## rarity's colour, how to get it, and how far along you are.

## The narrowest card's room for text.
const TEXT_W: float = 450.0


## Best rarity first; the catalogue's order inside a rarity.
static func sorted(ids: Array[String]) -> Array[String]:
	var out: Array[String] = []
	for i: int in range(EconomyCatalog.RARITIES.size() - 1, -1, -1):
		for id: String in ids:
			if PlayerProgress.title_rarity(id) == EconomyCatalog.RARITIES[i]:
				out.append(id)
	return out


## `with_price` also says what a title for sale costs.
static func fill(box: VBoxContainer, id: String, with_price: bool = false) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var rarity: String = PlayerProgress.title_rarity(id)
	_line(box, PlayerProgress.title_text(id), 28, PlayerProgress.title_color(id), 5)
	var how: String = PlayerProgress.look_how(id)
	var cost: int = int(EconomyCatalog.item(id).get("price", 0))
	if with_price and cost > 0 and not p.has_item(id):
		how = "%s Coins in the SHOP" % UiKit.thousands(cost)
	var line: String = rarity if how == "" else "%s  •  %s" % [rarity, how]
	if UiKit.fit_size(line, 18, TEXT_W) < 18:
		line = how  # the name's colour already says how rare it is
	_line(box, line, UiKit.fit_size(line, 20, TEXT_W), UiKit.TEXT, 3)
	var goal: Dictionary = p.look_goal(id)
	if p.has_item(id) or goal.is_empty():
		return
	var value: int = mini(int(goal["value"]), int(goal["target"]))
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	var bar: Control = UiKit.progress_bar(float(value) / float(goal["target"]), PlayerProgress.title_color(id), 12)
	bar.custom_minimum_size.x = 230
	bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(bar)
	row.add_child(UiKit.label("%s / %s" % [UiKit.thousands(value), UiKit.thousands(int(goal["target"]))], 18, UiKit.TEXT_DIM))
	box.add_child(row)
	for c: Node in row.find_children("*", "Control", true, false) + row.get_children():
		(c as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE


static func _line(box: VBoxContainer, text: String, font_size: int, color: Color, outline: int) -> void:
	var l: Label = UiKit.label(text, font_size, color, outline)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(l)
