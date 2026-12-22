extends Node
## Debug-only: screenshots chosen screens quickly, one group at a time, so
## several can run side by side. Run (needs a display, e.g. xvfb-run):
##   godot --path . --resolution 2340x1080 -- --ui-tour --screens=menu,shop --shots=/tmp/shots
## Screens: menu drop shop progress settings match capture emotes results online
##   podiums (all 36 on the results podium), faces (every token expression)

var _dir: String = "user://shots"
var _main: Node
var _screens: PackedStringArray = ["menu"]


func _ready() -> void:
	_main = get_parent()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_dir = arg.trim_prefix("--shots=")
		elif arg.begins_with("--screens="):
			_screens = arg.trim_prefix("--screens=").split(",")
	DirAccess.make_dir_recursive_absolute(_dir)
	GameSettings.arena_id = "stone_ruins"
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, name], 0.9)
	print("shot ", name)


func _touch(pos: Vector2, pressed: bool, index: int = 0) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	Input.parse_input_event(e)


func _run() -> void:
	await _wait(1.0)
	for s: String in _screens:
		await call("_do_" + s)
	get_tree().quit()


func _do_menu() -> void:
	PlayerProfile.debug_add_coins(4335)
	_main.show_menu()
	await _wait(2.5)
	await _shot("menu")
	PlayerProfile.data.drops_pending = 2
	_main.show_menu()
	await _wait(2.0)
	await _shot("menu_drop")


func _do_drop() -> void:
	PlayerProfile.data.drops_pending = 2
	var popup := DropPopup.new()
	_main.current_screen()._root.add_child(popup)
	await _wait(1.2)
	await _shot("drop_1_closed")
	popup._tap()
	await _wait(0.12)
	popup._tap()
	await _wait(0.12)
	await _shot("drop_2_cracking")
	popup._tap()
	await _wait(0.35)
	await _shot("drop_3_burst")
	await _wait(1.6)
	await _shot("drop_4_prize")
	popup._close()


func _do_shop() -> void:
	_main.show_shop()
	await _wait(1.5)
	await _shot("shop_0")
	var shop: ShopScreen = _main.current_screen()
	shop._scroll.scroll_vertical = 460
	await _wait(0.3)
	await _shot("shop_0b")
	for i: int in [1, 2, 3]:
		shop.show_tab(i)
		await _wait(0.4)
		await _shot("shop_%d" % i)


func _do_progress() -> void:
	_main.show_progress()
	await _wait(1.5)
	await _shot("progress_0")
	for i: int in [1, 2, 3]:
		(_main.current_screen() as ProgressScreen).show_tab(i)
		await _wait(0.4)
		await _shot("progress_%d" % i)


func _do_settings() -> void:
	_main.open_settings()
	await _wait(0.8)
	await _shot("settings")
	_main.close_settings()


func _start(opponents: int, fighter: String) -> Match:
	GameSettings.opponent_count = opponents
	GameSettings.player_character = fighter
	_main.start_match()
	await _wait(5.0)
	return _main.current_screen() as Match


func _aim(game: Match, name: String) -> void:
	var from: Vector2 = game.get_canvas_transform() * game.player.position
	var to: Vector2 = game.get_canvas_transform() * (game.layout.size / 2.0 + Vector2(-260, -300))
	var pull: Vector2 = (from - to).normalized() * 200.0
	var start := Vector2(1200, 560)
	_touch(start, true)
	for i: int in 6:
		_drag(start + pull * (i + 1) / 6.0)
		await get_tree().process_frame
	await _wait(0.15)
	await _shot(name)
	_touch(start + pull, false)


func _do_match() -> void:
	var game: Match = await _start(7, "shadow")
	await _aim(game, "match_aim")
	await _wait(3.0)
	await _shot("match")


func _do_capture() -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	await _start(7, "tide")
	await _wait(9.0)
	await _shot("capture")
	GameSettings.paint_mode = GameSettings.PAINT_OFF


