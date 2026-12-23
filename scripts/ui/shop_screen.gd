class_name ShopScreen
extends Control
## Spend Coins on characters, skins, titles and avatar borders (Phase A: no real
## money). Gem packs are listed as "coming later" so the plan is visible.

signal back_requested
signal tab_picked(id: String)

const TABS: Array[String] = ["HEROES", "SKINS", "TITLES", "BORDERS", "GEMS"]
## Planned packs (docs/ECONOMY.md); not purchasable in Phase A.
const GEM_PACKS: Array = [["$0.99", 100], ["$4.99", 550], ["$9.99", 1300], ["$19.99", 2700], ["$49.99", 7000], ["$99.99", 15000]]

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
	add_child(UiKit.dim_layer(0.72))

	var margin: MarginContainer = UiKit.safe_margin()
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

	PlayerProfile.refresh()
	_tab_buttons[0].button_pressed = true
	_show_tab(0)
	UiKit.animate_in(main, 0.05, Vector2(0, 40))
	LobbyTabs.attach(self, margin, "shop", func(id: String) -> void: tab_picked.emit(id))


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
			_build_skins()
		2:
			_build_titles()
		3:
			_build_borders()
		4:
			_build_gems()


func _grid(columns: int) -> GridContainer:
	var grid := GridContainer.new()
	grid.columns = columns
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_content.add_child(grid)
	return grid


## One coloured heading and grid per rarity, best first. Inside a rarity, lower
## `rank` comes first and ties keep their order.
func _by_rarity(ids: Array[String], columns: int, rarity_of: Callable, rank: Callable, is_owned: Callable, make: Callable) -> void:
	for i: int in range(EconomyCatalog.RARITIES.size() - 1, -1, -1):
		var rarity: String = EconomyCatalog.RARITIES[i]
		var group: Array[String] = ids.filter(func(id: String) -> bool: return rarity_of.call(id) == rarity)
		if group.is_empty():
			continue
		group.sort_custom(func(a: String, b: String) -> bool:
			return rank.call(a) < rank.call(b) if rank.call(a) != rank.call(b) else ids.find(a) < ids.find(b))
		var heading := UiKit.label("%s   %d / %d" % [rarity, group.filter(is_owned).size(), group.size()], 38, EconomyCatalog.RARITY_COLORS[rarity], 8)
		heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_content.add_child(heading)
		var grid := _grid(columns)
		for id: String in group:
			grid.add_child(make.call(id))


## The normal price, crossed out.
func _old_price(cost: int, font_size: int) -> Label:
	var l := UiKit.label(UiKit.thousands(cost), font_size, UiKit.TEXT_DIM, 4)
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var line := ColorRect.new()
	line.color = UiKit.DANGER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.set_anchors_preset(Control.PRESET_HCENTER_WIDE)
	line.offset_left = -6
	line.offset_right = 6
	line.offset_top = -2
	line.offset_bottom = 3
	l.add_child(line)
	return l


## "10% OFF" on a bright tag.
func _deal_tag(font_size: int) -> Label:
	var l := UiKit.label("%d%% OFF" % EconomyCatalog.HERO_OF_DAY_DISCOUNT, font_size, Color.WHITE, 6)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var tag: StyleBoxFlat = UiKit.box(UiKit.DANGER, 12, Color.WHITE, 3)
	tag.content_margin_left = 16
	tag.content_margin_right = 16
	tag.content_margin_top = 2
	tag.content_margin_bottom = 2
	l.add_theme_stylebox_override("normal", tag)
	return l


func _note(text: String) -> void:
	_content.add_child(UiKit.label(text, 26, UiKit.ACCENT_2))


func _small_button(text: String, callback: Callable, enabled: bool = true, primary: bool = false) -> Button:
	var b: Button = UiKit.primary_button(text, callback, 240) if primary else UiKit.button(text, callback, 240)
	b.custom_minimum_size.y = 72
	b.add_theme_font_size_override("font_size", 26)
	b.disabled = not enabled
	return b


func _bought(reward: Dictionary) -> void:
	_show_tab(_tab)
	RewardReveal.open(self, [reward] as Array[Dictionary])


# --- Characters -----------------------------------------------------------------

