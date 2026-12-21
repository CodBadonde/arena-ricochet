extends Node
## App entry point: switches between screens and hosts the settings overlay.
## Screens: MainMenu → MatchSetup (mode, fighter, arena) → Match (→ results) → ...
## A brand-new player starts in the tutorial match instead of the menu (D-038).

var _screen: Node
var _settings_layer: CanvasLayer
var _transition: ScreenTransition


func _ready() -> void:
	get_tree().root.theme = UiKit.theme()
	# Every button in the app gets the same squash, click sound and haptic tick
	get_tree().node_added.connect(func(n: Node) -> void:
		if n is BaseButton:
			UiKit.add_press_feedback(n as BaseButton))
	_transition = ScreenTransition.new()
	add_child(_transition)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var debug_tour: bool = "--tour" in args or "--ability-tour" in args or "--tutorial-tour" in args
	if "--tutorial" in args or (not GameSettings.tutorial_done and not debug_tour):
		_set_screen_now(_make_tutorial())
	else:
		_set_screen_now(_make_menu())
	if "--tour" in args:
		var tour: Node = load("res://tests/screenshot_tour.gd").new()
		add_child(tour)
	elif "--ability-tour" in args:
		add_child(load("res://tests/ability_tour.gd").new())
	elif "--tutorial-tour" in args:
		add_child(load("res://tests/tutorial_tour.gd").new())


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


## The guided first match (also replayable from Settings).
func start_tutorial() -> void:
	_set_screen(_make_tutorial)


func _make_tutorial() -> Node:
	var game := Match.new()
	game.tutorial = true
	game.exit_requested.connect(_on_match_exit)
	game.settings_requested.connect(open_settings)
	return game


func _on_match_exit(target: String) -> void:
	# Leaving the tutorial any way (finished, skipped, quit) counts as seen.
	var was_tutorial: bool = _screen is Match and (_screen as Match).tutorial
	if was_tutorial and not GameSettings.tutorial_done:
		GameSettings.tutorial_done = true
		GameSettings.save_settings()
	match target:
		"rematch":
			if was_tutorial:
				start_tutorial()
			else:
				start_match()
		"select":
			show_select()
		"setup":
			show_setup()
		_:
			show_menu()


func open_settings() -> void:
	if _settings_layer != null:
		return
	_settings_layer = CanvasLayer.new()
	_settings_layer.layer = 20
	var screen := SettingsScreen.new()
	screen.closed.connect(close_settings)
	screen.tutorial_requested.connect(start_tutorial)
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
	elif _screen is ProgressScreen or _screen is ShopScreen:
		show_menu()
	else:
		get_tree().quit()
