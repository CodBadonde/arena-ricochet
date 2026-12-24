class_name MatchSetup
extends Control
## What BATTLE! opens (D-061): mode, arena and hero side by side, all remembered
## from last time, and one big button to start. The title screen's picker decides
## whether that is a solo battle, an online quick match or a private room.
## CHANGE HERO swaps the page for the roster (CharacterSelect) and comes back.

## "solo", "online" (quick match) or "private" (open a room).
signal start_requested(kind: String)
## The online screen: joining with a code, Wi-Fi play.
signal rooms_requested
signal back_requested

enum Step { MATCH, FIGHTER }

## "win" is the one line that tells the modes apart; "text" is the detail;
## "arena" is the arena its live window shows. Paint Brawl was dropped (D-033).
const MODES: Array[Dictionary] = [
	{"mode": GameSettings.PAINT_OFF, "name": "ELIMINATION", "color": Color("ff5a4f"), "arena": "lava_forge",
		"win": "LAST ONE STANDING WINS", "text": "Full damage, no clock. Smash every rival out."},
	{"mode": GameSettings.PAINT_CAPTURE, "name": "PAINT CAPTURE", "color": Color("54e38e"), "arena": "stone_ruins",
		"win": "MOST FLOOR PAINTED WINS", "text": "45 seconds. Your trail paints the floor, and hits are weaker."},
]
const TITLES: Dictionary = {"solo": "SOLO BATTLE", "online": "ONLINE BATTLE", "private": "PRIVATE MATCH"}
const START_TEXT: Dictionary = {"solo": "FIGHT!", "online": "FIND MATCH", "private": "CREATE ROOM"}

const ARENA_W: float = 600.0
const HERO_W: float = 380.0
const WINDOW_RADIUS: int = 34

var step: int = Step.MATCH
## The roster while it is showing (the screenshot tour uses it).
var fighter: CharacterSelect

var _kind: String = MainMenu.play_mode()
var _title: Label
var _page_holder: Control
var _light_layer: Control  # the hero's light, behind every panel
var _page: Control
var _count_label: Label
var _mode_buttons: Array[Button] = []
var _mode_text: Label
var _mode_slot: Control  # where the live window goes
var _mode_window: Control
var _mode_index: int = 0


func _init(first_step: int = Step.MATCH) -> void:
	step = first_step


static func mode_name(paint_mode: int) -> String:
	for m: Dictionary in MODES:
		if m["mode"] == paint_mode:
			return m["name"]
	return MODES[0]["name"]


static func arena_name(id: String) -> String:
	for a: Dictionary in ArenaLayout.ARENAS:
		if a["id"] == id:
			return a["name"]
	return "RANDOM ARENA"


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
	_light_layer = Control.new()
	_light_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(_light_layer)
	add_child(_light_layer)

	var margin := MarginContainer.new()
	UiKit.full_rect(margin)
	margin.add_theme_constant_override("margin_top", 28)
	margin.add_theme_constant_override("margin_bottom", 28)
	var fit_sides := func() -> void:
		for side: String in ["left", "right"]:
			margin.add_theme_constant_override("margin_" + side, int(LobbyTabs.side_space(size.x)))
	resized.connect(fit_sides)
	fit_sides.call()
	add_child(margin)
	var main := VBoxContainer.new()
	main.add_theme_constant_override("separation", 14)
	margin.add_child(main)
	var header: Control = UiKit.screen_header("", go_back, true)
	_title = header.get_node("Title")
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
	_mode_buttons.clear()
	_mode_window = null
	_mode_slot = null
	if step == Step.FIGHTER:
		_title.text = "CHOOSE HERO"
		fighter = CharacterSelect.new()
		fighter.confirm_text = "SELECT"
		fighter.start_requested.connect(func() -> void: show_step(Step.MATCH))
		_page = fighter
	else:
		_title.text = TITLES[_kind]
		_page = _match_page()
	UiKit.full_rect(_page)
	_page_holder.add_child(_page)
	if animate:
		UiKit.animate_in(_page, 0.0, Vector2(160 if forward else -160, 0), 0.35)


