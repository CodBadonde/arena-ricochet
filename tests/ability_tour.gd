extends Node
## Debug-only: fires every signature ability in a 1v1 and saves screenshots of
## its effects (D-028). Run (needs a display, e.g. xvfb-run):
##   godot --path . --resolution 2340x1080 -- --ability-tour --shots=/tmp/fx [--only=rammer,toxic]
## Never active in normal play (main.gd only loads it with --ability-tour).

var _dir: String = "user://fx_shots"
var _only: PackedStringArray = []
var _main: Node
## Press the real on-screen ability button with a touch instead of calling the API.
var _touch: bool = false


func _ready() -> void:
	_main = get_parent()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--shots="):
			_dir = arg.trim_prefix("--shots=")
		elif arg == "--touch":
			_touch = true
		elif arg.begins_with("--only="):
			_only = arg.trim_prefix("--only=").split(",")
	DirAccess.make_dir_recursive_absolute(_dir)
	_run.call_deferred()


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _shot(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_jpg("%s/%s.jpg" % [_dir, shot_name], 0.8)
	print("shot ", shot_name)


func _run() -> void:
	await _wait(1.0)
	GameSettings.opponent_count = 1
	GameSettings.arena_id = "stone_ruins"
	GameSettings.paint_mode = GameSettings.PAINT_OFF
	var ids: Array[String] = CharacterRoster.ids()
	for cid: String in ids:
		if not _only.is_empty() and not (cid in _only):
			continue
		await _fire(cid)
	get_tree().quit()


func _fire(cid: String) -> void:
	GameSettings.player_character = cid
	_main.start_match()
	await _wait(0.6)
	var game: Match = _main.current_screen()
	game._countdown = 0.02
	await _wait(0.2)
	var me: SimBody = game.player
	var foe: SimBody = game.world.bodies[1]
	me.position = Vector2(700, 560)
	foe.position = Vector2(1250, 560)
	me.velocity = Vector2.ZERO
	foe.velocity = Vector2.ZERO
	me.ability_wait = 0.0
	var kind: int = CharacterAbility.trigger(cid)
	if kind == CharacterAbility.FLIGHT or cid == "toxic" or cid == "biker" or cid == "storm" or cid == "chilli":
		game.world.launch(me.id, Vector2(1, -0.25).normalized(), 0.7)
		await _wait(0.12)
	if _touch:
		# Window coordinates, like a real finger (the viewport is stretched on phones)
		var at: Vector2 = game._hud._ability.get_global_rect().get_center()
		at = get_viewport().get_final_transform() * at
		for pressed: bool in [true, false]:
			var e := InputEventScreenTouch.new()
			e.index = 0
			e.position = at
			e.pressed = pressed
			Input.parse_input_event(e)
			await _wait(0.05)
		print("touched ", at, " used=", game.player.ability_wait > 0.0 or game.player.armed)
	else:
		game.use_player_ability()
	await _wait(0.12)
	await _shot(cid + "_1")
	if kind == CharacterAbility.ARMED:
		game.world.launch(me.id, (foe.position - me.position).normalized(), 1.0)
		await _wait(0.12)
		await _shot(cid + "_2")
		await _wait(0.2)
		await _shot(cid + "_3")
	else:
		await _wait(0.45)
		await _shot(cid + "_2")
