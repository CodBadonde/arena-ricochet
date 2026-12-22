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
## "win" is the one line that tells the modes apart; "text" is the detail;
## "arena" is the arena its live window shows. Paint Brawl was dropped (D-033).
const MODES: Array[Dictionary] = [
	{"mode": GameSettings.PAINT_OFF, "name": "ELIMINATION", "color": Color("ff5a4f"), "arena": "lava_forge",
		"win": "LAST ONE STANDING WINS", "text": "Full damage, no clock. Smash every rival out."},
	{"mode": GameSettings.PAINT_CAPTURE, "name": "CAPTURE", "color": Color("54e38e"), "arena": "stone_ruins",
		"win": "MOST FLOOR AT 0:45 WINS", "text": "Your trail claims floor. Hits are weak, so a knockout win only comes near the clock."},
]

var step: int = Step.MODE
## The fighter page while step 2 is showing (the screenshot tour uses it).
var fighter: CharacterSelect

var _page_holder: Control
var _page: Control
var _pills: Array[Button] = []
var _count_label: Label
var _mode_buttons: Array[Button] = []
var _mode_window: Control
var _mode_index: int = 0

const MODE_COLUMN: float = 560.0
const WINDOW_RADIUS: int = 34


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
	var page := Control.new()
	_mode_buttons.clear()
	_mode_window = null
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 18)
	left.anchor_bottom = 1.0
	left.offset_right = MODE_COLUMN
	page.add_child(left)
	var group := ButtonGroup.new()
	for i: int in MODES.size():
		var b: Button = _mode_button(MODES[i], group)
		b.pressed.connect(_pick_mode.bind(i))
		left.add_child(b)
		_mode_buttons.append(b)
		UiKit.animate_in(b, 0.05 + 0.08 * i, Vector2(-80, 0), 0.4)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(spacer)
	left.add_child(_option_group("OPPONENTS", _count_controls()))
	var levels: Array = BotBrain.LEVELS.map(func(l: Dictionary) -> String: return String(l["name"]).to_upper())
	var level_buttons: Array[Button] = _choice_buttons(levels, func(i: int) -> void: GameSettings.tuning.bot_difficulty = i)
	level_buttons[clampi(GameSettings.tuning.bot_difficulty, 0, levels.size() - 1)].button_pressed = true
	left.add_child(_option_group("AI SKILL", level_buttons))

	var next: Button = UiKit.primary_button("NEXT", func() -> void: show_step(Step.FIGHTER), 460)
	next.anchor_left = 1.0
	next.anchor_right = 1.0
	next.anchor_top = 1.0
	next.anchor_bottom = 1.0
	next.offset_left = -460
	next.offset_top = -112
	page.add_child(next)

	var current: int = 0
	for i: int in MODES.size():
		if MODES[i]["mode"] == GameSettings.paint_mode:
			current = i
	GameSettings.paint_mode = MODES[current]["mode"]
	_mode_buttons[current].button_pressed = true
	_mode_index = current
	# The window needs the page's final size, so it opens on the next frame
	page.ready.connect(func() -> void:
		await get_tree().process_frame
		if is_instance_valid(page):
			_open_mode_window(page, current, null), CONNECT_ONE_SHOT)
	return page


## A big glowing mode button: name, how you win, one line of detail.
func _mode_button(m: Dictionary, group: ButtonGroup) -> Button:
	var col: Color = m["color"]
	var b := Button.new()
	b.toggle_mode = true
	b.button_group = group
	b.custom_minimum_size = Vector2(MODE_COLUMN, 200)
	var normal: StyleBoxFlat = UiKit.box(Color(UiKit.PANEL, 0.88), 26, Color(col, 0.35), 3)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", normal)
	var lit: StyleBoxFlat = UiKit.box(Color(col.darkened(0.62), 0.96), 26, col.lightened(0.35), 6)
	lit.shadow_color = Color(col, 0.6)
	lit.shadow_size = 26
	b.add_theme_stylebox_override("pressed", lit)
	b.add_theme_stylebox_override("hover_pressed", lit)
	b.set_meta("glow", lit)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(box)
	box.offset_left = 26
	box.offset_right = -20
	var title := UiKit.label(m["name"], 50, col, 12)
	box.add_child(title)
	var win := UiKit.label(m["win"], 26, Color.WHITE, 6)
	box.add_child(win)
	var text := UiKit.label(m["text"], 20, UiKit.TEXT_DIM)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(text)
	for c: Control in [title, win, text]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(box)
	return b


