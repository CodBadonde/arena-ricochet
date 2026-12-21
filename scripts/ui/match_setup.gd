class_name MatchSetup
extends Control
## The path into a match (D-029), three quick steps that each remember the last
## choice, so a returning player can tap NEXT, NEXT, FIGHT:
##   1 MODE     game mode cards, opponents and AI skill
##   2 FIGHTER  the roster (CharacterSelect)
##   3 ARENA    arena cards with their art and what makes each one different
## BACK (and Android back) steps backwards; the step pills jump to a done step.

signal start_requested
signal back_requested

enum Step { MODE, FIGHTER, ARENA }

const STEP_NAMES: Array[String] = ["MODE", "FIGHTER", "ARENA"]
const MODES: Array[Dictionary] = [
	{"mode": GameSettings.PAINT_OFF, "name": "ELIMINATION", "color": Color("ff5a4f"),
		"text": "Smash everyone else out of the arena. Last fighter standing wins."},
	{"mode": GameSettings.PAINT_ON, "name": "PAINT BRAWL", "color": Color("b06bff"),
		"text": "Your trail paints the floor as you fly. Knockouts still decide the winner."},
	{"mode": GameSettings.PAINT_CAPTURE, "name": "CAPTURE", "color": Color("54e38e"),
		"text": "Race the clock. When time runs out, the survivor with the most floor wins."},
]

var step: int = Step.MODE
## The fighter page while step 2 is showing (the screenshot tour uses it).
var fighter: CharacterSelect

var _page_holder: Control
var _page: Control
var _pills: Array[Button] = []
var _count_label: Label


func _init(first_step: int = Step.MODE) -> void:
	step = first_step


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
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 18)
	margin.add_child(main)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 20)
	header.add_child(UiKit.with_sound(UiKit.button("BACK", go_back, 200), "ui_back"))
	var steps := HBoxContainer.new()
	steps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 12)
	for i: int in STEP_NAMES.size():
		if i > 0:
			var line := ColorRect.new()
			line.color = Color(UiKit.TEXT_DIM, 0.5)
			line.custom_minimum_size = Vector2(40, 4)
			line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			line.mouse_filter = Control.MOUSE_FILTER_IGNORE
			steps.add_child(line)
		var pill := Button.new()
		pill.custom_minimum_size = Vector2(250, 76)
		pill.add_theme_font_size_override("font_size", 28)
		pill.pressed.connect(func() -> void:
			if i < step:
				show_step(i))
		steps.add_child(pill)
		_pills.append(pill)
	header.add_child(steps)
	header.add_child(WalletBar.new(true))
	main.add_child(header)

	_page_holder = Control.new()
	_page_holder.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(_page_holder)
	show_step(step, false)


func show_step(s: int, animate: bool = true) -> void:
	var forward: bool = s >= step
	step = s
	if _page != null:
		_page.queue_free()
	fighter = null
	match step:
		Step.MODE:
			_page = _mode_page()
		Step.FIGHTER:
			fighter = CharacterSelect.new()
			fighter.start_requested.connect(func() -> void: show_step(Step.ARENA))
			_page = fighter
		_:
			_page = _arena_page()
	UiKit.full_rect(_page)
	_page_holder.add_child(_page)
	if animate:
		UiKit.animate_in(_page, 0.0, Vector2(160 if forward else -160, 0), 0.35)
	_update_pills()


## BACK: previous step, or out to the menu from the first one.
func go_back() -> void:
	if step == Step.MODE:
		GameSettings.save_settings()
		back_requested.emit()
	else:
		show_step(step - 1)


func _update_pills() -> void:
	for i: int in _pills.size():
		var pill: Button = _pills[i]
		var col: Color = UiKit.ACCENT if i == step else (UiKit.GOOD if i < step else UiKit.TEXT_DIM)
		pill.text = "%d  %s" % [i + 1, STEP_NAMES[i]]
		var fill: Color = Color(col.darkened(0.55), 0.95) if i == step else Color(UiKit.PANEL, 0.8)
		var box: StyleBoxFlat = UiKit.box(fill, 38, col, 4 if i == step else 2)
		for key: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			pill.add_theme_stylebox_override(key, box)
		for key: String in ["font_color", "font_hover_color", "font_pressed_color", "font_disabled_color"]:
			pill.add_theme_color_override(key, Color.WHITE if i == step else col)
		pill.disabled = i >= step
		pill.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if i < step else Control.CURSOR_ARROW


# --- Step 1: mode ------------------------------------------------------------------

