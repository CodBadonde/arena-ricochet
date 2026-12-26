extends Node
## App entry point: switches between screens and hosts the settings overlay.
## Screens: LoadingScreen → MainMenu → MatchSetup (mode, arena, hero) → Match (→ results) → ...
## A brand-new player starts in the tutorial match instead of the menu (D-038).

var _screen: Node
var _settings_layer: CanvasLayer
var _transition: ScreenTransition


func _ready() -> void:
	if "--insights-report" in OS.get_cmdline_user_args():
		_print_insights()
		return
	if is_server_build():
		_run_server()
		return
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--load-clients="):
			add_child(load("res://tests/load_clients.gd").new())  # tools/net/load_test.sh
			return
	get_tree().root.theme = UiKit.theme()
	Graphics.apply()
	# Every button in the app gets the same squash, click sound and haptic tick
	get_tree().node_added.connect(func(n: Node) -> void:
		TouchScroll.adopt(n)
		if n is BaseButton:
			UiKit.add_press_feedback(n as BaseButton))
	_transition = ScreenTransition.new()
	add_child(_transition)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var debug_tour: bool = "--touch-tour" in args or "--tour" in args or "--ability-tour" in args or "--tutorial-tour" in args or "--net-bot" in args or "--ui-tour" in args or "--account" in args or "--perf" in args
	MainMenu.offer_gifts = not debug_tour
	var first: Callable = _make_menu
	if "--tutorial" in args or (not GameSettings.tutorial_done and not debug_tour):
		first = _make_tutorial
	if debug_tour and not "--loading" in args:
		_set_screen_now(first.call())
	else:
		_show_loading(first)
	if "--tour" in args:
		var tour: Node = load("res://tests/screenshot_tour.gd").new()
		add_child(tour)
	elif "--touch-tour" in args:
		add_child(load("res://tests/touch_tour.gd").new())
	elif "--ability-tour" in args:
		add_child(load("res://tests/ability_tour.gd").new())
	elif "--tutorial-tour" in args:
		add_child(load("res://tests/tutorial_tour.gd").new())
	elif "--ui-tour" in args:
		add_child(load("res://tests/ui_tour.gd").new())
	elif "--account" in args:
		add_child(load("res://tests/account_bot.gd").new())
	elif "--perf" in args:
		add_child(load("res://tests/perf_bench.gd").new())
	elif "--net-bot" in args:
		add_child(load("res://tests/net_bot.gd").new())
	Tour.enabled = not debug_tour or "--tutorial-tour" in args
	Online.match_ready.connect(_start_online_match)
	Online.match_lost.connect(func(text: String) -> void:
		Online.lost_message = text
		if _screen is Match and (_screen as Match).is_online():
			show_online())
	Account.progress_replaced.connect(func() -> void:
		if _screen is MainMenu and Online.mirror == null:  # a match may be about to replace it
			show_menu())  # shows the new numbers
	if not debug_tour or "--account" in args or "--rewards" in args:
		Account.start()
		Insights.start()


## Key art and a loading bar while the menu art loads, then the first screen.
func _show_loading(first: Callable) -> void:
	var loading := LoadingScreen.new()
	loading.theme = UiKit.theme()
	var go_on: Callable = func() -> void:
		if Insights.should_ask() and not Online.has_saved_match():
			var ask := InsightsAsk.new()
			loading.add_child(ask)
			# Whoever comes back to their progress isn't a new player
			Insights.set_answer(await ask.answered, not GameSettings.tutorial_done)
		# Google Play may have brought a returning player's progress back meanwhile
		_set_screen(_make_menu if first == _make_tutorial and GameSettings.tutorial_done and "--tutorial" not in OS.get_cmdline_user_args() else first)
		Online.resume_saved_match()
	loading.finished.connect(go_on)
	_set_screen_now(loading)


## True for the headless game server: the server export, or `-- --server`.
static func is_server_build() -> bool:
	return OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args()


