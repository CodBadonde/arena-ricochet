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


func _run() -> void:
	await _wait(3.0)
	await _shot("01_menu")
	_main.show_select()
	await _wait(0.22)
	await _shot("01b_transition")
	await _wait(1.0)
	await _shot("02_character_select")
	_main.open_settings()
	await _wait(0.5)
	await _shot("03_settings")
	_main.close_settings()
	GameSettings.opponent_count = 5
	GameSettings.player_character = "blaze"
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
	# Capture mode (floor paint) on the other arena
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	GameSettings.arena_id = "ice_temple"
	GameSettings.opponent_count = 7
	_main.show_select()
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
	get_tree().quit()
