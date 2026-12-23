extends Node
## Debug-only: plays the first-launch tutorial with fake touches, saving a
## screenshot at every step, and quits with code 1 if any step stalls. Then it
## goes on as a new player would: the guided tour of the menus (D-083), tapped
## through to its end, the first battle (a bot plays for you) and its results.
## `--leave=skip|quit|back|restart` tries one way out and checks it ends up in
## the tour.
## `--menu-tour` starts at the guided tour, `--menu-tour --replay` watches it
## again from Settings.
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
	if "--menu-tour" in OS.get_cmdline_user_args():
		Reminders.demo = true
		GameSettings.reminder_asks = 0
		GameSettings.finish_tutorial()
		PlayerProfile.data.counters["matches"] = 1
		PlayerProfile.data.drops_pending = 1
		PlayerProfile.data.pass_xp = 180
		if "--replay" in OS.get_cmdline_user_args():
			PlayerProfile.save_tour(99)
			_main.show_menu()
			await _wait(1.5)
			_main.open_settings()
			await _wait(1.0)
			var button: Control = _main.find_child("MenuTour", true, false)
			TouchScroll.list_of(button).ensure_control_visible(button)
			await _wait(0.3)
			await _shot("m00_settings")
			await _press("MenuTour")
		else:
			_main.show_menu()
		if await _play_menu_tour():
			print("TUTORIAL TOUR OK")
			get_tree().quit(0)
		return
	var game: Match = _game()
	if game == null or not game.tutorial:
		_fail("tutorial did not open")
		return
	await _shot("t0_countdown")
	await _wait(3.6)
	for how: String in ["skip", "quit", "restart"]:
		if "--leave=" + how in OS.get_cmdline_user_args():
			await _check_leads_to_tour(how)
			return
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
			await _check_card(game, id)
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
			"ability":
				var rect: Rect2 = game._hud.ability_button_rect()
				_touch(rect.get_center(), true, 1)
				await get_tree().process_frame
				_touch(rect.get_center(), false, 1)
				await _wait(0.15)
				await _shot("t4_ability_used")
		await _wait(0.4)
		elapsed += 1.0
	for i: int in 40:  # the last knockout plays out first
		if game._coach._complete_shown:
			break
		await _wait(0.25)
	await _wait(1.0)
	await _shot("t6_complete")
	Reminders.demo = true
	GameSettings.reminder_asks = 0
	if not GameSettings.tutorial_done:
		_fail("closing the app here would start the tutorial again")
		return
	if "--leave=back" in OS.get_cmdline_user_args():
		await _check_leads_to_tour("back at the end")
		return
	await _press("Continue")
	if not await _play_menu_tour():
		return
	await _wait(1.5)
	game = _game()
	if game == null or not game.first_battle or game.world.bodies.size() != 4:
		_fail("the first battle did not open")
		return
	await _shot("f1_countdown")
	game.bots.append(BotBrain.new(game.world, game.player.id, 5))
	var t: float = 0.0
	while not game.world.finished and t < 150.0:
		if t == 6.0:
			await _shot("f2_battle")
		await _wait(0.5)
		t += 0.5
	await _wait(6.5)
	await _shot("f3_results")
	print("first battle: won %s in %d s" % [game.player_won(), roundi(game.world.match_time)])
	if not PlayerProfile.last_report.is_empty():
		for i: int in 6:  # rewards first
			if get_tree().get_nodes_in_group("popup").is_empty():
				break
			get_tree().get_nodes_in_group("popup")[-1].call("handle_back")
			await _wait(1.0)
	await _press("Continue")
	await _wait(4.0)
	await _shot("f4_home")
	if not _main.current_screen() is MainMenu or Tour.is_running():
		_fail("the first battle should lead home, with the tour over")
		return
	print("TUTORIAL TOUR OK")
	get_tree().quit(0)


## Leaves the tutorial (or restarts the app in the middle of the tour) in the
## way `how` says; the tour must be there afterwards.
func _check_leads_to_tour(how: String) -> void:
	match how:
		"skip":
			await _press("Skip")
		"quit":
			_main._handle_back()
			await _wait(0.6)
			await _press_text("QUIT TO MENU")
		"back at the end":
			_main._handle_back()
		"restart":
			GameSettings.finish_tutorial()
			PlayerProfile.save_tour(4)
			_main._show_loading(_main._make_menu)
	for i: int in 40:
		await _wait(0.25)
		if Tour.is_running() and Tour._running._shown:
			await _shot("leave_" + how.to_snake_case())
			print("%s: the tour is on, at %s" % [how, Tour._running._step["title"]])
			print("TUTORIAL TOUR OK")
			get_tree().quit(0)
			return
	_fail("no tour after: " + how)


