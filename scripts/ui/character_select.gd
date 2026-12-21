class_name CharacterSelect
extends Control
## Pick one of the 18 characters and the match options. Left: the roster and
## match options. Right: a stat card for the picked character and START.
## Locked characters (docs/ECONOMY.md) show their price or level; picking one
## turns START into an UNLOCK button. Free-trial characters can be played.

signal start_requested
signal back_requested

var _tiles: Dictionary = {}  # id -> Button
var _card: PanelContainer
var _preview: TokenPreview
var _name_label: Label
var _tagline: Label
var _ability_name: Label
var _grid_scroll: ScrollContainer
var _ability_text: Label
var _bars: Array[StatBar] = []
var _record_values: Dictionary = {}  # field -> Label
var _count_label: Label
var _level_buttons: Array[Button] = []
var _arena_buttons: Array[Button] = []
var _paint_buttons: Array[Button] = []
var _start: Button
var _picked: String = ""
var _badges: Dictionary = {}  # id -> Label
var _rarity_label: Label
var _mastery_label: Label
var _mastery_bar: ProgressBar
var _lock_note: Label


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_03().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.82))
	var shade := TextureRect.new()
	shade.texture = UiKit.gradient_texture([Color(UiKit.BG, 0.0), Color(UiKit.BG, 0.9)], [0.4, 1.0])
	shade.stretch_mode = TextureRect.STRETCH_SCALE
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(shade)
	add_child(shade)

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, 50)
	for side: String in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 30)
	add_child(margin)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 20)
	margin.add_child(main)

	var header := HBoxContainer.new()
	var back: Button = UiKit.with_sound(UiKit.button("BACK", func() -> void: back_requested.emit(), 200), "ui_back")
	header.add_child(back)
	var title := UiKit.label("CHOOSE YOUR FIGHTER", 58, UiKit.ACCENT, 14)
	title.add_theme_color_override("font_outline_color", Color("2a1300"))
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	header.add_child(WalletBar.new(true))
	main.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 34)
	main.add_child(body)

	# Left: roster grid and match options
	var left := VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.add_theme_constant_override("separation", 26)
	body.add_child(left)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var group := ButtonGroup.new()
	var i: int = 0
	for entry: Dictionary in CharacterRoster.CHARACTERS:
		var tile: Button = _make_tile(entry, group)
		grid.add_child(tile)
		_tiles[entry["id"]] = tile
		if i < 18:
			UiKit.animate_in(tile, 0.05 + 0.025 * i, Vector2(0, 30), 0.35)
		i += 1
	# 36 characters: three rows show at once, swipe up and down for the rest
	_grid_scroll = ScrollContainer.new()
	_grid_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_grid_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_SHOW_NEVER
	_grid_scroll.custom_minimum_size = Vector2(6 * 168 + 5 * 14, 3 * 186 + 2 * 14 + 40)
	_grid_scroll.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_grid_scroll.add_child(grid)
	left.add_child(_grid_scroll)

	var options := GridContainer.new()
	options.columns = 2
	options.add_theme_constant_override("h_separation", 40)
	options.add_theme_constant_override("v_separation", 16)
	options.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	options.add_child(_option_group("OPPONENTS", _count_controls()))
	_level_buttons = _choice_buttons(BotBrain.LEVELS.map(func(l: Dictionary) -> String: return String(l["name"]).to_upper()), _set_level)
	options.add_child(_option_group("AI SKILL", _level_buttons))
	var arena_names: Array = ArenaLayout.ARENAS.map(func(a: Dictionary) -> String: return String(a["short"]))
	arena_names.append("RANDOM")
	_arena_buttons = _choice_buttons(arena_names, _set_arena)
	options.add_child(_option_group("ARENA", _arena_buttons, 3))
	_paint_buttons = _choice_buttons(["OFF", "PAINT", "CAPTURE"], _set_paint)
	options.add_child(_option_group("FLOOR PAINT", _paint_buttons))
	left.add_child(options)
	UiKit.animate_in(options, 0.4, Vector2(0, 40))

	# Right: stat card and START
	var right := VBoxContainer.new()
	right.custom_minimum_size.x = 620
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 22)
	body.add_child(right)
	_card = PanelContainer.new()
	_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_child(_card)
	_card.add_child(_build_card())
	_start = UiKit.primary_button("START", _on_start, 620)
	right.add_child(_start)
	UiKit.animate_in(right, 0.15, Vector2(100, 0), 0.5)

	_select(GameSettings.player_character, false)
	_change_count(0)
	_level_buttons[clampi(GameSettings.tuning.bot_difficulty, 0, 2)].button_pressed = true
	var arena_index: int = ArenaLayout.ARENAS.size()
	for a: int in ArenaLayout.ARENAS.size():
		if ArenaLayout.ARENAS[a]["id"] == GameSettings.arena_id:
			arena_index = a
	_arena_buttons[arena_index].button_pressed = true
	_paint_buttons[clampi(GameSettings.paint_mode, 0, 2)].button_pressed = true


