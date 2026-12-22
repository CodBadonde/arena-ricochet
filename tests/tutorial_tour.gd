extends Node
## Debug-only: plays the first-launch tutorial with fake touches, saving a
## screenshot at every step, and quits with code 1 if any step stalls.
## Run (needs a display, e.g. xvfb-run):
##   godot --path . --resolution 2340x1080 -- --tutorial --tutorial-tour --shots=/tmp/shots
## Never active in normal play (main.gd only loads it with --tutorial-tour).

const STEP_TIMEOUT: float = 40.0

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
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [_dir, name])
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


func _game() -> Match:
	return _main.current_screen() as Match


## Pulls the joystick back from a point below the player so the launch heads
## toward world position `target`. Saves a screenshot mid-pull if `shot` is set.
func _launch_at(target: Vector2, power: float, shot: String = "") -> void:
	var game: Match = _game()
	var xf: Transform2D = game.get_viewport().get_canvas_transform()
	var dir: Vector2 = (xf * target - xf * game.player.position).normalized()
	var start: Vector2 = get_viewport().get_visible_rect().size * Vector2(0.5, 0.7)
	var pull: float = GameSettings.tuning.max_drag_distance * power
	_touch(start, true)
	for i: int in 8:
		await get_tree().process_frame
		_drag(start - dir * pull * (i + 1) / 8.0)
	await _wait(0.2)
	if shot != "":
		await _shot(shot)
	_touch(start - dir * pull, false)


func _step_id() -> String:
	var game: Match = _game()
	return game._coach._steps.current_id() if game._coach != null else ""


func _wait_rest() -> void:
	var game: Match = _game()
	var t: float = 0.0
	while not game.world.can_launch(game.player) and t < 8.0 and not game.world.finished:
		await _wait(0.1)
		t += 0.1


func _run() -> void:
	await _wait(0.6)
	var game: Match = _game()
	if game == null or not game.tutorial:
		_fail("tutorial did not open")
		return
	await _shot("t0_countdown")
	await _wait(3.6)
	await _shot("t1_aim_card")
	var dummy: SimBody = game.world.bodies[1]
	var shots: Dictionary = {"aim": "t1_aim_pull", "bounce": "t2_bounce_pull", "hit": "t3_hit_pull", "win": "t5_win_pull"}
	var seen: Dictionary = {}
	var elapsed: float = 0.0
	var current: String = ""
	while not game.world.finished:
		var id: String = _step_id()
		if id != current:
			current = id
			elapsed = 0.0
			await _wait(1.3)  # let the next card land
			await _shot("step_" + id)
		if elapsed > STEP_TIMEOUT:
			_fail("tutorial stalled on step " + id)
			return
		await _wait_rest()
		var shot: String = ""
		if not seen.has(id) and shots.has(id):
			shot = shots[id]
			seen[id] = true
		match id:
			"aim", "hit", "win":
				await _launch_at(dummy.position, 1.0, shot)
			"bounce":
				await _launch_at(game.player.position + Vector2(-500, 0), 0.8, shot)
			"sweep":
				var sweep: Vector2 = game._hud.sweep_button_rect().get_center()
				_touch(sweep, true, 1)
				await _launch_at(Vector2(1700, game.player.position.y), 1.0, shot)
				await _wait(0.3)
				await _shot("t2b_sweeping")
				await _wait(0.6)
				_touch(sweep, false, 1)
			"ability":
				var rect: Rect2 = game._hud.ability_button_rect()
				_touch(rect.get_center(), true, 1)
				await get_tree().process_frame
				_touch(rect.get_center(), false, 1)
				await _wait(0.15)
				await _shot("t4_ability_used")
		await _wait(0.4)
		elapsed += 1.0
	await _wait(3.0)
	await _shot("t6_complete")
	print("TUTORIAL TOUR OK")
	get_tree().quit(0)


func _fail(why: String) -> void:
	printerr("TUTORIAL TOUR FAIL: ", why)
	await _shot("fail")
	get_tree().quit(1)
