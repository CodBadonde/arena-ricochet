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
var _emote: EmoteButton
var _connection: Label
var _finale: FinaleBanner


func _ready() -> void:
	layer = 5
	_root = UiKit.full_rect(Control.new())
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = UiKit.theme()
	add_child(_root)

	_status = StatusStrip.new()
	_status.world = game.world
	_status.player = game.player
	_status.looks = game.looks()
	UiKit.full_rect(_status)
	_status.visible = not game.tutorial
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
	_root.add_child(_ability)

	# Emotes: bottom-right, in reach of the other thumb (D-040)
	_emote = EmoteButton.new()
	_emote.character_id = game.player.character_id
	_emote.visible = not game.tutorial
	_root.add_child(_emote)

	# Capture clock sits under the pause button, clear of the arena floor
	_timer = UiKit.label("", 54, UiKit.TEXT, 12)
	_timer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_timer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_timer.visible = game.world.time_limit > 0.0
	_root.add_child(_timer)

	_center_label = UiKit.label("", 180, UiKit.TEXT, 24)
	_center_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_center_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	UiKit.full_rect(_center_label)
	_center_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_center_label)

	_hint = UiKit.label("Break crates to charge your ability. Cross a glowing spring to heal." if game.first_battle
		else ("Hold the crown for %d seconds to win. Ram whoever has it to steal it!" % roundi(game.world.tuning.crown_goal)) if game.event
		else "Touch anywhere, pull back to aim, release to launch. Round button = your ability", 30, UiKit.TEXT, 10)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	# Over the bottom wall, below whoever starts at the south
	UiKit.place(_hint, Vector2(0.5, 1.0), Vector2(-700, -62), Vector2(1400, 50))
	_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_hint)
	# The tutorial coach explains instead; coming back to a running match needs no reminder
	_hint.visible = not game.tutorial and not (game.is_online() and game.world.running)

	_feed = VBoxContainer.new()
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	UiKit.place(_feed, Vector2(0.5, 0.0), Vector2(-450, 96), Vector2(900, 200))
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_feed)

	_connection = UiKit.label("RECONNECTING…", 54, UiKit.ACCENT, 14)
	_connection.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	UiKit.place(_connection, Vector2(0.5, 0.5), Vector2(-600, 90), Vector2(1200, 80))
	_connection.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_connection.hide()
	_root.add_child(_connection)
	if game.is_online() and not game.player.alive and not game.world.finished:
		_show_player_out.call_deferred()  # came back to a match we are already out of

	_debug = UiKit.label("", 22, UiKit.TEXT, 6)
	UiKit.place(_debug, Vector2(0.0, 1.0), Vector2(300, -260), Vector2(500, 120))
	_debug.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_debug)


func _process(_delta: float) -> void:
	_status.refresh()
	_connection.visible = game.is_online() and not _results_shown and Online.is_stalled()
	_keep_buttons_over_arena()
	if _timer.visible:
		var left: float = game.world.time_left()
		var secs: int = ceili(left)
		var clock: String = "%d:%02d" % [secs / 60, secs % 60]
		if _timer.text != clock:
			_timer.text = clock
			_timer.add_theme_color_override("font_color", UiKit.DANGER if left <= 10.0 else UiKit.TEXT)
	_debug.visible = GameSettings.show_debug
	if GameSettings.show_debug:
		var p: SimBody = game.player
		_debug.text = "FPS %d\nspeed %d  at rest %s\nalive %d" % [
			Engine.get_frames_per_second(), roundi(p.velocity.length()), str(p.at_rest), game.world.alive_bodies().size()]


## Passes a touch to the emote button and its picker (see EmoteButton.touch).
func emote_touch(screen_pos: Vector2) -> Dictionary:
	if is_overlay_open():
		return {"used": false, "emote": -1}
	return _emote.touch(screen_pos)


func ability_hit(screen_pos: Vector2) -> bool:
	return _ability != null and _ability.hit(screen_pos) and not is_overlay_open()


## Where the ability button is on screen (the tutorial points at it).
func ability_button_rect() -> Rect2:
	return _ability.get_global_rect()


func pause_button_rect() -> Rect2:
	return _pause.get_global_rect()


func ability_pressed() -> void:
	_ability.pressed()


func set_countdown(value: int) -> void:
	var text: String = str(maxi(value, 1))
	if _center_label.text != text:
		flash_message(text, UiKit.TEXT, 0.9)