## Dedicated server (D-037): no screens, just the network server and the
## account server (D-057). Port from `--port=NNNN`, default NetProtocol.DEFAULT_PORT.
func _run_server() -> void:
	Engine.max_fps = NetProtocol.TICK_RATE
	var port: int = NetProtocol.DEFAULT_PORT
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--port="):
			port = int(arg.trim_prefix("--port="))
	var server := NetServer.new()
	server.name = "NetServer"
	var accounts_dir: String = "user://accounts"
	var accounts_port: int = 0  # 0 = the port after the game's
	var accounts := AccountServer.new()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--max-players="):
			server.max_players = clampi(int(arg.trim_prefix("--max-players=")), 2, 4000)
		elif arg.begins_with("--tls-dir="):
			server.tls_dir = arg.trim_prefix("--tls-dir=")
		elif arg.begins_with("--stats="):
			server.stats_every = float(arg.trim_prefix("--stats="))
		elif arg.begins_with("--accounts-dir="):
			accounts_dir = arg.trim_prefix("--accounts-dir=")
		elif arg.begins_with("--accounts-port="):
			accounts_port = int(arg.trim_prefix("--accounts-port="))
		elif arg == "--no-imports":
			accounts.imports = false
		elif arg == "--test-tools":
			accounts.test_tools = true
		elif arg.begins_with("--google-client="):
			if not accounts.google.load_client(arg.trim_prefix("--google-client=")):
				print("[google] no usable client file, so Google Play sign-in stays off")
		elif arg.begins_with("--google-api="):  # tests
			accounts.google.use_server(arg.trim_prefix("--google-api="))
	add_child(server)
	if server.start(port) != OK:
		accounts.free()
		get_tree().quit(1)
		return
	accounts.name = "AccountServer"
	add_child(accounts)
	if accounts.start(accounts_port if accounts_port > 0 else port + 1, accounts_dir, server.tls_dir) != OK:
		get_tree().quit(1)
		return
	server.accounts = accounts.store


## `-- --insights-report [--accounts-dir=DIR] [--days=N]`: what players' phones
## sent, in words (D-096). Works beside a running server.
func _print_insights() -> void:
	var dir: String = "user://accounts"
	var days: int = 28
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--accounts-dir="):
			dir = arg.trim_prefix("--accounts-dir=")
		elif arg.begins_with("--days="):
			days = clampi(int(arg.trim_prefix("--days=")), 1, 365)
	print(InsightStore.new(AccountServer.insights_dir(dir)).report(int(Time.get_unix_time_from_system()), days))
	get_tree().quit()


## Swaps screens behind the diamond-wipe transition. `build` makes the new screen.
func _set_screen(build: Callable) -> void:
	close_settings()
	Sound.play("screen_change", 0.8)
	_transition.run(func() -> void: _set_screen_now(build.call()))


func _set_screen_now(node: Node) -> void:
	if _screen != null:
		_screen.queue_free()
	if Graphics.tight_memory():
		GameArt.trim()
	_screen = node
	add_child(node)
	Insights.at_screen(_describe(node), node is Match)
	Sound.duck(false)
	Sound.music("battle" if node is Match else ("tumble" if node is TumbleScreen else "menu"))


## For crash reports: "battle solo stone_ruins", "ShopScreen".
static func _describe(node: Node) -> String:
	var game := node as Match
	if game == null:
		return (node.get_script() as Script).get_global_name()
	return "battle %s %s" % [game.battle_kind(), game.layout.id] if game.battle_kind() != "" else "tutorial"


func current_screen() -> Node:
	return _screen


## Which screen is up, by the names TourSteps uses ("" for the others).
func screen_id() -> String:
	if _screen is MainMenu:
		return "home"
	if _screen is OnlineFighterScreen and (_screen as OnlineFighterScreen).heroes:
		return "heroes"
	if _screen is ShopScreen:
		return "shop"
	if _screen is SeasonScreen:
		return "season"
	if _screen is GiftScreen:
		return "gifts"
	if _screen is ProgressScreen:
		return "missions" if (_screen as ProgressScreen).first_tab == ProgressScreen.CHALLENGES else "progress"
	return ""


## Between two screens.
func is_busy() -> bool:
	return _transition.busy


func settings_open() -> bool:
	return _settings_layer != null


## The guided tour of the menus (D-082): by itself after the tutorial, or
## again from Settings.
func start_tour(replay: bool = false) -> void:
	if not Tour.is_running():
		add_child(Tour.new(self, replay))


## The title screen with the tour, also for someone who has had it before.
func show_tour() -> void:
	_set_screen(func() -> Node:
		start_tour.call_deferred(PlayerProfile.data.tour_done)
		return _make_menu())


func show_menu() -> void:
	_set_screen(_make_menu)