func _mode_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 26)
	var cards := HBoxContainer.new()
	cards.alignment = BoxContainer.ALIGNMENT_CENTER
	cards.add_theme_constant_override("separation", 30)
	cards.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(cards)
	var group := ButtonGroup.new()
	for i: int in MODES.size():
		var m: Dictionary = MODES[i]
		var card: Button = _card_button(group, m["color"], Vector2(540, 0))
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.button_pressed = GameSettings.paint_mode == m["mode"]
		card.pressed.connect(func() -> void: GameSettings.paint_mode = m["mode"])
		var box := VBoxContainer.new()
		box.alignment = BoxContainer.ALIGNMENT_CENTER
		box.add_theme_constant_override("separation", 14)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.full_rect(box)
		box.offset_left = 30
		box.offset_right = -30
		var icon := ModeIcon.new()
		icon.kind = m["mode"]
		icon.color = m["color"]
		icon.custom_minimum_size = Vector2(0, 260)
		box.add_child(icon)
		var title := UiKit.label(m["name"], 46, m["color"], 10)
		title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(title)
		var text := UiKit.label(m["text"], 24, UiKit.TEXT)
		text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(text)
		for c: Control in [icon, title, text]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(box)
		cards.add_child(card)
		UiKit.animate_in(card, 0.05 + 0.07 * i, Vector2(0, 40), 0.4)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 50)
	bottom.add_child(_option_group("OPPONENTS", _count_controls()))
	var levels: Array = BotBrain.LEVELS.map(func(l: Dictionary) -> String: return String(l["name"]).to_upper())
	var level_buttons: Array[Button] = _choice_buttons(levels, func(i: int) -> void: GameSettings.tuning.bot_difficulty = i)
	level_buttons[clampi(GameSettings.tuning.bot_difficulty, 0, levels.size() - 1)].button_pressed = true
	bottom.add_child(_option_group("AI SKILL", level_buttons))
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(spacer)
	var next: Button = UiKit.primary_button("NEXT", func() -> void: show_step(Step.FIGHTER), 460)
	next.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(next)
	page.add_child(bottom)
	return page


# --- Step 3: arena -----------------------------------------------------------------

func _arena_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 22)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 22)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(grid)
	var group := ButtonGroup.new()
	var entries: Array = ArenaLayout.ARENAS.duplicate()
	entries.append({"id": "random", "name": "RANDOM"})
	for i: int in entries.size():
		var id: String = entries[i]["id"]
		var layout: ArenaLayout = null if id == "random" else ArenaLayout.by_id(id)
		var col: Color = UiKit.ACCENT_2 if layout == null else UiKit.ACCENT
		var card: Button = _card_button(group, col, Vector2(560, 0))
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.button_pressed = GameSettings.arena_id == id
		card.pressed.connect(func() -> void: GameSettings.arena_id = id)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 4)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		UiKit.full_rect(box)
		box.offset_left = 14
		box.offset_right = -14
		box.offset_top = 14
		box.offset_bottom = -10
		var thumb: Control
		if layout != null:
			var tr := TextureRect.new()
			tr.texture = load(layout.background_path)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			thumb = tr
		else:
			var q := UiKit.label("?", 120, UiKit.ACCENT_2, 14)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			thumb = q
		thumb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		thumb.clip_contents = true
		box.add_child(thumb)
		var name_label := UiKit.label(String(entries[i]["name"]), 32, col, 8)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(name_label)
		var trait_label := UiKit.label("Surprise me" if layout == null else layout.trait_text(), 21, UiKit.TEXT_DIM)
		trait_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(trait_label)
		for c: Control in [thumb, name_label, trait_label]:
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(box)
		grid.add_child(card)
		UiKit.animate_in(card, 0.04 + 0.05 * i, Vector2(0, 40), 0.4)

	var bottom := HBoxContainer.new()
	bottom.add_theme_constant_override("separation", 30)
	var summary := UiKit.label(_summary(), 26, UiKit.TEXT_DIM)
	summary.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	summary.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	bottom.add_child(summary)
	var fight: Button = UiKit.primary_button("FIGHT!", func() -> void:
		GameSettings.save_settings()
		start_requested.emit(), 460)
	bottom.add_child(fight)
	page.add_child(bottom)
	return page


func _summary() -> String:
	var mode_name: String = "ELIMINATION"
	for m: Dictionary in MODES:
		if m["mode"] == GameSettings.paint_mode:
			mode_name = m["name"]
	var level: String = String(BotBrain.LEVELS[clampi(GameSettings.tuning.bot_difficulty, 0, 2)]["name"]).to_upper()
	return "%s  •  %s  vs  %d %s BOT%s" % [mode_name, CharacterRoster.display_name(GameSettings.player_character),
		GameSettings.opponent_count, level, "S" if GameSettings.opponent_count > 1 else ""]


