class_name CharacterSelect
extends Control
## Pick one of the 18 characters, the number of AI opponents and their skill.

signal start_requested
signal back_requested

var _cards: Dictionary = {}  # id -> Button
var _preview: TokenPreview
var _name_label: Label
var _count_label: Label
var _level_buttons: Array[Button] = []
var _arena_buttons: Array[Button] = []
var _paint_buttons: Array[Button] = []


func _ready() -> void:
	UiKit.full_rect(self)
	theme = UiKit.theme()
	var bg := TextureRect.new()
	bg.texture = load(ArenaLayout.arena_01().background_path)
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	UiKit.full_rect(bg)
	add_child(bg)
	add_child(UiKit.dim_layer(0.78))

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 40)
	add_child(margin)

	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 18)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_child(UiKit.button("BACK", func() -> void: back_requested.emit(), 200))
	var title := UiKit.label("CHOOSE YOUR CHARACTER", 56, UiKit.ACCENT, 12)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_child(title)
	var balance := Control.new()
	balance.custom_minimum_size = Vector2(200, 0)
	header.add_child(balance)
	main.add_child(header)

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 30)
	main.add_child(body)

	# Character grid
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var group := ButtonGroup.new()
	for entry: Dictionary in CharacterRoster.CHARACTERS:
		var id: String = entry["id"]
		var card := Button.new()
		card.toggle_mode = true
		card.button_group = group
		card.custom_minimum_size = Vector2(176, 214)
		card.icon = CharacterRoster.texture(id)
		card.expand_icon = true
		card.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		card.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		card.text = entry["name"]
		card.add_theme_font_size_override("font_size", 24)
		card.add_theme_color_override("font_color", entry["color"])
		card.add_theme_color_override("font_pressed_color", UiKit.BG)
		card.add_theme_constant_override("icon_max_width", 150)
		var pressed_box: StyleBoxFlat = (UiKit.theme().get_stylebox("pressed", "Button") as StyleBoxFlat).duplicate()
		pressed_box.bg_color = entry["color"]
		pressed_box.border_color = Color.WHITE
		card.add_theme_stylebox_override("pressed", pressed_box)
		card.add_theme_stylebox_override("hover_pressed", pressed_box)
		card.pressed.connect(_select.bind(id))
		grid.add_child(card)
		_cards[id] = card
	body.add_child(grid)

	# Right column: preview and match options
	var side := PanelContainer.new()
	side.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(side)
	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 14)
	side.add_child(col)

	_preview = TokenPreview.new()
	_preview.custom_minimum_size = Vector2(250, 250)
	_preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(_preview)
	_name_label = UiKit.label("", 54, UiKit.ACCENT, 10)
	_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(_name_label)

	col.add_child(_option_row("OPPONENTS", _count_controls()))
	_level_buttons = _choice_buttons(BotBrain.LEVELS.map(func(l: Dictionary) -> String: return String(l["name"]).to_upper()), _set_level)
	col.add_child(_option_row("AI SKILL", _level_buttons))
	var arena_names: Array = ArenaLayout.ARENAS.map(func(a: Dictionary) -> String: return String(a["name"]).split(" ")[1])
	arena_names.append("RANDOM")
	_arena_buttons = _choice_buttons(arena_names, _set_arena)
	col.add_child(_option_row("ARENA", _arena_buttons))
	_paint_buttons = _choice_buttons(["OFF", "PAINT", "CAPTURE"], _set_paint)
	col.add_child(_option_row("FLOOR PAINT", _paint_buttons))

	var start: Button = UiKit.button("START", func() -> void: start_requested.emit(), 440)
	start.custom_minimum_size.y = 110
	start.add_theme_font_size_override("font_size", 50)
	start.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(start)

	_select(GameSettings.player_character)
	_change_count(0)
	_level_buttons[clampi(GameSettings.tuning.bot_difficulty, 0, 2)].button_pressed = true
	var arena_index: int = ArenaLayout.ARENAS.size()
	for i: int in ArenaLayout.ARENAS.size():
		if ArenaLayout.ARENAS[i]["id"] == GameSettings.arena_id:
			arena_index = i
	_arena_buttons[arena_index].button_pressed = true
	_paint_buttons[clampi(GameSettings.paint_mode, 0, 2)].button_pressed = true


func _option_row(title: String, controls: Array) -> Control:
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	var l := UiKit.label(title, 26, UiKit.TEXT_DIM)
	l.custom_minimum_size.x = 190
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(l)
	for c: Control in controls:
		row.add_child(c)
	return row


func _count_controls() -> Array:
	_count_label = UiKit.label("", 48)
	_count_label.custom_minimum_size = Vector2(80, 0)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var minus: Button = UiKit.button("-", _change_count.bind(-1), 90)
	var plus: Button = UiKit.button("+", _change_count.bind(1), 90)
	minus.custom_minimum_size.y = 80
	plus.custom_minimum_size.y = 80
	return [minus, _count_label, plus]


func _choice_buttons(labels: Array, on_pick: Callable) -> Array[Button]:
	var group := ButtonGroup.new()
	var out: Array[Button] = []
	for i: int in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(150, 76)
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


func _select(id: String) -> void:
	GameSettings.player_character = id
	(_cards[id] as Button).button_pressed = true
	_preview.set_character(id)
	_name_label.text = CharacterRoster.display_name(id)
	_name_label.add_theme_color_override("font_color", CharacterRoster.accent(id))


func _change_count(delta: int) -> void:
	GameSettings.opponent_count = clampi(GameSettings.opponent_count + delta, 1, 7)
	_count_label.text = str(GameSettings.opponent_count)


func _set_level(i: int) -> void:
	GameSettings.tuning.bot_difficulty = i
