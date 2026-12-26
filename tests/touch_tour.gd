extends Node
## Debug-only: plays with two fingers in a real match, sending the same touch
## events Android does, and checks that aiming and the round buttons don't get in
## each other's way (D-100). Exits with code 1 if a check fails. Run:
##   xvfb-run -s "-screen 0 2340x1080x24" godot --path . --rendering-driver opengl3 --resolution 2340x1080 -- --touch-tour
## Never active in normal play (main.gd only loads it with --touch-tour).

const AIM_AT := Vector2(1300, 500)
const PULLED := Vector2(1130, 540)

var _main: Node
var _game: Match
var _button: Vector2
var _failures: int = 0


func _ready() -> void:
	_main = get_parent()
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _check(ok: bool, what: String) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", what])
	if not ok:
		_failures += 1


func _touch(index: int, at: Vector2, pressed: bool, canceled: bool = false) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_viewport().get_final_transform() * at
	e.pressed = pressed
	e.canceled = canceled
	Input.parse_input_event(e)
	await _wait(0.05)


func _drag(index: int, at: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = index
	e.position = get_viewport().get_final_transform() * at
	Input.parse_input_event(e)
	await _wait(0.05)


func _tap(index: int, at: Vector2) -> void:
	await _touch(index, at, true)
	await _touch(index, at, false)


func _aim() -> void:
	await _touch(0, AIM_AT, true)
	await _drag(0, PULLED)


func _until_stopped() -> void:
	while not _game.player.at_rest:
		await _wait(0.05)


func _start(character: String) -> SimBody:
	GameSettings.player_character = character
	GameSettings.opponent_count = 1
	GameSettings.arena_id = "stone_ruins"
	GameSettings.paint_mode = GameSettings.PAINT_OFF
	_main.start_match()
	await _wait(0.8)  # the screen transition swallows touches
	_game = _main.current_screen()
	_game.bots_active = false
	_game._countdown = 0.02
	await _wait(0.2)
	_game.player.ability_wait = 0.0
	_button = _game._hud.ability_button_rect().get_center()
	return _game.player


func _run() -> void:
	await _wait(1.0)
	for id: String in ["rammer", "dash"]:
		var me: SimBody = await _start(id)
		await _aim()
		await _tap(1, _button)
		_check(me.armed and _game._aim.active and me.launches == 0, "%s: power pressed while aiming, the aim stays" % id)
		await _touch(0, PULLED, false)
		_check(me.launches == 1 and not me.armed, "%s: letting go launches with the power" % id)

		me = await _start(id)
		await _aim()
		await _touch(0, PULLED, false)
		await _aim()
		_check(not me.at_rest, "%s: still rolling while aiming the next shot" % id)
		await _tap(1, _button)
		_check(me.armed and me.abilities_used == 1, "%s: power pressed then is saved for the aimed shot" % id)
		await _until_stopped()
		_check(me.armed and _game._aim.active, "%s: and still there when the roll ends" % id)
		await _touch(0, PULLED, false)
		_check(me.launches == 2 and not me.armed, "%s: the aimed shot uses it" % id)

	var toxic: SimBody = await _start("toxic")
	await _aim()
	await _touch(0, PULLED, false)
	await _aim()
	await _tap(1, _button)
	_check(toxic.leak_time > 0.0 and _game._aim.active, "toxic: an instant power still goes off at once while aiming")
	await _touch(0, PULLED, false)

	var rammer: SimBody = await _start("rammer")
	await _aim()
	await _touch(0, PULLED, false)
	await _tap(0, _button)
	_check(rammer.flight_effect and not rammer.armed, "rammer: without aiming, a tap still powers the current roll")

	rammer = await _start("rammer")
	await _touch(0, _button, true)
	await _touch(1, AIM_AT, true)
	await _drag(1, PULLED)
	await _touch(0, _button, false)
	_check(rammer.armed and _game._aim.active, "power held first, then aiming with the other finger")
	await _touch(1, PULLED, false)
	_check(rammer.launches == 1, "and that finger launches")

	rammer = await _start("rammer")
	await _touch(0, _button, true)
	await _wait(0.55)
	await _touch(0, _button, true)  # Android's long press: pressed again without lifting
	_check(not _game._hud._center_label.text.contains("CHARGING"), "holding the power button is one press")
	await _touch(0, _button, false)

	rammer = await _start("rammer")
	await _aim()
	_check(_game._aim.active and _game._aim.power > 0.5, "aiming, about to be interrupted")
	await _touch(0, PULLED, false, true)
	_check(rammer.launches == 0 and not _game._aim.active, "a touch the phone takes away doesn't launch")
	print("touch tour: ", "all passed" if _failures == 0 else "%d FAILED" % _failures)
	get_tree().quit(1 if _failures > 0 else 0)
