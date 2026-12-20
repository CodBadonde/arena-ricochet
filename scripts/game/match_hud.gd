class_name MatchHud
extends CanvasLayer
## In-match interface: player status strip, pause button, countdown and
## messages, knockout feed, pause menu, "you're out" panel and results.

var game: Match

var _root: Control
var _status: StatusStrip
var _center_label: Label
var _hint: Label
var _feed: VBoxContainer
var _debug: Label
var _timer: Label
var _overlay: Control
var _results_shown: bool = false
var _player_out_shown: bool = false
var _message_tween: Tween


func _ready() -> void:
	layer = 5
	_root = UiKit.full_rect(Control.new())
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)

	_status = StatusStrip.new()
	_status.world = game.world
	_status.player = game.player
	var strip_size: Vector2 = StatusStrip.size_for(game.world.bodies.size(), game.world.paint != null)
	UiKit.place(_status, Vector2(0.5, 0.0), Vector2(-strip_size.x / 2.0, 6), strip_size)
	_status.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_status)

	var pause := Button.new()
	pause.text = "II"
	pause.custom_minimum_size = Vector2(96, 96)
	UiKit.place(pause, Vector2(1.0, 0.0), Vector2(-124, 14), Vector2(100, 100))
	pause.pressed.connect(open_pause_menu)
	_root.add_child(pause)

	# Capture clock sits under the pause button, clear of the arena floor
	_timer = UiKit.label("", 38, UiKit.TEXT, 10)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_timer, Vector2(1.0, 0.0), Vector2(-194, 130), Vector2(180, 110))
	_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer.visible = game.world.time_limit > 0.0
	_root.add_child(_timer)

	_center_label = UiKit.label("", 180, UiKit.TEXT, 24)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.full_rect(_center_label)
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_center_label)

	_hint = UiKit.label("Touch anywhere for the joystick, pull back to aim, release to launch", 30, UiKit.TEXT, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_hint, Vector2(0.5, 1.0), Vector2(-700, -150), Vector2(1400, 50))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)

	_feed = VBoxContainer.new()
	_feed.position = Vector2(40, 120)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_feed)

	_debug = UiKit.label("", 22, UiKit.TEXT, 6)
	UiKit.place(_debug, Vector2(0.0, 1.0), Vector2(30, -260), Vector2(500, 120))
	_debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_debug)


func _process(_delta: float) -> void:
	_status.queue_redraw()
	if _timer.visible:
		var left: float = game.world.time_left()
		var secs: int = ceili(left)
		_timer.text = "CAPTURE\n%d:%02d" % [secs / 60, secs % 60]
		_timer.add_theme_color_override("font_color", UiKit.DANGER if left <= 10.0 else UiKit.TEXT)
	_debug.visible = GameSettings.show_debug
	if GameSettings.show_debug:
		var p: SimBody = game.player
		_debug.text = "FPS %d\nspeed %d  at rest %s\nalive %d" % [
			Engine.get_frames_per_second(), roundi(p.velocity.length()), str(p.at_rest), game.world.alive_bodies().size()]


func set_countdown(value: int) -> void:
	var text: String = str(maxi(value, 1))
	if _center_label.text != text:
		flash_message(text, UiKit.TEXT, 0.9)


func flash_message(text: String, color: Color, hold: float = 0.6) -> void:
	_center_label.text = text
	_center_label.add_theme_color_override("font_color", color)
	_center_label.modulate.a = 1.0
	_center_label.pivot_offset = _center_label.size / 2.0
	_center_label.scale = Vector2(1.6, 1.6)
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_center_label, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_message_tween.tween_interval(hold)
	_message_tween.tween_property(_center_label, "modulate:a", 0.0, 0.3)


func on_player_launched() -> void:
	if _hint.visible:
		var tw: Tween = create_tween()
		tw.tween_property(_hint, "modulate:a", 0.0, 0.6)
		tw.tween_callback(_hint.hide)


func on_eliminated(body: SimBody, by: SimBody) -> void:
	var who: String = "YOU" if body == game.player else body.display_name
	var text: String = "%s KO'd %s" % [("YOU" if by == game.player else by.display_name), who] if by != null else "%s is out" % who
	var entry := UiKit.label(text, 26, CharacterRoster.accent(body.character_id), 8)
	_feed.add_child(entry)
	var tw: Tween = entry.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(entry, "modulate:a", 0.0, 0.6)
	tw.tween_callback(entry.queue_free)
	if body == game.player and not game.world.finished:
		flash_message("KNOCKED OUT", UiKit.DANGER, 0.8)
		get_tree().create_timer(1.4).timeout.connect(_show_player_out)


# --- Overlays ---------------------------------------------------------------------

func _clear_overlay() -> void:
	if _overlay != null:
		_overlay.queue_free()
		_overlay = null


func _make_overlay(dim: float = 0.65) -> VBoxContainer:
	_clear_overlay()
	_overlay = UiKit.dim_layer(dim)
	_root.add_child(_overlay)
	var center := CenterContainer.new()
	UiKit.full_rect(center)
	_overlay.add_child(center)
	var panel := PanelContainer.new()
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)
	return box