func _make_menu() -> Node:
	Online.stop_hosting()  # a server inside the app only runs while you play online
	var menu := MainMenu.new()
	menu.setup_pressed.connect(show_setup)
	menu.battle_pressed.connect(_on_battle_pressed)
	menu.settings_pressed.connect(open_settings)
	menu.missions_pressed.connect(show_progress)
	menu.tab_picked.connect(go_tab)
	menu.season_pressed.connect(show_season)
	menu.profile_pressed.connect(show_profile)
	menu.fighter_pressed.connect(show_heroes)
	menu.gifts_pressed.connect(func() -> void:
		if _screen == menu and not _transition.busy and _settings_layer == null:  # it can open by itself
			show_gifts())
	menu.event_pressed.connect(show_event)
	if Tour.due():
		start_tour.call_deferred()
	return menu


## Whoever left before finishing a battle still gets the easy first one.
func _on_battle_pressed() -> void:
	if Tour.enabled and int(PlayerProfile.data.counters.get("matches", 0)) == 0:
		start_first_battle()
	else:
		show_setup()


## The tab bar (LobbyTabs). Tapping the screen you are on does nothing.
func go_tab(id: String) -> void:
	GameSettings.save_settings()  # HEROES may have changed the fighter
	match id:
		"home":
			if not _screen is MainMenu:
				show_menu()
		"heroes":
			if not _screen is OnlineFighterScreen:
				show_heroes()
		"missions":
			if not (_screen is ProgressScreen and (_screen as ProgressScreen).first_tab == ProgressScreen.CHALLENGES):
				show_progress()
		"shop":
			if not _screen is ShopScreen:
				show_shop()
		"progress":
			if not (_screen is ProgressScreen and (_screen as ProgressScreen).first_tab != ProgressScreen.CHALLENGES):
				show_progress(ProgressScreen.LEVEL_ROAD)


## Mode, arena and hero on one screen, for whatever the title screen's picker
## says: a solo battle, a quick match or a private room (D-061).
func show_setup(step: int = MatchSetup.Step.MATCH) -> void:
	_set_screen(func() -> Node:
		var setup := MatchSetup.new(step)
		setup.start_requested.connect(func(kind: String) -> void:
			if kind == "solo":
				start_match()
			else:
				show_online("quick" if kind == "online" else "create"))
		setup.rooms_requested.connect(show_online)
		setup.back_requested.connect(show_menu)
		return setup)


## Your name, avatar, border and title, and the account they are saved in.
func show_profile() -> void:
	_set_screen(func() -> Node:
		var screen := ProfileScreen.new()
		screen.goal_requested.connect(show_goal)
		screen.back_requested.connect(show_menu)
		screen.tab_picked.connect(go_tab)
		return screen)


## Straight to the fighter step (results screen CHARACTERS button).
func show_select() -> void:
	show_setup(MatchSetup.Step.FIGHTER)


## Just the roster: pick your fighter and come back to the title screen.
func show_heroes() -> void:
	_set_screen(func() -> Node:
		var screen := OnlineFighterScreen.new()
		screen.heroes = true
		screen.tab_picked.connect(go_tab)
		screen.from_menu = true
		screen.done.connect(show_menu)
		screen.cancelled.connect(show_menu)
		return screen)


## Where a title or border is earned (LookPopup.goal_button).
func show_goal(item: String) -> void:
	if PlayerProgress.mastery_of_item(item) > 0:
		show_progress(ProgressScreen.MASTERY, item.get_slice("_", 1))
	elif item == EventCatalog.STEPS[-1].get("item", ""):
		show_event()
	elif SeasonCatalog.is_season_item(item):
		show_season(SeasonScreen.Tab.RANK if SeasonCatalog.rank_of_title(item) >= 0 else SeasonScreen.Tab.PASS)
	else:
		show_progress(ProgressScreen.ACHIEVEMENTS, String(EconomyCatalog.tier_of_item(item).get("id", "")))


## `focus`: the achievement or hero to open it on (ProgressScreen).
func show_progress(tab: int = 0, focus: String = "") -> void:
	_set_screen(func() -> Node:
		var screen := ProgressScreen.new()
		screen.first_tab = tab
		screen.focus = focus
		screen.season_requested.connect(show_season)
		screen.tumble_requested.connect(show_tumble)
		screen.back_requested.connect(show_menu)
		screen.tab_picked.connect(go_tab)
		return screen)