## Breathing glow on the picked mode button.
func _process(_delta: float) -> void:
	if step != Step.MODE or _mode_buttons.is_empty():
		return
	var pulse: float = 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 3.2)
	var lit: StyleBoxFlat = _mode_buttons[_mode_index].get_meta("glow")
	lit.shadow_size = int(18 + 18 * pulse)
	lit.shadow_color.a = 0.45 + 0.35 * pulse


func _pick_mode(i: int) -> void:
	if i == _mode_index or _mode_window == null:
		return
	var from: int = _mode_index
	_mode_index = i
	GameSettings.paint_mode = MODES[i]["mode"]
	var page: Control = _mode_window.get_parent()
	# Old window shrinks back into its own mode button...
	var old: Control = _mode_window
	var old_target: Rect2 = _rect_in(page, _mode_buttons[from])
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = old.create_tween().set_parallel(true)
	tw.tween_property(old, "position", old_target.position, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(old, "scale", Vector2.ONE * old_target.size.y / old.size.y, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(old, "modulate:a", 0.0, 0.26).set_delay(0.06)
	tw.chain().tween_callback(old.queue_free)
	# ...and the new one bursts out of the tapped button.
	_open_mode_window(page, i, _mode_buttons[i])
	Sound.play("launch", 0.5, 1.25)


## Opens the live window for mode `i`; grows it out of `from_button` if given.
func _open_mode_window(page: Control, i: int, from_button: Control) -> void:
	var m: Dictionary = MODES[i]
	var col: Color = m["color"]
	var area := Rect2(MODE_COLUMN + 40, 0, page.size.x - MODE_COLUMN - 40, page.size.y - 130)
	var w: float = minf(area.size.x, area.size.y * 16.0 / 9.0)
	var final := Rect2(area.position + Vector2((area.size.x - w) / 2.0, 0), Vector2(w, w * 9.0 / 16.0))

	# Layers: glow behind, rounded footage clipped to the frame, border in front
	var win := Control.new()
	win.position = final.position
	win.size = final.size
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	page.add_child(win)
	var glow := Panel.new()
	var glow_box: StyleBoxFlat = UiKit.box(Color(col, 0.0), WINDOW_RADIUS, Color(0, 0, 0, 0), 0)
	glow_box.shadow_color = Color(col, 0.55)
	glow_box.shadow_size = 34
	glow.add_theme_stylebox_override("panel", glow_box)
	UiKit.full_rect(glow)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(glow)
	var clip := Panel.new()
	clip.add_theme_stylebox_override("panel", UiKit.box(Color(0.03, 0.04, 0.06, 1.0), WINDOW_RADIUS, Color(0, 0, 0, 0), 0))
	clip.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	UiKit.full_rect(clip)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(clip)

	var holder := SubViewportContainer.new()
	holder.stretch = true
	UiKit.full_rect(holder)
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(holder)
	var vp := SubViewport.new()
	vp.handle_input_locally = false
	vp.gui_disable_input = true
	vp.audio_listener_enable_2d = false
	holder.add_child(vp)
	var live := Match.new()
	live.attract = true
	live.attract_mode = m["mode"]
	live.attract_arena = m["arena"]
	live.attract_bots = 5
	vp.add_child(live)
	var border := Panel.new()
	var frame_box: StyleBoxTexture = GameArt.slice("window_frame", Vector4(48, 48, 48, 48))
	if frame_box != null:
		# Conor's riveted window frame (D-039), lightly tinted with the mode colour
		frame_box.set_expand_margin_all(12.0)
		frame_box.modulate_color = Color.WHITE.lerp(col, 0.3)
		border.add_theme_stylebox_override("panel", frame_box)
	else:
		var border_box: StyleBoxFlat = UiKit.box(Color(0, 0, 0, 0), WINDOW_RADIUS, col, 7)
		border_box.draw_center = false
		border.add_theme_stylebox_override("panel", border_box)
	UiKit.full_rect(border)
	border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	win.add_child(border)

	# Caption strip over the bottom of the footage, and a LIVE tag
	var tag := UiKit.label("●  LIVE  •  " + String(m["name"]), 24, Color.WHITE, 6)
	tag.add_theme_stylebox_override("normal", UiKit.box(Color(col.darkened(0.3), 0.9), 14, Color(1, 1, 1, 0.5), 2))
	tag.position = Vector2(26, 24)
	win.add_child(tag)
	if m["mode"] == GameSettings.PAINT_CAPTURE:
		var clock := CaptureClock.new()
		clock.game = live
		clock.color = col
		clock.position = Vector2(final.size.x / 2.0 - 70, 16)
		clock.size = Vector2(140, 64)
		win.add_child(clock)
	var flash := ColorRect.new()
	flash.color = Color(col.lightened(0.6), 0.85)
	UiKit.full_rect(flash)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(flash)
	var ft: Tween = flash.create_tween()
	ft.tween_interval(0.12 if from_button != null else 0.0)
	ft.tween_property(flash, "color:a", 0.0, 0.45)
	ft.tween_callback(flash.queue_free)

	if from_button != null:
		var start: Rect2 = _rect_in(page, from_button)
		win.position = start.position
		win.scale = Vector2.ONE * start.size.y / final.size.y
		win.modulate.a = 0.2
		var tw: Tween = win.create_tween().set_parallel(true)
		tw.tween_property(win, "position", final.position, 0.5).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(win, "scale", Vector2.ONE, 0.5).set_delay(0.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(win, "modulate:a", 1.0, 0.25).set_delay(0.1)
	else:
		UiKit.animate_in(win, 0.1, Vector2(120, 0), 0.5)
	_mode_window = win


func _rect_in(page: Control, c: Control) -> Rect2:
	var origin: Vector2 = page.get_global_transform().affine_inverse() * c.global_position
	return Rect2(origin, c.size)


## Countdown chip over the Capture window, read from the live demo match.
class CaptureClock:
	extends Control

	var game: Match
	var color: Color = Color.WHITE

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		if game == null or game.world == null:
			return
		var left: float = game.world.time_left()
		if left < 0.0:
			return
		draw_style_box(UiKit.box(Color(0.05, 0.07, 0.1, 0.9), 20, color, 3), Rect2(Vector2.ZERO, size))
		var text: String = "0:%02d" % ceili(left)
		var font: Font = UiKit.font()
		var w: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		draw_string(font, Vector2((size.x - w) / 2.0, 48), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40,
			UiKit.DANGER if left < 10.0 else Color.WHITE)


# --- Step 3: arena -----------------------------------------------------------------

func _arena_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 22)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 26)
	grid.add_theme_constant_override("v_separation", 22)
	grid.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page.add_child(grid)
	var group := ButtonGroup.new()
	var entries: Array = ArenaLayout.ARENAS.duplicate()
	entries.append({"id": "random", "name": "RANDOM"})
	var trap_labels: Array[Label] = []
	for i: int in entries.size():
		var id: String = entries[i]["id"]
		var layout: ArenaLayout = null if id == "random" else ArenaLayout.by_id(id)
		var col: Color = UiKit.ACCENT_2 if layout == null else UiKit.ACCENT
		var card: Button = _card_button(group, col, Vector2(490, 0))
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
		if layout != null:
			var trap_label := UiKit.label(layout.trap_text(), 21, UiKit.GOOD)
			trap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			trap_label.visible = GameSettings.traps_on
			trap_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			trap_labels.append(trap_label)
			box.add_child(trap_label)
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
	var traps: Button = UiKit.button(_traps_text(), func() -> void: pass, 340)
	traps.pressed.connect(func() -> void:
		GameSettings.traps_on = not GameSettings.traps_on
		traps.text = _traps_text()
		for l: Label in trap_labels:
			l.visible = GameSettings.traps_on)
	traps.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bottom.add_child(traps)
	var fight: Button = UiKit.primary_button("FIGHT!", func() -> void:
		GameSettings.save_settings()
		start_requested.emit(), 460)
	bottom.add_child(fight)
	page.add_child(bottom)
	return page


func _traps_text() -> String:
	return "POWER-UPS & CRATES: ON" if GameSettings.traps_on else "POWER-UPS & CRATES: OFF"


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