## BACK: from the roster to the match, from there to the title screen.
func go_back() -> void:
	if step == Step.FIGHTER:
		show_step(Step.MATCH)
	else:
		GameSettings.save_settings()
		back_requested.emit()


func _start() -> void:
	GameSettings.save_settings()
	if PlayerProfile.data.can_play(GameSettings.player_character):
		start_requested.emit(_kind)
	else:
		show_step(Step.FIGHTER)  # its free week has ended


# --- Everything about the match on one page -------------------------------------------

func _match_page() -> Control:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 18)
	var cols := HBoxContainer.new()
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 30)
	page.add_child(cols)
	cols.add_child(_mode_column())
	cols.add_child(_arena_column())
	cols.add_child(_hero_column())
	page.add_child(_bottom_row())
	return page


func _column(title: String, width: float) -> VBoxContainer:
	var col := VBoxContainer.new()
	col.custom_minimum_size.x = width
	col.add_theme_constant_override("separation", 10)
	col.add_child(UiKit.label(title, 28, UiKit.ACCENT_2, 6))
	return col


func _mode_column() -> Control:
	var col: VBoxContainer = _column("MODE", 0.0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	col.add_child(row)
	var group := ButtonGroup.new()
	_mode_index = 0
	for i: int in MODES.size():
		var b: Button = _mode_button(MODES[i], group)
		b.name = "Mode%d" % i
		b.pressed.connect(_pick_mode.bind(i))
		row.add_child(b)
		_mode_buttons.append(b)
		if MODES[i]["mode"] == GameSettings.paint_mode:
			_mode_index = i
	GameSettings.paint_mode = MODES[_mode_index]["mode"]
	_mode_buttons[_mode_index].button_pressed = true
	_mode_text = UiKit.label(MODES[_mode_index]["text"], 24, UiKit.TEXT)
	_mode_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_mode_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mode_text.custom_minimum_size.x = 600  # or it wraps to a tower before the page has a width
	col.add_child(_mode_text)
	_mode_slot = Control.new()
	_mode_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_child(_mode_slot)
	_mode_slot.ready.connect(_open_when_laid_out.bind(_mode_slot), CONNECT_ONE_SHOT)
	return col


## The window needs the page's final size. That is usually there on the next
## frame, but a frame with no physics step in it (every other one on a 120 Hz
## phone) lays the page out later, and the window then opened with no size.
func _open_when_laid_out(slot: Control) -> void:
	await get_tree().process_frame
	while is_instance_valid(slot) and slot == _mode_slot and slot.size.y <= 0.0:
		await get_tree().process_frame
	if is_instance_valid(slot) and slot == _mode_slot:  # still the page on show
		_open_mode_window(_mode_index, null)


## A big glowing mode button: name and how you win.
func _mode_button(m: Dictionary, group: ButtonGroup) -> Button:
	var col: Color = m["color"]
	var b: Button = _card_button(group, col, Vector2(0, 124))
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.set_meta("glow", b.get_theme_stylebox("pressed"))
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiKit.full_rect(box)
	for line: Label in [UiKit.label(m["name"], 38, col, 10), UiKit.label(m["win"], 21, Color.WHITE, 5)]:
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(line)
	b.add_child(box)
	return b


## Breathing glow on the picked mode button.
func _process(_delta: float) -> void:
	if _mode_buttons.is_empty():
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
	_mode_text.text = MODES[i]["text"]
	# Old window shrinks back into its own mode button...
	var old: Control = _mode_window
	var old_target: Rect2 = _rect_in(_mode_slot, _mode_buttons[from])
	old.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw: Tween = old.create_tween().set_parallel(true)
	tw.tween_property(old, "position", old_target.position, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(old, "scale", Vector2.ONE * old_target.size.y / old.size.y, 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(old, "modulate:a", 0.0, 0.26).set_delay(0.06)
	tw.chain().tween_callback(old.queue_free)
	# ...and the new one bursts out of the tapped button.
	_open_mode_window(i, _mode_buttons[i])
	Sound.play("launch", 0.5, 1.25)


## Opens the live window for mode `i`; grows it out of `from_button` if given.
func _open_mode_window(i: int, from_button: Control) -> void:
	var m: Dictionary = MODES[i]
	var col: Color = m["color"]
	var area: Vector2 = _mode_slot.size - Vector2(24, 24)  # room for the frame
	var w: float = minf(area.x, area.y * 16.0 / 9.0)
	var final := Rect2(Vector2(12.0 + (area.x - w) / 2.0, 12.0), Vector2(w, w * 9.0 / 16.0))

	# Layers: glow behind, rounded footage clipped to the frame, border in front
	var win := Control.new()
	win.position = final.position
	win.size = final.size
	win.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mode_slot.add_child(win)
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
	holder.stretch_shrink = 2 if Graphics.is_low() else 1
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
		clock.position = Vector2(final.size.x - 166, 16)
		clock.size = Vector2(140, 64)
		win.add_child(clock)
	var flash := ColorRect.new()
	flash.color = Color(col.lightened(0.3), 0.0 if GameSettings.reduced_motion else 0.5)
	UiKit.full_rect(flash)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip.add_child(flash)
	var ft: Tween = flash.create_tween()
	ft.tween_interval(0.12 if from_button != null else 0.0)
	ft.tween_property(flash, "color:a", 0.0, 0.45)
	ft.tween_callback(flash.queue_free)

	if from_button != null:
		var start: Rect2 = _rect_in(_mode_slot, from_button)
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


# --- Arena and hero ----------------------------------------------------------------

func _arena_column() -> Control:
	var col: VBoxContainer = _column("ARENA" if _kind != "online" else "ARENA  •  YOUR VOTE", ARENA_W)
	var grid := GridContainer.new()
	grid.columns = 2
	grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	col.add_child(grid)
	var about := UiKit.label(_arena_text(), 21, UiKit.TEXT)
	about.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var group := ButtonGroup.new()
	var entries: Array = [{"id": "random", "name": "RANDOM ARENA"}]
	entries.append_array(ArenaLayout.ARENAS)
	for entry: Dictionary in entries:
		var id: String = entry["id"]
		var tint: Color = UiKit.ACCENT_2 if id == "random" else UiKit.ACCENT
		var card: Button = _card_button(group, tint, Vector2.ZERO)
		card.name = "Arena_" + id
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.button_pressed = GameSettings.arena_id == id
		card.pressed.connect(func() -> void:
			GameSettings.arena_id = id
			about.text = _arena_text())
		var thumb: Control
		if id == "random":
			var q := UiKit.label("?", 84, UiKit.ACCENT_2, 14)
			q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			q.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			thumb = q
		else:
			thumb = GameArt.rect(GameArt.arena_thumb(ArenaLayout.by_id(id).background_path))
			(thumb as TextureRect).stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		thumb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		thumb.clip_contents = true
		UiKit.full_rect(thumb)
		thumb.offset_left = 9
		thumb.offset_right = -9
		thumb.offset_top = 9
		thumb.offset_bottom = -38
		card.add_child(thumb)
		var name_label := UiKit.label(entry["name"], 23, Color.WHITE, 6)
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_label.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		name_label.offset_top = -37
		card.add_child(name_label)
		grid.add_child(card)
	col.add_child(about)
	return col


## What the picked arena is like.
func _arena_text() -> String:
	if GameSettings.arena_id == "random":
		return "A different arena each time"
	return ArenaLayout.by_id(GameSettings.arena_id).trait_text()


func _hero_column() -> Control:
	var id: String = GameSettings.player_character
	var accent: Color = CharacterRoster.accent(id)
	var col: VBoxContainer = _column("HERO" if _kind == "solo" else "HERO  •  FIRST CHOICE", HERO_W)
	var stage := HeroStage.new()
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.light_behind(_light_layer)
	col.add_child(stage)
	stage.set_character(id, false, PlayerProfile.skin_of(id))
	var tap := Button.new()
	tap.flat = true
	tap.name = "Hero"
	tap.focus_mode = Control.FOCUS_NONE
	tap.pressed.connect(show_step.bind(Step.FIGHTER))
	UiKit.full_rect(tap)
	stage.add_child(tap)
	var name_label := UiKit.label(CharacterRoster.display_name(id), 48, accent.lightened(0.35), 12)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(name_label)
	var change: Button = UiKit.button("CHANGE HERO", show_step.bind(Step.FIGHTER), HERO_W)
	change.name = "ChangeHero"
	change.custom_minimum_size.y = 80
	change.add_theme_font_size_override("font_size", 28)
	col.add_child(change)
	return col


# --- Opponents and start -------------------------------------------------------------

func _bottom_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	if _kind == "solo":
		row.add_child(_option_group("OPPONENTS", _count_controls()))
		var levels: Array = BotBrain.LEVELS.map(func(l: Dictionary) -> String: return String(l["name"]).to_upper())
		var level_buttons: Array[Button] = _choice_buttons(levels, func(i: int) -> void: GameSettings.tuning.bot_difficulty = i)
		level_buttons[clampi(GameSettings.tuning.bot_difficulty, 0, levels.size() - 1)].button_pressed = true
		row.add_child(_option_group("AI SKILL", level_buttons))
		var traps: Button = UiKit.button(_traps_text(), func() -> void: pass, 150)
		traps.name = "Traps"
		traps.custom_minimum_size.y = 80
		traps.pressed.connect(func() -> void:
			GameSettings.traps_on = not GameSettings.traps_on
			traps.text = _traps_text())
		row.add_child(_option_group("POWER-UPS & CRATES", [traps]))
	else:
		var note := UiKit.label(_online_note(), 24, UiKit.TEXT)
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.custom_minimum_size.x = 700 if _kind == "private" else 300  # as above
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if _kind == "online":
			var sizes: Array[Button] = _choice_buttons(NetProtocol.QUICK_SIZES.map(func(n: int) -> String: return "1V1" if n == 2 else "%d PLAYERS" % n),
				func(i: int) -> void: GameSettings.quick_seats = NetProtocol.QUICK_SIZES[i])
			for i: int in sizes.size():
				sizes[i].name = "Seats%d" % NetProtocol.QUICK_SIZES[i]
			sizes[NetProtocol.QUICK_SIZES.find(NetProtocol.valid_seats(GameSettings.quick_seats))].button_pressed = true
			row.add_child(_option_group("BATTLE", sizes))
		row.add_child(note)
		var rooms: Button = UiKit.button("JOIN WITH A CODE" if _kind == "private" else "ROOMS & WI-FI", func() -> void:
			GameSettings.save_settings()
			rooms_requested.emit(), 400)
		rooms.name = "Rooms"
		rooms.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(rooms)
	var start: Button = UiKit.primary_button(START_TEXT[_kind], _start, 440)
	start.name = "Start"
	start.size_flags_horizontal = Control.SIZE_SHRINK_END | Control.SIZE_EXPAND if _kind == "solo" else Control.SIZE_SHRINK_END
	start.size_flags_vertical = Control.SIZE_SHRINK_END
	row.add_child(start)
	return row


func _online_note() -> String:
	if _kind == "private":
		return "Friends join with your room code." + (" Until our servers open, they need to be on your Wi-Fi." if Online.uses_own_phone() else "")
	if Online.uses_own_phone():
		return "Our servers aren't open yet, so bots take the other seats and your arena is always picked."
	return "8-player wins pay most. Everyone votes for an arena and one vote is drawn."


func _traps_text() -> String:
	return "ON" if GameSettings.traps_on else "OFF"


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