## The daily side game (D-063).
func show_tumble() -> void:
	_set_screen(func() -> Node:
		var screen := TumbleScreen.new()
		screen.exit_requested.connect(show_progress)
		screen.settings_requested.connect(open_settings)
		return screen)


func show_season(tab: int = SeasonScreen.Tab.PASS) -> void:
	_set_screen(func() -> Node:
		var screen := SeasonScreen.new(tab)
		screen.back_requested.connect(show_menu)
		screen.tab_picked.connect(go_tab)
		return screen)


## The 14 login gifts (D-081).
func show_gifts() -> void:
	_set_screen(func() -> Node:
		var screen := GiftScreen.new()
		screen.back_requested.connect(show_menu)
		return screen)


## The weekend event (D-097).
func show_event() -> void:
	_set_screen(func() -> Node:
		var screen := EventScreen.new()
		screen.play_requested.connect(start_event_match)
		screen.back_requested.connect(show_menu)
		return screen)


func start_event_match() -> void:
	GameSettings.save_settings()
	_set_screen(func() -> Node:
		var game := Match.new()
		game.event = true
		game.exit_requested.connect(_on_match_exit)
		game.settings_requested.connect(open_settings)
		return game)


func show_online(action: String = "") -> void:
	_set_screen(func() -> Node:
		var screen := OnlineScreen.new()
		screen.action = action
		screen.back_requested.connect(func() -> void:
			Online.leave()
			show_menu())
		screen.fighter_requested.connect(show_online_fighter.bind(false))
		return screen)


## Fighter select inside the online flow; you stay in your room or queue.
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
	if _screen is Match and (_screen as Match).is_online() and (_screen as Match).net.code == Online.mirror.code:
		(_screen as Match).resume_online(Online.mirror)  # back after a lost connection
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
		screen.goal_requested.connect(show_goal)
		screen.back_requested.connect(show_menu)
		screen.tab_picked.connect(go_tab)
		return screen)


func start_match() -> void:
	GameSettings.save_settings()
	_set_screen(func() -> Node:
		var game := Match.new()
		game.exit_requested.connect(_on_match_exit)
		game.settings_requested.connect(open_settings)
		return game)


## An easy battle with no choices first (D-069): what BATTLE! starts at the end
## of the guided tour, and until one has been finished.
func start_first_battle() -> void:
	_set_screen(func() -> Node:
		var game := Match.new()
		game.first_battle = true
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
	# Leaving the tutorial any way (finished, skipped, quit) counts as seen, and
	# the title screen then starts the guided tour (D-083).
	var was_tutorial: bool = _screen is Match and (_screen as Match).tutorial
	if was_tutorial:
		GameSettings.finish_tutorial()
	# Easy again until it is won; after that, whatever the match setup says
	var first_again: bool = _screen is Match and (_screen as Match).first_battle and not (_screen as Match).player_won()
	# Once the weekend is over its page says so, so a rematch goes there
	var was_event: bool = _screen is Match and (_screen as Match).event
	if was_event:
		PlayerProfile.refresh()
	match target:
		"event":
			show_event()
		"tour":
			show_tour()
		"rematch":
			if was_tutorial:
				start_tutorial()
			elif first_again:
				start_first_battle()
			elif was_event and PlayerProfile.data.event_on():
				start_event_match()
			elif was_event:
				show_event()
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
	screen.tour_requested.connect(show_tour)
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
	var popups: Array[Node] = get_tree().get_nodes_in_group("popup")
	if _settings_layer != null and (popups.is_empty() or not _settings_layer.is_ancestor_of(popups[-1])):
		close_settings()
	elif not popups.is_empty():
		popups[-1].call("handle_back")
	elif Tour.is_running():
		pass  # SKIP TOUR is the way out
	elif _screen is Match:
		(_screen as Match).handle_back()
	elif _screen is TumbleScreen:
		(_screen as TumbleScreen).handle_back()
	elif _screen is MatchSetup:
		(_screen as MatchSetup).go_back()
	elif _screen is OnlineFighterScreen:
		(_screen as OnlineFighterScreen).go_back()
	elif _screen is OnlineScreen:
		Online.leave()
		show_menu()
	elif _screen is LoadingScreen:
		pass  # nothing to go back to yet
	elif _screen is ProgressScreen or _screen is ShopScreen or _screen is SeasonScreen or _screen is ProfileScreen or _screen is GiftScreen or _screen is EventScreen:
		show_menu()
	else:
		get_tree().quit()