func open_pause_menu() -> void:
	if _results_shown:
		return
	game.set_paused(true)
	var box: VBoxContainer = _make_overlay()
	var title := UiKit.label("PAUSED", 64, UiKit.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiKit.button("RESUME", close_pause_menu, 460))
	box.add_child(UiKit.button("PHYSICS SETTINGS", func() -> void: game.settings_requested.emit(), 460))
	box.add_child(UiKit.button("RESTART", func() -> void: game.exit_requested.emit("rematch"), 460))
	box.add_child(UiKit.button("QUIT TO MENU", func() -> void: game.exit_requested.emit("menu"), 460))


func close_pause_menu() -> void:
	_clear_overlay()
	game.set_paused(false)


func is_overlay_open() -> bool:
	return _overlay != null


func handle_back() -> void:
	if _results_shown or _player_out_shown:
		game.exit_requested.emit("menu")
	elif _overlay != null:
		close_pause_menu()
	else:
		open_pause_menu()


func _show_player_out() -> void:
	if _results_shown or game.world.finished:
		return
	_player_out_shown = true
	var box: VBoxContainer = _make_overlay(0.45)
	var title := UiKit.label("KNOCKED OUT", 64, UiKit.DANGER)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub := UiKit.label("You finished #%d of %d" % [game.player.placement, game.world.bodies.size()], 34, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)
	box.add_child(UiKit.button("WATCH THE REST", _clear_overlay, 460))
	box.add_child(UiKit.button("REMATCH", func() -> void: game.exit_requested.emit("rematch"), 460))
	box.add_child(UiKit.button("MAIN MENU", func() -> void: game.exit_requested.emit("menu"), 460))


func show_results() -> void:
	_results_shown = true
	var world: SimWorld = game.world
	var p: SimBody = game.player
	var box: VBoxContainer = _make_overlay(0.7)
	var title_text: String = "DRAW"
	var title_col: Color = UiKit.TEXT
	if world.winner == p:
		title_text = "VICTORY!"
		title_col = UiKit.ACCENT
	elif world.winner != null:
		title_text = "%s WINS" % world.winner.display_name
		title_col = CharacterRoster.accent(world.winner.character_id)
	var title := UiKit.label(title_text, 76, title_col, 12)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var sub_text: String = "You placed #%d of %d" % [maxi(p.placement, 1), world.bodies.size()]
	if world.time_limit > 0.0 and world.time_left() <= 0.0:
		sub_text = "Time up: most floor captured wins. " + sub_text
	var sub := UiKit.label(sub_text, 32, UiKit.TEXT_DIM)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(sub)

	var with_paint: bool = world.paint != null
	var headers: Array[String] = ["#", "PLAYER", "DAMAGE", "HITS", "KOs", "BIGGEST HIT"]
	if with_paint:
		headers.append("FLOOR")
	var grid := GridContainer.new()
	grid.columns = headers.size()
	grid.add_theme_constant_override("h_separation", 34)
	grid.add_theme_constant_override("v_separation", 6)
	for h: String in headers:
		grid.add_child(UiKit.label(h, 24, UiKit.TEXT_DIM))
	var ranked: Array[SimBody] = world.bodies.duplicate()
	ranked.sort_custom(func(a: SimBody, b: SimBody) -> bool:
		return (a.placement if a.placement > 0 else 99) < (b.placement if b.placement > 0 else 99))
	for b: SimBody in ranked:
		var col: Color = UiKit.ACCENT if b == p else UiKit.TEXT
		grid.add_child(UiKit.label(str(b.placement) if b.placement > 0 else "-", 28, col))
		var who := HBoxContainer.new()
		var icon := TextureRect.new()
		icon.texture = CharacterRoster.texture(b.character_id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.custom_minimum_size = Vector2(44, 44)
		who.add_child(icon)
		who.add_child(UiKit.label(("YOU (%s)" % CharacterRoster.display_name(b.character_id)) if b == p else b.display_name, 28, col))
		grid.add_child(who)
		grid.add_child(UiKit.label(str(roundi(b.damage_dealt)), 28, col))
		grid.add_child(UiKit.label(str(b.hits_landed), 28, col))
		grid.add_child(UiKit.label(str(b.eliminations), 28, col))
		grid.add_child(UiKit.label(str(roundi(b.biggest_hit)), 28, col))
		if with_paint:
			grid.add_child(UiKit.label("%.1f%%" % (world.coverage(b) * 100.0), 28, col))
	box.add_child(grid)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_child(UiKit.button("REMATCH", func() -> void: game.exit_requested.emit("rematch"), 330))
	buttons.add_child(UiKit.button("CHARACTERS", func() -> void: game.exit_requested.emit("select"), 330))
	buttons.add_child(UiKit.button("MENU", func() -> void: game.exit_requested.emit("menu"), 330))
	box.add_child(buttons)
