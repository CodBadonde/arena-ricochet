class_name ShopScreen
extends Control
## Spend Coins on characters, titles and avatar borders (Phase A: no real
## money). Gem packs are listed as "coming later" so the plan is visible.

signal back_requested

const TABS: Array[String] = ["CHARACTERS", "TITLES", "BORDERS", "GEMS"]
## Planned packs (docs/ECONOMY.md); not purchasable in Phase A.
const GEM_PACKS: Array = [["$0.99", 80], ["$4.99", 450], ["$9.99", 950], ["$19.99", 2000], ["$49.99", 5200], ["$99.99", 11000]]

var _content: VBoxContainer
var _scroll: ScrollContainer
var _tab_buttons: Array[Button] = []
var _tab: int = 0


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_03().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.86))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 50)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 18)
	margin.add_child(main)
	main.add_child(UiKit.screen_header("SHOP", func() -> void: back_requested.emit()))

	var tab_row := HBoxContainer.new()
	tab_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tab_buttons = UiKit.tabs(TABS, _show_tab, 300)
	for b: Button in _tab_buttons:
		tab_row.add_child(b)
	main.add_child(tab_row)

	_scroll = ScrollContainer.new()
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	main.add_child(_scroll)
	_content = VBoxContainer.new()
	_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_content.add_theme_constant_override("separation", 14)
	_scroll.add_child(_content)

	_tab_buttons[0].button_pressed = true
	_show_tab(0)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))


func show_tab(index: int) -> void:
	_tab_buttons[index].button_pressed = true
	_show_tab(index)


func _show_tab(index: int) -> void:
	_tab = index
	for c: Node in _content.get_children():
		c.queue_free()
	match index:
		0:
			_build_characters()
		1:
			_build_items("title")
		2:
			_build_items("border")
		3:
			_build_gems()


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(grid)
	return grid


func _note(text: String) -> void:
	_content.add_child(UiKit.label(text, 26, UiKit.ACCENT_2))


func _small_button(text: String, callback: Callable, enabled: bool = true, primary: bool = false) -> Button:
	var b: Button = UiKit.primary_button(text, callback, 240) if primary else UiKit.button(text, callback, 240)
	b.custom_minimum_size.y = 72
	b.add_theme_font_size_override("font_size", 26)
	b.disabled = not enabled
	return b


func _bought() -> void:
	Sound.play("victory", 0.6)
	Haptics.pulse(80, 0.8)
	_show_tab(_tab)


# --- Characters -----------------------------------------------------------------