func _press_text(text: String) -> void:
	for b: Node in _main.find_children("*", "Button", true, false):
		if (b as Button).text == text and (b as Button).is_visible_in_tree():
			await _press_at((b as Button).get_global_rect().get_center())
			return
	printerr("SCRIPT ERROR: no button ", text)


## The card closes on a tap without aiming, and the slim line opens it again.
## With it closed, nothing of the coach is over the floor.
func _check_card(game: Match, id: String) -> void:
	var coach: TutorialCoach = game._coach
	var dummy_waits: bool = not game.bots_active
	await _tap(coach._card.get_global_rect().get_center())
	await _wait(0.5)
	await _shot("closed_" + id)
	var floor_rect: Rect2 = game.floor_screen_rect()
	if coach._open or game._aim.active:
		printerr("SCRIPT ERROR: the card did not close on a tap")
	if id == "win" and not (dummy_waits and game.bots_active):
		printerr("SCRIPT ERROR: the dummy should wait for the card to close")
	for c: Control in [coach._goal, coach._skip]:
		var over: Rect2 = c.get_global_rect().intersection(floor_rect)
		print(id, " over the floor: ", over.size)
	if id == "bounce":
		await _tap(coach._goal.get_global_rect().get_center())
		await _wait(0.4)
		if not coach._open:
			printerr("SCRIPT ERROR: the goal line did not open the card")


func _tap(at: Vector2) -> void:
	_touch(at, true, 2)
	await get_tree().process_frame
	_touch(at, false, 2)


func _press(button: String) -> void:
	var b: Control = _main.find_child(button, true, false) as Control
	if b == null:
		printerr("SCRIPT ERROR: no button ", button)
		return
	await _press_at(b.get_global_rect().get_center())


func _press_at(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = e.position
		e.pressed = down
		Input.parse_input_event(e)
		await _wait(0.1)


## Taps through the guided tour the way a player does: the lit thing, or the
## button on the bubble. Popups are closed with their own button.
func _play_menu_tour() -> bool:
	await _wait(2.0)
	var asked: bool = false
	var guide: bool = false
	var seen: Array[String] = []
	var still: float = 0.0
	var shot: int = 0
	while still < 12.0:
		await _wait(0.5)
		still += 0.5
		var popups: Array[Node] = get_tree().get_nodes_in_group("popup").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
		if not popups.is_empty():
			await _wait(2.2)
			if not is_instance_valid(popups[-1]) or popups[-1].is_queued_for_deletion():
				continue
			shot += 1
			await _shot("m%02d_%s" % [shot, popups[-1].get_script().get_global_name()])
			asked = asked or popups[-1] is ReminderAsk
			guide = guide or popups[-1] is UnlockGuide
			popups[-1].call("handle_back")
			still = 0.0
			continue
		if not Tour.is_running():
			break
		var tour: Tour = Tour._running
		if not tour._shown:
			continue
		await _wait(0.9)  # let it land
		if not tour._shown:
			continue
		still = 0.0
		shot += 1
		var step: Dictionary = tour._step
		var bubble := Rect2(tour._bubble.position, tour._bubble.size)
		if not get_viewport().get_visible_rect().encloses(bubble):
			printerr("SCRIPT ERROR: the bubble is off the screen: ", step["title"])
		if TourSteps.taps_target(step) and bubble.intersects(tour._hole):
			printerr("SCRIPT ERROR: the bubble covers what to tap: ", step["title"])
		seen.append(step["title"])
		await _shot("m%02d_%s" % [shot, String(step["title"]).to_snake_case().validate_filename()])
		if TourSteps.taps_target(step):
			await _press_at(Vector2(6, 6))  # everything else is locked
			if not is_instance_valid(tour) or tour._step != step:
				printerr("SCRIPT ERROR: a tap beside it moved the tour on: ", step["title"])
			await _press_at(tour._target.get_global_rect().get_center())
		else:
			await _press("TourNext")
	print("tour steps: ", seen)
	if Tour.is_running() or not PlayerProfile.data.tour_done:
		_fail("the guided tour did not finish")
		return false
	if (not asked and not "--replay" in OS.get_cmdline_user_args()) or not guide or seen.size() < 17:
		_fail("the guided tour left something out: question %s, heroes page %s, %d steps" % [asked, guide, seen.size()])
		return false
	await _wait(1.5)
	await _shot("m99_after")
	return true


func _fail(why: String) -> void:
	printerr("TUTORIAL TOUR FAIL: ", why)
	await _shot("fail")
	get_tree().quit(1)
