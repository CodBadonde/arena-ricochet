extends Node
## Debug-only: visits every screen and saves screenshots, for checking visuals
## without a phone. Run (needs a display, e.g. xvfb-run):
##   godot --path . --resolution 2340x1080 -- --tour --shots=/tmp/shots
## Never active in normal play (main.gd only loads it with --tour).

var _dir: String = "user://shots"
var _main: Node


func _ready() -> void:
	_main = get_parent()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_dir = arg.trim_prefix("--shots=")
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	var img: Image = get_viewport().get_texture().get_image()
	img.save_png("%s/%s.png" % [_dir, name])
	print("shot ", name)


func _touch(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _drag(pos: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = pos
	Input.parse_input_event(e)


## Swipes the roster upwards starting on a tile (as a finger would) and checks
## that it scrolled without picking the tile.
func _swipe_roster(select: CharacterSelect) -> void:
	Input.emulate_touch_from_mouse = true
	var picked: String = select._picked
	var tile: Button = select._tiles["dash"]
	var start: Vector2 = tile.get_global_rect().get_center() + Vector2(0, 200)
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	e.position = start
	e.global_position = start
	Input.parse_input_event(e)
	for i: int in 12:
		var m := InputEventMouseMotion.new()
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		m.position = start - Vector2(0, 30 * (i + 1))
		m.global_position = m.position
		m.relative = Vector2(0, -30)
		Input.parse_input_event(m)
		await _wait(0.03)
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.position = start - Vector2(0, 360)
	up.global_position = up.position
	Input.parse_input_event(up)
	await _wait(0.6)
	print("roster swipe: scroll=", select._grid_scroll.scroll_vertical, " picked same=", select._picked == picked)


func _run() -> void:
	await _wait(3.0)
	await _shot("01_menu")
	_main.show_setup()
	await _wait(0.22)
	await _shot("01b_transition")
	await _wait(1.0)
	await _shot("02a_setup_mode")
	var setup: MatchSetup = _main.current_screen()
	setup.show_step(MatchSetup.Step.FIGHTER)
	await _wait(1.0)
	await _shot("02_character_select")
	await _swipe_roster(setup.fighter)
	await _shot("02b_select_scrolled")
	setup.show_step(MatchSetup.Step.ARENA)
	await _wait(1.0)
	await _shot("02c_setup_arena")
	_main.open_settings()
	await _wait(0.5)
	await _shot("03_settings")
	_main.close_settings()
	GameSettings.opponent_count = 5
	GameSettings.player_character = "dash"
	GameSettings.arena_id = "stone_ruins"
	_main.start_match()
	await _wait(1.5)
	await _shot("04_countdown")
	await _wait(2.5)
	var game: Match = _main.current_screen()
	var p: SimBody = game.player
	var screen_pos: Vector2 = game.get_canvas_transform() * p.position
	var target: Vector2 = game.get_canvas_transform() * game.world.bodies[1].position
	var pull: Vector2 = (screen_pos - target).normalized() * 220.0
	var start := Vector2(1100, 600)
	_touch(start, true)
	for i: int in 10:
		_drag(start + pull * (i + 1) / 10.0)
		await _wait(0.03)
	await _wait(0.2)
	await _shot("05_aiming")
	_touch(start + pull, false)
	await _wait(0.25)
	await _shot("06_launched")
	await _wait(6.0)
	await _shot("07_midgame")
	for b: SimBody in game.world.bodies:
		if b != p:
			b.health = 0.0
	await _wait(4.5)
	await _shot("08_results")
	# Economy (Phase A): Drop, progress, shop, locked characters
	var results: Node = get_tree().root.find_children("*", "ResultsScreen", true, false)[0]
	results._open_drop()
	await _wait(0.6)
	await _shot("08b_drop_odds")
	var popup: DropPopup = get_tree().root.find_children("*", "DropPopup", true, false)[0]
	popup._open()
	await _wait(0.8)
	await _shot("08c_drop_opened")
	popup._close()
	PlayerProfile.debug_add_coins(4000)
	_main.show_progress()
	await _wait(1.0)
	await _shot("12_progress_challenges")
	var progress: ProgressScreen = _main.current_screen()
	for tab: int in [1, 2, 3]:
		progress.show_tab(tab)
		await _wait(0.4)
		await _shot("13_progress_tab%d" % tab)
	_main.show_shop()
	await _wait(1.0)
	await _shot("14_shop_characters")
	var shop: ShopScreen = _main.current_screen()
	for tab: int in [1, 2, 3]:
		shop.show_tab(tab)
		await _wait(0.4)
		await _shot("15_shop_tab%d" % tab)
	_main.show_select()
	await _wait(1.0)
	var select: CharacterSelect = (_main.current_screen() as MatchSetup).fighter
	select._select("volt", false)
	await _wait(0.4)
	await _shot("16_select_locked")
	select._select("gravity", false)
	await _wait(0.4)
	await _shot("16b_select_too_expensive")
	select._select("quake", false)
	await _wait(0.4)
	await _shot("16c_select_road")
	_main.show_menu()
	await _wait(2.5)
	await _shot("17_menu_after")
	# Capture mode (floor paint) on the other arena
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	GameSettings.arena_id = "ice_temple"
	GameSettings.opponent_count = 7
	_main.show_setup()
	await _wait(0.8)
	await _shot("09_select_capture")
	_main.start_match()
	await _wait(14.0)
	await _shot("10_capture_midgame")
	game = _main.current_screen()
	game.world.time_limit = game.world.match_time + 0.1
	await _wait(4.5)
	await _shot("11_capture_results")
	GameSettings.paint_mode = GameSettings.PAINT_OFF
	# The three newer arenas, a few seconds into a bot match
	for arena: String in ["lava_forge", "desert_temple", "sunken_ruins"]:
		GameSettings.arena_id = arena
		_main.start_match()
		await _wait(8.0)
		await _shot("18_arena_" + arena)
	# Signature abilities: ability button, zones and status effects
	GameSettings.arena_id = "stone_ruins"
	GameSettings.opponent_count = 7
	GameSettings.player_character = "boom"
	_main.start_match()
	await _wait(4.0)
	game = _main.current_screen()
	for b: SimBody in game.world.bodies:
		b.ability_wait = 0.0
	var ab: SimAbilities = game.world.abilities
	var pl: SimBody = game.player
	ab._add_zone("acid", Vector2(560, 300), 130.0, 6.0, game.world.bodies[1])
	ab._add_zone("cloud", Vector2(1380, 820), 170.0, 6.0, game.world.bodies[2])
	ab._add_zone("well", Vector2(1450, 330), 340.0, 6.0, game.world.bodies[3])
	for i: int in 12:
		ab._add_zone("fire", Vector2(420 + i * 40, 780), 44.0, 6.0, game.world.bodies[4])
		var cz: Dictionary = ab._add_zone("current", Vector2(1100 + i * 40, 560 - i * 10), 70.0, 6.0, game.world.bodies[5])
		cz["dir"] = Vector2(1, -0.25).normalized()
	game.world.bodies[6].shell_time = 3.0
	game.world.bodies[7].freeze_time = 1.5
	await _wait(0.6)
	await _shot("18_abilities")
	game.use_player_ability()
	await _wait(0.15)
	await _shot("19_boom_detonate")
	_main.show_select()
	await _wait(1.0)
	select = (_main.current_screen() as MatchSetup).fighter
	select._select("magnet", false)
	await _wait(0.4)
	await _shot("20_select_ability")
	select._select("shark", false)
	await _wait(0.6)
	await _shot("21_select_second_wave")
	# Second-wave abilities
	GameSettings.player_character = "knight"
	_main.start_match()
	await _wait(4.0)
	game = _main.current_screen()
	ab = game.world.abilities
	var bs: Array[SimBody] = game.world.bodies
	ab._add_zone("bramble", Vector2(520, 320), 120.0, 6.0, bs[1])
	var sw: Dictionary = ab._add_zone("swarm", bs[2].position + Vector2(60, 0), 70.0, 6.0, bs[3])
	sw["target"] = bs[2].id
	ab._add_zone("strike", bs[4].position, 150.0, 1.4, bs[5])
	bs[5].groove_time = 4.0
	bs[6].scales_time = 4.0
	bs[1].curse_time = 5.0
	game.use_player_ability()
	await _wait(0.5)
	await _shot("22_second_wave_abilities")
	get_tree().quit()