func _make_tile(entry: Dictionary, group: ButtonGroup) -> Button:
	var id: String = entry["id"]
	var col: Color = entry["color"]
	var tile := Button.new()
	tile.toggle_mode = true
	tile.button_group = group
	tile.custom_minimum_size = Vector2(168, 186)
	tile.icon = CharacterRoster.texture(id)
	tile.expand_icon = true
	tile.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tile.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	tile.text = entry["name"]
	tile.add_theme_font_size_override("font_size", 22)
	tile.add_theme_constant_override("icon_max_width", 128)
	tile.add_theme_color_override("font_color", col.lightened(0.2))
	tile.add_theme_color_override("font_hover_color", col.lightened(0.2))
	for key: String in ["font_pressed_color", "font_hover_pressed_color"]:
		tile.add_theme_color_override(key, Color.WHITE)
	var normal: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.85), 22, Color(col, 0.25), 2)
	normal.content_margin_top = 12
	normal.content_margin_bottom = 10
	normal.content_margin_left = 10
	normal.content_margin_right = 10
	tile.add_theme_stylebox_override("normal", normal)
	tile.add_theme_stylebox_override("hover", normal)
	var picked: StyleBoxFlat = normal.duplicate()
	picked.bg_color = Color(col.darkened(0.35), 0.95)
	picked.border_color = col.lightened(0.4)
	picked.set_border_width_all(5)
	picked.shadow_color = Color(col, 0.55)
	picked.shadow_size = 18
	tile.add_theme_stylebox_override("pressed", picked)
	tile.add_theme_stylebox_override("hover_pressed", picked)
	tile.pressed.connect(_select.bind(id, true))
	var badge := UiKit.label("", 20, UiKit.TEXT, 6)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.place(badge, Vector2(0.5, 0.0), Vector2(-80, -12), Vector2(160, 30))
	tile.add_child(badge)
	_badges[id] = badge
	_update_tile(id)
	return tile


## Locked tiles are dimmed and show how to get them.
func _update_tile(id: String) -> void:
	var p: PlayerProgress = PlayerProfile.data
	var tile: Button = _tiles.get(id, null)
	var badge: Label = _badges[id]
	badge.visible = true
	if p.is_owned(id):
		badge.visible = false
	elif p.is_trial(id):
		badge.text = "FREE THIS WEEK"
		badge.add_theme_color_override("font_color", UiKit.GOOD)
	elif EconomyCatalog.road_level(id) > 0:
		badge.text = "LEVEL %d" % EconomyCatalog.road_level(id)
		badge.add_theme_color_override("font_color", UiKit.ACCENT_2)
	else:
		badge.text = UiKit.thousands(EconomyCatalog.price(id))
		badge.add_theme_color_override("font_color", UiKit.COIN)
	if tile != null:
		var dim: Color = Color(1, 1, 1) if p.can_play(id) else Color(0.42, 0.42, 0.48)
		for key: String in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_hover_pressed_color", "icon_focus_color"]:
			tile.add_theme_color_override(key, dim)