func _build_characters() -> void:
	var p: PlayerProgress = PlayerProfile.data
	if p.is_deal(p.hero_of_day):
		_content.add_child(_featured(p.hero_of_day))
	elif p.hero_of_day != "":
		_note("You own today's hero of the day. A new one comes tomorrow, %d%% off." % EconomyCatalog.HERO_OF_DAY_DISCOUNT)
	_note("Every hero can be earned with Coins. Rarity sets the look and the price, never the strength.")
	# In each rarity: the ones you can buy, then the level road, then what you own
	var rank := func(id: String) -> int: return 100 if p.is_owned(id) else EconomyCatalog.road_level(id)
	_by_rarity(CharacterRoster.ids(), 6, EconomyCatalog.rarity, rank, p.is_owned, _fighter_card)


## The spotlight at the top of the shop: a big pose, what the fighter does and
## one button.
func _featured(id: String) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var accent: Color = CharacterRoster.accent(id)
	var rarity: String = EconomyCatalog.rarity(id)
	var card := PanelContainer.new()
	card.name = "HeroOfDay"
	card.custom_minimum_size.y = 400
	card.add_theme_stylebox_override("panel", UiKit.framed_box(accent, 0.8, 0.3))
	card.clip_contents = true
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 40)
	card.add_child(row)
	var stage := HeroStage.new()
	stage.custom_minimum_size = Vector2(520, 370)
	row.add_child(stage)
	stage.set_character(id, true)
	var text := VBoxContainer.new()
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text.alignment = BoxContainer.ALIGNMENT_CENTER
	text.add_theme_constant_override("separation", 6)
	row.add_child(text)
	text.add_child(UiKit.label("HERO OF THE DAY", 26, UiKit.ACCENT_2, 6))
	text.add_child(UiKit.label(CharacterRoster.display_name(id), 84, accent.lightened(0.5), 16))
	text.add_child(UiKit.label("%s  •  %s" % [rarity, CharacterRoster.role(id).to_upper()], 26, EconomyCatalog.RARITY_COLORS[rarity], 5))
	var ability := HBoxContainer.new()
	ability.add_theme_constant_override("separation", 18)
	ability.add_child(GameArt.rect(GameArt.ability_icon(id), Vector2(104, 104)))
	var what := VBoxContainer.new()
	what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	what.alignment = BoxContainer.ALIGNMENT_CENTER
	what.add_theme_constant_override("separation", 0)
	what.add_child(UiKit.label(CharacterAbility.display_name(id).to_upper(), 30, accent.lightened(0.35), 6))
	var desc := UiKit.label(CharacterAbility.text(id), 24, UiKit.TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	what.add_child(desc)
	ability.add_child(what)
	text.add_child(ability)
	var buy_box := VBoxContainer.new()
	buy_box.alignment = BoxContainer.ALIGNMENT_CENTER
	buy_box.custom_minimum_size.x = 400
	row.add_child(buy_box)
	var cost: int = p.hero_price(id)
	buy_box.add_child(_deal_tag(44))
	buy_box.add_child(_old_price(EconomyCatalog.price(id), 36))
	var price: HBoxContainer = UiKit.currency(cost, false, 52, UiKit.COIN)
	buy_box.add_child(price)
	var buy: Button = UiKit.primary_button("UNLOCK", func() -> void:
		if PlayerProfile.unlock(id):
			_bought({"kind": "fighter", "id": id}), 380, UiKit.GOOD)
	buy.disabled = p.coins < cost
	buy_box.add_child(buy)
	if p.coins < cost:
		buy_box.add_child(UiKit.progress_bar(float(p.coins) / float(cost), UiKit.COIN, 16))
		var need := UiKit.label("%s MORE COINS TO GO" % UiKit.thousands(cost - p.coins), 22, UiKit.TEXT, 4)
		need.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		buy_box.add_child(need)
	return card


## A fighter in Conor's rarity frame, like the roster tiles.
func _fighter_card(id: String) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var rarity: String = EconomyCatalog.rarity(id)
	var owned: bool = p.is_owned(id)
	var road: int = EconomyCatalog.road_level(id)
	var box := VBoxContainer.new()
	box.name = "Card_" + id
	box.add_theme_constant_override("separation", 8)
	var tile := Control.new()
	tile.custom_minimum_size = Vector2(264, 316)
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(tile)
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
	tile.add_child(art)
	var frame: TextureRect = GameArt.rect(GameArt.card_frame(rarity))
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	UiKit.full_rect(frame)
	tile.add_child(frame)
	var n := UiKit.label(CharacterRoster.display_name(id), 30, Color.WHITE, 8)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.place(n, Vector2(0, 1), Vector2(0, -62), Vector2(264, 40))
	tile.add_child(n)
	if p.is_trial(id):
		var trial := UiKit.label("FREE THIS WEEK", 18, UiKit.GOOD, 6)
		trial.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		UiKit.place(trial, Vector2(0, 0), Vector2(0, 20), Vector2(264, 28))
		tile.add_child(trial)
	if owned:
		box.add_child(_small_button("OWNED", func() -> void: pass, false))
	elif road > 0:
		art.modulate = Color(0.7, 0.7, 0.75)
		box.add_child(_small_button("LEVEL %d" % road, func() -> void: pass, false))
	else:
		var cost: int = p.hero_price(id)
		if p.is_deal(id):
			var tag: Label = _deal_tag(24)
			UiKit.place(tag, Vector2(1, 0), Vector2(-142, 6), Vector2(140, 40))
			tile.add_child(tag)
		var buy: Button = _small_button(UiKit.thousands(cost), func() -> void:
			if PlayerProfile.unlock(id):
				_bought({"kind": "fighter", "id": id}), p.coins >= cost, true)
		buy.icon = UiKit.coin_texture()
		buy.expand_icon = true
		buy.add_theme_constant_override("icon_max_width", 44)
		box.add_child(buy)
	return box


# --- Skins ------------------------------------------------------------------------

## In each rarity, skins for heroes you own come first.
func _build_skins() -> void:
	_note("New looks for your heroes, in menus and in battle. Skins never change stats.")
	var p: PlayerProgress = PlayerProfile.data
	var rank := func(id: String) -> int: return 0 if p.is_owned(SkinCatalog.entry(id)["hero"]) else 1
	_by_rarity(SkinCatalog.available(), 5, SkinCatalog.rarity, rank, p.has_item, _skin_card)


func _skin_card(id: String) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var hero: String = SkinCatalog.entry(id)["hero"]
	var rarity: String = SkinCatalog.rarity(id)
	var tint: Color = EconomyCatalog.RARITY_COLORS[rarity]
	var card := ProgressScreen._card(tint)
	card.name = "Card_" + id
	card.custom_minimum_size = Vector2(336, 0)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	card.add_child(box)
	var picture := Control.new()
	picture.custom_minimum_size.y = 330
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(picture)
	var art: TextureRect = GameArt.rect(GameArt.pose(hero, id))
	UiKit.full_rect(art)
	picture.add_child(art)
	var token: TextureRect = GameArt.rect(GameArt.token_icon(hero, id))
	UiKit.place(token, Vector2(1, 1), Vector2(-138, -166), Vector2(146, 146))
	picture.add_child(token)
	var in_battle := UiKit.label("IN BATTLE", 18, UiKit.TEXT, 5)
	in_battle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(in_battle, Vector2(1, 1), Vector2(-138, -26), Vector2(146, 26))
	picture.add_child(in_battle)
	for line: Array in [[SkinCatalog.display_name(id), 32, Color.WHITE], ["%s  •  %s" % [CharacterRoster.display_name(hero), rarity], 20, tint]]:
		var l := UiKit.label(line[0], line[1], line[2], 6)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var open := func() -> void: _open_skin(id)
	if p.skin_of(hero) == id:
		row.add_child(_small_button("WEARING", open))
	elif p.has_item(id):
		row.add_child(_small_button("WEAR", func() -> void:
			PlayerProfile.wear_skin(hero, id)
			_show_tab(_tab)))
	elif not p.is_owned(hero):
		row.add_child(_small_button("VIEW", open))
	else:
		var buy: Button = _small_button(UiKit.thousands(SkinCatalog.price(id)), open, true, true)
		buy.icon = UiKit.coin_texture()
		buy.expand_icon = true
		buy.add_theme_constant_override("icon_max_width", 44)
		row.add_child(buy)
	return card


func _open_skin(id: String) -> void:
	var popup := SkinPopup.new(id)
	popup.closed.connect(func(bought: bool) -> void:
		if bought:
			_bought({"kind": "skin", "item": id})
		else:
			_show_tab(_tab))
	add_child(popup)


# --- Titles ------------------------------------------------------------------------

## The ones for sale, then every one that is earned with how far along you are,
## each best rarity first.
func _build_titles() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var sold: Array[String] = []
	var earned: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of("title"):
		if int(entry.get("price", 0)) > 0:
			sold.append(entry["id"])
		elif not entry.get("default", false):
			earned.append(entry["id"])
	_note("FOR SALE  •  show off your Coins")
	_title_grid(TitleCard.sorted(sold), 4, 424)
	var got: int = earned.filter(p.has_item).size()
	_note("EARNED  •  never sold  •  %d of %d  •  Easy bots and private rooms don't count for the hardest ones" % [got, earned.size()])
	_title_grid(TitleCard.sorted(earned), 3, 570)


func _title_grid(ids: Array[String], columns: int, width: float) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var grid := _grid(columns)
	for id: String in ids:
		var card := ProgressScreen._card(PlayerProgress.title_color(id))
		card.custom_minimum_size = Vector2(width, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 6)
		card.add_child(box)
		TitleCard.fill(box, id)
		var cost: int = int(EconomyCatalog.item(id).get("price", 0))
		var b: Button = null
		if p.title == id:
			b = _small_button("EQUIPPED", func() -> void: pass, false)
		elif p.has_item(id):
			b = _small_button("EQUIP", func() -> void:
				if PlayerProfile.equip(id):
					_show_tab(_tab))
		elif cost > 0:
			b = _small_button(UiKit.thousands(cost), func() -> void:
				if PlayerProfile.buy(id):
					PlayerProfile.equip(id)
					_bought({"kind": "title", "item": id}), p.coins >= cost, true)
		if b != null:
			b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			box.add_child(b)
		grid.add_child(card)


# --- Borders ------------------------------------------------------------

func _build_borders() -> void:
	var p: PlayerProgress = PlayerProfile.data
	_note("Part of your profile. Tap your avatar on the title screen to change it. The best ones are earned, never sold.")
	var ids: Array[String] = []
	for entry: Dictionary in EconomyCatalog.items_of("border"):
		ids.append(entry["id"])
	for id: String in p.owned_of("border"):
		if not id in ids:
			ids.append(id)
	# In each rarity: the ones you can buy, then the ones to earn, then what you own
	var rank := func(id: String) -> int:
		return 1000000 if p.has_item(id) else int(EconomyCatalog.item(id).get("price", 500000))
	_by_rarity(ids, 4, EconomyCatalog.item_rarity, rank, p.has_item, _border_card)


func _border_card(id: String) -> Control:
	var p: PlayerProgress = PlayerProfile.data
	var entry: Dictionary = EconomyCatalog.item(id)
	var owned: bool = p.has_item(id)
	var equipped: bool = id == p.border
	var tint: Color = PlayerProgress.border_color(id)
	var card := ProgressScreen._card(tint)
	card.custom_minimum_size = Vector2(410, 0)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.add_child(_border_preview(id, tint))
	var n := UiKit.label(PlayerProgress.border_name(id), 32, UiKit.readable(tint), 6)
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
	elif SeasonCatalog.is_season_item(id):
		how = "SEASON REWARD"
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
				_bought({"kind": "border", "item": id}), p.coins >= cost, true))
	else:
		button_row.add_child(_small_button("LOCKED", func() -> void: pass, false))
	return card


