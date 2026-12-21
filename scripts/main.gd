extends Node
## App entry point: switches between screens and hosts the settings overlay.
## Screens: MainMenu → MatchSetup (mode, fighter, arena) → Match (→ results) → ...

var _screen: Node
var _settings_layer: CanvasLayer
var _transition: ScreenTransition


func _ready() -> void:
	if is_server_build():
		_run_server()
		return
	get_tree().root.theme = UiKit.theme()
	# Every button in the app gets the same squash, click sound and haptic tick
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			UiKit.add_press_feedback(n as BaseButton))
	_transition = ScreenTransition.new()
	add_child(_transition)
	_set_screen_now(_make_menu())
	if "--tour" in OS.get_cmdline_user_args():
		var tour: Node = load("res://tests/screenshot_tour.gd").new()
		add_child(tour)
	elif "--ability-tour" in OS.get_cmdline_user_args():
		add_child(load("res://tests/ability_tour.gd").new())
	elif "--net-bot" in OS.get_cmdline_user_args():
		add_child(load("res://tests/net_bot.gd").new())
	Online.match_ready.connect(_start_online_match)


## True for the headless game server: the server export, or `-- --server`.
static func is_server_build() -> bool:
	return OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args()


## Dedicated server (D-037): no screens, just the network server. Port from
## `--port=NNNN`, default NetProtocol.DEFAULT_PORT.
func _run_server() -> void:
	Engine.max_fps = NetProtocol.TICK_RATE
	var port: int = NetProtocol.DEFAULT_PORT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	var server := NetServer.new()
	server.name = "NetServer"
	add_child(server)
	if server.start(port) != OK:
		get_tree().quit(1)


## Swaps screens behind the diamond-wipe transition. `build` makes the new screen.
func _set_screen(build: Callable) -> void:
	close_settings()
	_transition.run(func() -> void: _set_screen_now(build.call()))


func _set_screen_now(node: Node) -> void:
	if _screen != null:
		_screen.queue_free()
	_screen = node
	add_child(node)
	Sound.duck(false)
	Sound.music("battle" if node is Match else "menu")


func current_screen() -> Node:
	return _screen


func show_menu() -> void:
	_set_screen(_make_menu)


func _make_menu() -> Node:
	var menu := MainMenu.new()
	menu.start_pressed.connect(show_setup)
	menu.settings_pressed.connect(open_settings)
	menu.progress_pressed.connect(show_progress)
	menu.shop_pressed.connect(show_shop)
	menu.online_pressed.connect(show_online_fighter.bind(true))
	menu.quit_pressed.connect(get_tree().quit)
	return menu


## The three-step path into a match, opened at `step` (MatchSetup.Step).
func show_setup(step: int = MatchSetup.Step.MODE) -> void:
	_set_screen(func() -> Node:
		var setup := MatchSetup.new(step)
		setup.start_requested.connect(start_match)
		setup.back_requested.connect(show_menu)
		return setup)


## Straight to the fighter step (results screen CHARACTERS button).
func show_select() -> void:
	show_setup(MatchSetup.Step.FIGHTER)


func show_progress() -> void:
	_set_screen(func() -> Node:
		var screen := ProgressScreen.new()
		screen.back_requested.connect(show_menu)
		return screen)


func show_online() -> void:
	_set_screen(func() -> Node:
		var screen := OnlineScreen.new()
		screen.back_requested.connect(func() -> void:
			Online.leave()
			show_menu())
		screen.fighter_requested.connect(show_online_fighter.bind(false))
		return screen)


## Fighter select inside the online flow; you stay in your room or queue.
## From the menu it comes first: pick a fighter, then the lobby.
func show_online_fighter(from_menu: bool = false) -> void:
	_set_screen(func() -> Node:
		var screen := OnlineFighterScreen.new()
		screen.from_menu = from_menu
		screen.done.connect(show_online)
		screen.cancelled.connect(show_menu)
		return screen)


## The server started a match this phone is in: Online already holds its mirror.
func _start_online_match() -> void:
	if Online.mirror == null:
		return
	var mirror: NetMirror = Online.mirror
	_set_screen(func() -> Node:
		var game := Match.new()
		game.net = mirror
		game.exit_requested.connect(_on_online_exit)
		return game)


func _on_online_exit(target: String) -> void:
	Online.leave()
	match target:
		"rematch":
			show_online()
		"select":
			show_select()
		_:
			show_menu()


func show_shop() -> void:
	_set_screen(func() -> Node:
		var screen := ShopScreen.new()
		screen.back_requested.connect(show_menu)
		return screen)


func start_match() -> void:
	GameSettings.save_settings()
	_set_screen(func() -> Node:
		var game := Match.new()
		game.exit_requested.connect(_on_match_exit)
		game.settings_requested.connect(open_settings)
		return game)


func _on_match_exit(target: String) -> void:
	match target:
		"rematch":
			start_match()
		"select":
			show_select()
		_:
			show_menu()


func open_settings() -> void:
	if _settings_layer != null:
		return
	_settings_layer = CanvasLayer.new()
	_settings_layer.layer = 20
	var screen := SettingsScreen.new()
	screen.closed.connect(close_settings)
	_settings_layer.add_child(screen)
	add_child(_settings_layer)
	UiKit.animate_in(screen, 0.0, Vector2(0, 60), 0.35)


func close_settings() -> void:
	if _settings_layer == null:
		return
	GameSettings.save_settings()
	Sound.play("ui_back")
	_settings_layer.queue_free()
	_settings_layer = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_handle_back()


func _handle_back() -> void:
	if _settings_layer != null:
		close_settings()
	elif _screen is Match:
		(_screen as Match).handle_back()
	elif _screen is MatchSetup:
		(_screen as MatchSetup).go_back()
	elif _screen is OnlineFighterScreen:
		(_screen as OnlineFighterScreen).go_back()
	elif _screen is OnlineScreen:
		Online.leave()
		show_menu()
	elif _screen is ProgressScreen or _screen is ShopScreen:
		show_menu()
	else:
		get_tree().quit()