func _build_card() -> Control:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 6)
	_preview = TokenPreview.new()
	_preview.custom_minimum_size = Vector2(190, 190)
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(_preview)
	_name_label = UiKit.label("", 54, UiKit.ACCENT, 12)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_name_label)
	_tagline = UiKit.label("", 26, UiKit.TEXT)
	_tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_tagline)
	_rarity_label = UiKit.label("", 20, UiKit.TEXT_DIM)
	_rarity_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_rarity_label)
	for stat: String in CharacterRoster.stats("rammer").keys():
		var bar := StatBar.new(stat)
		_bars.append(bar)
		box.add_child(bar)
	_ability_name = UiKit.label("", 24, UiKit.ACCENT, 8)
	_ability_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_ability_name)
	_ability_text = UiKit.label("", 20, UiKit.TEXT)
	_ability_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ability_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_text.custom_minimum_size.x = 420
	box.add_child(_ability_text)

	var record := HBoxContainer.new()
	record.alignment = BoxContainer.ALIGNMENT_CENTER
	record.add_theme_constant_override("separation", 28)
	for field: Array in [["matches", "MATCHES"], ["wins", "WINS"], ["kos", "KOs"], ["kd", "K/D"], ["best_hit", "BEST HIT"]]:
		var cell := VBoxContainer.new()
		cell.add_theme_constant_override("separation", -4)
		var v := UiKit.label("0", 38)
		v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(v)
		var k := UiKit.label(field[1], 18, UiKit.TEXT_DIM)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cell.add_child(k)
		record.add_child(cell)
		_record_values[field[0]] = v
	var mastery_row := HBoxContainer.new()
	mastery_row.add_theme_constant_override("separation", 12)
	_mastery_label = UiKit.label("", 20, UiKit.ACCENT)
	mastery_row.add_child(_mastery_label)
	_mastery_bar = UiKit.progress_bar(0.0, UiKit.ACCENT, 12) as ProgressBar
	_mastery_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mastery_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mastery_row.add_child(_mastery_bar)
	box.add_child(mastery_row)
	var record_title := UiKit.label("YOUR RECORD", 20, UiKit.ACCENT_2)
	record_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var gap2 := Control.new()
	gap2.custom_minimum_size.y = 6
	box.add_child(gap2)
	box.add_child(record_title)
	box.add_child(record)
	return box


## `columns` > 0 wraps the controls into a grid (for long choice lists like arenas).
func _option_group(title: String, controls: Array, columns: int = 0) -> Control:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 6)
	var l := UiKit.label(title, 22, UiKit.TEXT_DIM)
	group.add_child(l)
	var row: Container
	if columns > 0:
		var grid := GridContainer.new()
		grid.columns = columns
		grid.add_theme_constant_override("h_separation", 10)
		grid.add_theme_constant_override("v_separation", 10)
		row = grid
	else:
		row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
	for c: Control in controls:
		row.add_child(c)
	group.add_child(row)
	return group


func _count_controls() -> Array:
	_count_label = UiKit.label("", 46)
	_count_label.custom_minimum_size = Vector2(110, 0)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var minus: Button = UiKit.button("-", _change_count.bind(-1), 120)
	var plus: Button = UiKit.button("+", _change_count.bind(1), 120)
	minus.custom_minimum_size.y = 72
	plus.custom_minimum_size.y = 72
	return [minus, _count_label, plus]


func _choice_buttons(labels: Array, on_pick: Callable) -> Array[Button]:
	var group := ButtonGroup.new()
	var out: Array[Button] = []
	for i: int in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(150, 72)
		b.add_theme_font_size_override("font_size", 24)
		b.pressed.connect(on_pick.bind(i))
		out.append(b)
	return out


func _set_arena(i: int) -> void:
	GameSettings.arena_id = ArenaLayout.ARENAS[i]["id"] if i < ArenaLayout.ARENAS.size() else "random"


## OFF: no paint. PAINT: trails paint the floor, % shown, knockouts still decide.
## CAPTURE: timed match, the survivor with the most floor wins (D-012).
func _set_paint(i: int) -> void:
	GameSettings.paint_mode = i