func flash_message(text: String, color: Color, hold: float = 0.6, size_scale: float = 1.0) -> void:
	# Small messages use a smaller font, so long ones still fit and stay centred
	_center_label.add_theme_font_size_override("font_size", roundi(180.0 * size_scale))
	_center_label.add_theme_constant_override("outline_size", roundi(24.0 * size_scale))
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
	var entry := UiKit.label(text, 28, CharacterRoster.accent(body.character_id).lerp(Color.WHITE, 0.6), 10)
	entry.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feed.add_child(entry)
	var tw: Tween = entry.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(entry, "modulate:a", 0.0, 0.6)
	tw.tween_callback(entry.queue_free)
	if body == game.player and not game.world.finished:
		flash_message("KNOCKED OUT", UiKit.DANGER, 0.8)
		get_tree().create_timer(1.4).timeout.connect(_show_player_out)


## The match is over: buttons and status make way for the last knockout (D-068).
func start_finale(word: String, color: Color, hold: float) -> void:
	_clear_overlay()
	_ability.body = null
	if _message_tween:
		_message_tween.kill()
	for c: CanvasItem in [_status, _feed, _timer, _hint, _pause, _center_label, _ability, _emote]:
		c.hide()
	_finale = FinaleBanner.new()
	_root.add_child(_finale)
	_finale.show_word(word, color, hold)


func show_finale_winner(text: String, color: Color, above: bool) -> void:
	_finale.show_winner(text, color, above)


func end_finale() -> void:
	_finale.hide()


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


## Keeps the HUD off the fighters (D-040). The left and right walls are never
## playable, so on wide phones everything lives there: chips down both sides,
## ability bottom-left, emotes bottom-right, pause and clock top-right. The two
## round buttons are a little wider than the wall, so they fade when a fighter
## slides underneath.
func _keep_buttons_over_arena() -> void:
	var vp: Vector2 = _root.size
	var floor_rect: Rect2 = game.floor_screen_rect()
	var wall: float = minf(floor_rect.position.x, vp.x - floor_rect.end.x)
	_status.side_layout = wall >= 146.0
	var strip: float = 0.0 if _status.side_layout else _status.chip_rects()[0].end.y
	for view: TokenView in game.views.values():
		view.top_inset = strip
	var side: float = maxf(wall, 118.0)
	var d: float = 172.0
	var ability_x: float = maxf(12.0, side / 2.0 - d / 2.0)
	UiKit.place(_ability, Vector2(0.0, 1.0), Vector2(ability_x, -d - 44.0), Vector2(d, d + 34.0))
	var e: float = 132.0
	UiKit.place(_emote, Vector2(1.0, 1.0), Vector2(-maxf(12.0, side / 2.0 - e / 2.0) - e, -e - 30.0), Vector2(e, e))
	UiKit.place(_pause, Vector2(1.0, 0.0), Vector2(-side / 2.0 - 48.0, 14), Vector2(96, 96))
	var timer_y: float = 116.0
	UiKit.place(_timer, Vector2(1.0, 0.0), Vector2(-side / 2.0 - 75.0, timer_y), Vector2(150, 84))
	_status.right_top = 214.0 if _timer.visible else 126.0
	_ability.modulate.a = move_toward(_ability.modulate.a, 0.4 if _fighter_under(_ability.get_global_rect()) else 1.0, 0.08)
	_emote.fade = move_toward(_emote.fade, 0.4 if _fighter_under(_emote.get_global_rect()) else 1.0, 0.08)


func _fighter_under(rect: Rect2) -> bool:
	var xf: Transform2D = game.get_viewport().get_canvas_transform()
	for b: SimBody in game.world.bodies:
		if b.alive and rect.grow(b.radius * xf.get_scale().x * 0.6).has_point(xf * b.position):
			return true
	return false


func open_pause_menu() -> void:
	if _results_shown or game.world.finished:
		return
	game.set_paused(true)
	var box: VBoxContainer = _make_overlay()
	var title := UiKit.label("PAUSED", 64, UiKit.ACCENT)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	if game.leaving_forfeits():
		var warn := UiKit.label("Leave now and you win no Trophies", 28, UiKit.DANGER, 4)
		warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(warn)
	box.add_child(UiKit.button("RESUME", close_pause_menu, 460))
	if game.is_online():
		# Online the match keeps going on the server; leaving hands your fighter to a bot
		title.text = "MATCH STILL RUNNING"
		box.add_child(UiKit.button("LEAVE MATCH", func() -> void: game.exit_requested.emit("menu"), 460))
		return
	box.add_child(UiKit.button("SETTINGS", func() -> void: game.settings_requested.emit(), 460))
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
	elif _finale != null:
		game.skip_finale()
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
	var results := ResultsScreen.new(game.world, game.player, game.looks(), game.world.winner == game.player)
	results.first_battle = game.first_battle
	results.event = game.event
	results.choice_made.connect(func(target: String) -> void: game.exit_requested.emit(target))
	_overlay = results
	_root.add_child(results)