## Opens the picker and picks a face with real touches; everyone else emotes too.
func _do_emotes() -> void:
	var game: Match = await _start(5, "rammer")
	var button: Rect2 = game._hud._emote.get_global_rect()
	_touch(button.get_center(), true, 1)
	_touch(button.get_center(), false, 1)
	await _wait(0.5)
	await _shot("emote_picker")
	var face: Vector2 = game._hud._emote.global_position + game._hud._emote._face_rect(Emotes.LAUGH).get_center()
	_touch(face, true, 1)
	_touch(face, false, 1)
	for b: SimBody in game.world.bodies:
		if b != game.player:
			game._emotes.request(b, b.id % Emotes.COUNT)
	await _wait(0.5)
	print("player emote shown: ", game._emote_view._live.has(game.player.id))
	await _shot("emotes")


func _do_results() -> void:
	for won: bool in [true, false]:
		GameSettings.paint_mode = GameSettings.PAINT_OFF if won else GameSettings.PAINT_CAPTURE
		var game: Match = await _start(7, "dash")
		if won:
			for b: SimBody in game.world.bodies:
				if b != game.player:
					b.health = 0.0
		else:
			game.world.time_limit = game.world.match_time + 0.1
		await _wait(5.0)
		await _shot("results_" + ("win" if won else "capture"))
		for b: Node in get_tree().root.find_children("*", "Button", true, false):
			if (b as Button).text in ["REMATCH", "CHARACTERS", "MENU"] and (b as Button).is_visible_in_tree():
				var r: Rect2 = (b as Button).get_global_rect()
				print((b as Button).text, " y ", roundi(r.position.y), "-", roundi(r.end.y), " of ", get_viewport().get_visible_rect().size.y)
				if r.end.y > get_viewport().get_visible_rect().size.y:
					printerr("SCRIPT ERROR: results button off screen")
		for t: Node in get_tree().root.find_children("*", "Button", true, false):
			if (t as Button).text == "SCOREBOARD":
				(t as Button).button_pressed = true
				(t as Button).pressed.emit()
		await _wait(1.5)
		await _shot("results_%s_board" % ("win" if won else "capture"))
	GameSettings.paint_mode = GameSettings.PAINT_OFF


## Every fighter on the podium, three at a time (12 shots).
func _do_podiums() -> void:
	var ids: Array[String] = CharacterRoster.ids()
	var layer := CanvasLayer.new()
	layer.layer = 50
	add_child(layer)
	for i: int in range(0, ids.size(), 3):
		var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
		for k: int in 3:
			var b: SimBody = world.add_body(ids[i + k], k > 0, CharacterRoster.display_name(ids[i + k]), k)
			b.placement = k + 1
			b.damage_dealt = 100.0 + 40.0 * (k if i % 2 == 0 else -k)
		world.winner = world.bodies[0]
		var screen := ResultsScreen.new(world, world.bodies[0])
		layer.add_child(screen)
		await _wait(2.6)
		await _shot("podium_%02d" % (i / 3))
		screen.queue_free()
	layer.queue_free()


## Each expression on eight tokens at once, then a knock-out.
func _do_faces() -> void:
	var game: Match = await _start(7, "robo")
	game.bots_active = false
	await _wait(2.0)
	for face: int in TokenFace.COUNT:
		for v: TokenView in game.views.values():
			v._face._react(face, 1.0)
		await _wait(0.4)
		await _shot("faces_%d" % face)
	var victim: SimBody = game.world.bodies[1]
	victim.health = 0.0
	await _wait(0.2)
	await _shot("faces_ko")


func _do_online() -> void:
	_main.show_online()
	await _wait(1.5)
	await _shot("online_home")
	var screen: OnlineScreen = _main.current_screen()
	screen._open_wifi()
	await _wait(0.4)
	await _shot("online_wifi")
	screen._wifi.queue_free()
	screen._create_room()
	await _wait(1.5)
	await _shot("online_room")
	Online.leave()
	screen._quick_match()
	await _wait(2.0)
	await _shot("online_queue")
	await _wait(5.0)
	await _shot("online_queue_filling")
	await _wait(6.0)
	await _shot("online_match")
	Online.send_emote(Emotes.SALUTE)
	await _wait(0.6)
	await _shot("online_emote")