func _select(id: String, animate: bool = true) -> void:
	_picked = id
	if PlayerProfile.data.can_play(id):
		GameSettings.player_character = id
	(_tiles[id] as Button).button_pressed = true
	if _grid_scroll != null:
		_grid_scroll.ensure_control_visible.call_deferred(_tiles[id])
	_update_start()
	var rarity: String = EconomyCatalog.rarity(id)
	_rarity_label.text = rarity + ("  •  FREE THIS WEEK" if PlayerProfile.data.is_trial(id) else "")
	_rarity_label.add_theme_color_override("font_color", EconomyCatalog.RARITY_COLORS.get(rarity, UiKit.TEXT_DIM))
	var points: int = PlayerProfile.data.mastery_points(id)
	var mlevel: int = EconomyCatalog.mastery_level(points)
	_mastery_label.text = "MASTERY %d" % mlevel
	var lo: int = 0 if mlevel == 0 else EconomyCatalog.MASTERY_LEVELS[mlevel - 1]
	var hi: int = EconomyCatalog.MASTERY_LEVELS[mini(mlevel, EconomyCatalog.MASTERY_LEVELS.size() - 1)]
	_mastery_bar.value = 1.0 if mlevel >= 10 else float(points - lo) / float(maxi(1, hi - lo))
	var accent: Color = CharacterRoster.accent(id)
	_preview.set_character(id)
	_name_label.text = CharacterRoster.display_name(id)
	_name_label.add_theme_color_override("font_color", accent)
	_tagline.text = CharacterRoster.tagline(id)
	_ability_name.text = "%s  •  %s" % [CharacterAbility.display_name(id), CharacterAbility.trigger_name(id)]
	_ability_name.add_theme_color_override("font_color", accent.lightened(0.25))
	_ability_text.text = CharacterAbility.text(id)
	_card.add_theme_stylebox_override("panel", UiKit.panel_box(accent, 0.94))
	var stats: Dictionary = CharacterRoster.stats(id)
	var keys: Array = stats.keys()
	for i: int in _bars.size():
		_bars[i].set_value(stats[keys[i]], accent)
	var record: Dictionary = PlayerStats.for_character(id)
	record["kd"] = "%.1f" % PlayerStats.kd(id)
	for field: String in _record_values.keys():
		(_record_values[field] as Label).text = str(record[field])
	if animate:
		_name_label.pivot_offset = _name_label.size / 2.0
		_name_label.scale = Vector2(1.25, 1.25)
		var tw: Tween = _name_label.create_tween()
		tw.tween_property(_name_label, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _change_count(delta: int) -> void:
	GameSettings.opponent_count = clampi(GameSettings.opponent_count + delta, 1, 7)
	_count_label.text = str(GameSettings.opponent_count)


func _set_level(i: int) -> void:
	GameSettings.tuning.bot_difficulty = i


## START for playable characters; otherwise UNLOCK (Coins) or how to get it.
func _update_start() -> void:
	var p: PlayerProgress = PlayerProfile.data
	var id: String = _picked
	_start.disabled = false
	if p.can_play(id):
		_start.text = "START"
	elif EconomyCatalog.price(id) > 0:
		var cost: int = EconomyCatalog.price(id)
		if p.coins >= cost:
			_start.text = "UNLOCK  •  %s COINS" % UiKit.thousands(cost)
		else:
			_start.text = "NEED %s COINS" % UiKit.thousands(cost)
			_start.disabled = true
	else:
		_start.text = "UNLOCKS AT LEVEL %d" % EconomyCatalog.road_level(id)
		_start.disabled = true
	_start.add_theme_font_size_override("font_size", 46 if _start.text == "START" else 34)


func _on_start() -> void:
	if PlayerProfile.data.can_play(_picked):
		start_requested.emit()
		return
	if PlayerProfile.unlock(_picked):
		Sound.play("victory", 0.7)
		Haptics.pulse(80, 0.8)
		_update_tile(_picked)
		_select(_picked, true)

