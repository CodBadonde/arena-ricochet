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
var _pause: Button
var _ability: AbilityButton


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
	_pause = pause
	pause.text = "II"
	pause.custom_minimum_size = Vector2(96, 96)
	UiKit.place(pause, Vector2(1.0, 0.0), Vector2(-124, 14), Vector2(100, 100))
	pause.pressed.connect(open_pause_menu)
	_root.add_child(pause)

	# Signature ability: bottom-left, opposite the pause button (D-022)
	_ability = AbilityButton.new()
	_ability.world = game.world
	_ability.body = game.player
	UiKit.place(_ability, Vector2(0.0, 1.0), Vector2(36, -262), Vector2(190, 226))
	_root.add_child(_ability)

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

	_hint = UiKit.label("Touch anywhere, pull back to aim, release to launch. Round button = your ability", 30, UiKit.TEXT, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_hint, Vector2(0.5, 1.0), Vector2(-700, -150), Vector2(1400, 50))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	_hint.visible = not game.tutorial  # the tutorial coach explains instead

	_feed = VBoxContainer.new()
	_feed.position = Vector2(40, 120)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_feed)

	_debug = UiKit.label("", 22, UiKit.TEXT, 6)
	UiKit.place(_debug, Vector2(0.0, 1.0), Vector2(300, -260), Vector2(500, 120))
	_debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_debug)


func _process(_delta: float) -> void:
	_status.queue_redraw()
	_keep_buttons_over_arena()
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


func ability_hit(screen_pos: Vector2) -> bool:
	return _ability != null and _ability.hit(screen_pos) and not is_overlay_open()


## Where the ability button is on screen (the tutorial points at it).
func ability_button_rect() -> Rect2:
	return _ability.get_global_rect()


func ability_pressed() -> void:
	_ability.pressed()


func set_countdown(value: int) -> void:
	var text: String = str(maxi(value, 1))
	if _center_label.text != text:
		flash_message(text, UiKit.TEXT, 0.9)


func flash_message(text: String, color: Color, hold: float = 0.6, size_scale: float = 1.0) -> void:
	_center_label.text = text
	_center_label.add_theme_color_override("font_color", color)
	_center_label.modulate.a = 1.0
	_center_label.pivot_offset = _center_label.size / 2.0
	_center_label.scale = Vector2(1.6, 1.6) * size_scale
	if _message_tween:
		_message_tween.kill()
	_message_tween = create_tween()
	_message_tween.tween_property(_center_label, "scale", Vector2.ONE * size_scale, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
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


## On wide phones the arena art doesn't reach the screen edges (D-036): keep
## the ability button, pause button and clock over the arena, not the strips.
func _keep_buttons_over_arena() -> void:
	var art: Rect2 = game.arena_screen_rect()
	var vp: Vector2 = _root.size
	var left: float = maxf(0.0, art.position.x)
	var right: float = maxf(0.0, vp.x - art.end.x)
	UiKit.place(_ability, Vector2(0.0, 1.0), Vector2(36 + left, -262), Vector2(190, 226))
	UiKit.place(_pause, Vector2(1.0, 0.0), Vector2(-124 - right, 14), Vector2(100, 100))
	UiKit.place(_timer, Vector2(1.0, 0.0), Vector2(-194 - right, 130), Vector2(180, 110))


func open_pause_menu() -> void:
	if _results_shown:
		return
	game.set_paused(true)
	var box: VBoxContainer = _make_overlay()
	var title := UiKit.label("PAUSED", 64, UiKit.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(UiKit.button("RESUME", close_pause_menu, 460))
	if game.is_online():
		# Online the match keeps going on the server; leaving hands your fighter to a bot
		title.text = "MATCH STILL RUNNING"
		box.add_child(UiKit.button("LEAVE MATCH", func() -> void: game.exit_requested.emit("menu"), 460))
		return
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
	box.add_child(UiKit.button("PLAY AGAIN" if game.is_online() else "REMATCH", func() -> void: game.exit_requested.emit("rematch"), 460))
	box.add_child(UiKit.button("MAIN MENU", func() -> void: game.exit_requested.emit("menu"), 460))


func show_results() -> void:
	_results_shown = true
	_clear_overlay()
	_ability.body = null
	for c: CanvasItem in [_status, _feed, _timer, _hint, _pause, _center_label, _ability]:
		c.hide()
	var results := ResultsScreen.new(game.world, game.player)
	results.choice_made.connect(func(target: String) -> void: game.exit_requested.emit(target))
	_overlay = results
	_root.add_child(results)