func _build_characters() -> void:
	var p: PlayerProgress = PlayerProfile.data
	_note("Every character can be earned with Coins. Prices set how rare a character is, not how strong.")
	var grid := _grid(6)
	var ids: Array[String] = CharacterRoster.ids()
	var order: Array[String] = ["STARTER", "ROAD", "RARE", "EPIC", "LEGENDARY"]
	ids.sort_custom(func(a: String, b: String) -> bool:
		var ra: int = order.find(EconomyCatalog.rarity(a))
		var rb: int = order.find(EconomyCatalog.rarity(b))
		return ra < rb if ra != rb else EconomyCatalog.road_level(a) < EconomyCatalog.road_level(b))
	for id: String in ids:
		var rarity: String = EconomyCatalog.rarity(id)
		var card := ProgressScreen._card(EconomyCatalog.RARITY_COLORS[rarity])
		card.custom_minimum_size = Vector2(285, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 4)
		card.add_child(box)
		var icon := TextureRect.new()
		icon.texture = GameArt.portrait(id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.custom_minimum_size = Vector2(0, 110)
		if not p.is_owned(id):
			icon.modulate = Color(0.6, 0.6, 0.65)
		box.add_child(icon)
		var n := UiKit.label(CharacterRoster.display_name(id), 26, CharacterRoster.accent(id), 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(n)
		var r := UiKit.label(rarity + ("  •  TRIAL" if p.is_trial(id) else ""), 18, EconomyCatalog.RARITY_COLORS[rarity])
		r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(r)
		if p.is_owned(id):
			box.add_child(_small_button("OWNED", func() -> void: pass, false))
		elif EconomyCatalog.road_level(id) > 0:
			box.add_child(_small_button("LEVEL %d" % EconomyCatalog.road_level(id), func() -> void: pass, false))
		else:
			var cost: int = EconomyCatalog.price(id)
			box.add_child(_small_button(UiKit.thousands(cost), func() -> void:
				if PlayerProfile.unlock(id):
					_bought(), p.coins >= cost, true))
			var gem_note := UiKit.label("or %d Gems (later)" % EconomyCatalog.gem_price(id), 16, UiKit.TEXT_DIM)
			gem_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(gem_note)
		grid.add_child(card)


# --- Titles and borders ------------------------------------------------------------

func _build_items(type: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	_note("Shown on your fighter card on the home screen. The best ones are earned, never sold.")
	var grid := _grid(4 if type == "border" else 3)
	var ids: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of(type):
		ids.append(entry["id"])
	for id: String in p.owned_of(type):
		if not id in ids:
			ids.append(id)
	for id: String in ids:
		var entry: Dictionary = EconomyCatalog.item(id)
		var owned: bool = p.has_item(id)
		var equipped: bool = id == (p.border if type == "border" else p.title)
		var item_name: String = PlayerProgress.border_name(id) if type == "border" else PlayerProgress.title_text(id)
		var tint: Color = PlayerProgress.border_color(id) if type == "border" else (UiKit.ACCENT if owned else UiKit.PANEL_LIGHT)
		var card := ProgressScreen._card(tint)
		if type == "border":
			var sb: StyleBoxFlat = card.get_theme_stylebox("panel").duplicate()
			sb.set_border_width_all(8)
			sb.border_color = tint
			card.add_theme_stylebox_override("panel", sb)
		card.custom_minimum_size = Vector2(430 if type == "border" else 580, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		if type == "border":
			box.add_child(_border_preview(id, tint))
		var n := UiKit.label(item_name, 32, UiKit.ACCENT if type == "title" else tint.lightened(0.2), 6)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(n)
		var how: String = "OWNED"
		if not owned:
			if entry.has("source"):
				how = "EARN: " + String(entry["source"]).to_upper()
			elif int(entry.get("price", 0)) > 0:
				how = "COINS"
		elif id.begins_with("m"):
			how = "MASTERY REWARD"
		var h := UiKit.label(how, 18, UiKit.TEXT_DIM)
		h.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(h)
		var button_row := HBoxContainer.new()
		button_row.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_child(button_row)
		if equipped:
			button_row.add_child(_small_button("EQUIPPED", func() -> void: pass, false))
		elif owned:
			button_row.add_child(_small_button("EQUIP", func() -> void:
				if PlayerProfile.equip(id):
					_show_tab(_tab)))
		elif int(entry.get("price", 0)) > 0:
			var cost: int = int(entry["price"])
			button_row.add_child(_small_button(UiKit.thousands(cost), func() -> void:
				if PlayerProfile.buy(id):
					PlayerProfile.equip(id)
					_bought(), p.coins >= cost, true))
		else:
			button_row.add_child(_small_button("LOCKED", func() -> void: pass, false))
		grid.add_child(card)


# --- Gems --------------------------------------------------------------------------

func _build_gems() -> void:
	_note("Gem packs arrive with the Play Store release. Until then Gems only come from Ricochet Drops.")
	var you := UiKit.currency(PlayerProfile.data.gems, true, 44)
	you.alignment = BoxContainer.ALIGNMENT_BEGIN
	_content.add_child(you)
	var grid := _grid(6)
	for pack: Array in GEM_PACKS:
		var card := ProgressScreen._card(UiKit.GEM)
		card.custom_minimum_size = Vector2(285, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(box)
		box.add_child(UiKit.currency(int(pack[1]), true, 34))
		box.add_child(_small_button(String(pack[0]), func() -> void: pass, false))
		var soon := UiKit.label("COMING LATER", 18, UiKit.TEXT_DIM)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(soon)
		grid.add_child(card)
	_note("No loot boxes: everything in the shop shows exactly what you get.")


## The player's fighter portrait inside the border's painted frame (D-035).
func _border_preview(id: String, tint: Color) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(170, 170)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var art: TextureRect = GameArt.rect(GameArt.portrait(GameSettings.player_character))
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(art)
	for side: String in ["left", "top"]:
		art.set("offset_" + side, 22)
	for side: String in ["right", "bottom"]:
		art.set("offset_" + side, -22)
	holder.add_child(art)
	var frame: Texture2D = GameArt.frame_for_border(id)
	if frame != null:
		var fr: TextureRect = GameArt.rect(frame)
		fr.stretch_mode = TextureRect.STRETCH_SCALE
		fr.modulate = Color.WHITE.lerp(tint, 0.35)
		UiKit.full_rect(fr)
		holder.add_child(fr)
	else:
		var ring := Panel.new()
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sb: StyleBoxFlat = UiKit.box(Color.TRANSPARENT, 12, tint, 8)
		ring.add_theme_stylebox_override("panel", sb)
		UiKit.full_rect(ring)
		ring.offset_left = 16
		ring.offset_top = 16
		ring.offset_right = -16
		ring.offset_bottom = -16
		holder.add_child(ring)
	return holder