# --- Shared bits --------------------------------------------------------------------

## A big selectable card (toggle button) tinted with `col`.
func _card_button(group: ButtonGroup, col: Color, min_size: Vector2) -> Button:
	var card := Button.new()
	card.toggle_mode = true
	card.button_group = group
	card.custom_minimum_size = min_size
	var normal: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.9), 26, Color(col, 0.3), 3)
	card.add_theme_stylebox_override("normal", normal)
	card.add_theme_stylebox_override("hover", normal)
	var picked: StyleBoxFlat = UiKit.box(Color(col.darkened(0.6), 0.95), 26, col.lightened(0.3), 6)
	picked.shadow_color = Color(col, 0.5)
	picked.shadow_size = 22
	card.add_theme_stylebox_override("pressed", picked)
	card.add_theme_stylebox_override("hover_pressed", picked)
	return card


func _option_group(title: String, controls: Array) -> Control:
	var group := VBoxContainer.new()
	group.add_theme_constant_override("separation", 6)
	group.size_flags_vertical = Control.SIZE_SHRINK_END
	group.add_child(UiKit.label(title, 22, UiKit.TEXT_DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	for c: Control in controls:
		row.add_child(c)
	group.add_child(row)
	return group


func _count_controls() -> Array:
	_count_label = UiKit.label(str(GameSettings.opponent_count), 46)
	_count_label.custom_minimum_size = Vector2(100, 0)
	_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var minus: Button = UiKit.button("-", _change_count.bind(-1), 110)
	var plus: Button = UiKit.button("+", _change_count.bind(1), 110)
	minus.custom_minimum_size.y = 80
	plus.custom_minimum_size.y = 80
	return [minus, _count_label, plus]


func _change_count(delta: int) -> void:
	GameSettings.opponent_count = clampi(GameSettings.opponent_count + delta, 1, 7)
	_count_label.text = str(GameSettings.opponent_count)


func _choice_buttons(labels: Array, on_pick: Callable) -> Array[Button]:
	var group := ButtonGroup.new()
	var out: Array[Button] = []
	for i: int in labels.size():
		var b := Button.new()
		b.text = labels[i]
		b.toggle_mode = true
		b.button_group = group
		b.custom_minimum_size = Vector2(160, 80)
		b.add_theme_font_size_override("font_size", 26)
		b.pressed.connect(on_pick.bind(i))
		out.append(b)
	return out


## Small animated picture of each mode on its card.
class ModeIcon:
	extends Control

	var kind: int = 0
	var color: Color = Color.WHITE
	var _t: float = 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c: Vector2 = size / 2.0
		var r: float = minf(size.y * 0.24, 62.0)
		match kind:
			GameSettings.PAINT_OFF:
				# Two tokens colliding with an impact burst
				var gap: float = r * (1.15 + 0.25 * sin(_t * 4.0))
				draw_circle(c - Vector2(gap, 0), r, color)
				draw_circle(c + Vector2(gap, 0), r, Color("3fd0ff"))
				for i: int in 8:
					var a: float = TAU * i / 8.0 + 0.2
					var d := Vector2.from_angle(a)
					draw_line(c + d * r * 0.4, c + d * r * (1.0 + 0.3 * sin(_t * 8.0)), Color("ffc23d"), 6.0)
			GameSettings.PAINT_ON:
				# A token dragging a painted trail
				var pts := PackedVector2Array()
				for i: int in 30:
					var x: float = -size.x * 0.32 + i * size.x * 0.022
					pts.append(c + Vector2(x, sin(i * 0.35 + _t * 2.0) * r * 0.8))
				draw_polyline(pts, Color(color, 0.85), r * 0.9, true)
				draw_circle(pts[pts.size() - 1], r, color.lightened(0.3))
			_:
				# A painted grid with a ticking clock
				var cell: float = r * 0.7
				for gx: int in 5:
					for gy: int in 3:
						var owned: bool = (gx + gy * 2) % 3 != 0
						var p: Vector2 = c + Vector2((gx - 2.5) * cell * 1.1 - r, (gy - 1.5) * cell * 1.1)
						draw_rect(Rect2(p, Vector2(cell, cell)), Color(color, 0.85) if owned else Color(1, 1, 1, 0.12))
				var clock: Vector2 = c + Vector2(r * 2.3, 0)
				draw_circle(clock, r, Color("eef3ff"))
				draw_arc(clock, r, 0.0, TAU, 40, color.darkened(0.3), 5.0)
				draw_line(clock, clock + Vector2.from_angle(_t * 2.0 - PI / 2.0) * r * 0.8, Color("11161f"), 5.0)
