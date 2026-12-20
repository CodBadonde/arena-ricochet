extends Node
## App entry point: switches between screens and hosts the settings overlay.
## Screens: MainMenu → CharacterSelect → Match (→ results) → ...

var _screen: Node
var _settings_layer: CanvasLayer


func _ready() -> void:
	get_tree().root.theme = UiKit.theme()
	show_menu()
	if "--tour" in OS.get_cmdline_user_args():
		var tour: Node = load("res://tests/screenshot_tour.gd").new()
		add_child(tour)


func _set_screen(node: Node) -> void:
	close_settings()
	if _screen != null:
		_screen.queue_free()
	_screen = node
	add_child(node)


func current_screen() -> Node:
	return _screen


func show_menu() -> void:
	var menu := MainMenu.new()
	menu.start_pressed.connect(show_select)
	menu.settings_pressed.connect(open_settings)
	menu.quit_pressed.connect(get_tree().quit)
	_set_screen(menu)


func show_select() -> void:
	var select := CharacterSelect.new()
	select.start_requested.connect(start_match)
	select.back_requested.connect(show_menu)
	_set_screen(select)


func start_match() -> void:
	GameSettings.save_settings()
	var game := Match.new()
	game.exit_requested.connect(_on_match_exit)
	game.settings_requested.connect(open_settings)
	_set_screen(game)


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


func close_settings() -> void:
	if _settings_layer == null:
		return
	GameSettings.save_settings()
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
	elif _screen is CharacterSelect:
		show_menu()
	else:
		get_tree().quit()