# --- Gems --------------------------------------------------------------------------

func _build_gems() -> void:
	_note("Gem packs arrive with the Play Store release. Until then Gems come from Ricochet Drops and the season pass.")
	var you := UiKit.currency(PlayerProfile.data.gems, true, 44)
	you.alignment = BoxContainer.ALIGNMENT_BEGIN
	_content.add_child(you)
	var grid := _grid(6)
	for pack: Array in GEM_PACKS:
		var card := ProgressScreen._card(UiKit.GEM)
		card.custom_minimum_size = Vector2(272, 0)
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		card.add_child(box)
		var pile: TextureRect = GameArt.rect(GameArt.ui("gem"), Vector2(150, 140))
		box.add_child(pile)
		box.add_child(UiKit.currency(int(pack[1]), true, 34))
		box.add_child(_small_button(String(pack[0]), func() -> void: pass, false))
		var soon := UiKit.label("COMING LATER", 18, UiKit.TEXT_DIM)
		soon.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(soon)
		grid.add_child(card)
	_note("No loot boxes: everything in the shop shows exactly what you get.")


## The player's avatar inside the border's painted frame (D-039).
func _border_preview(id: String, _tint: Color) -> Control:
	var holder: Control = GameArt.avatar(PlayerProfile.data.avatar_id(), id, 170.0)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	return holder

