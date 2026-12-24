extends Node
## Debug-only: plays short scenes for TikTok, Shorts and Reels, filmed in the real
## game with its own sound. The camera follows the action so an upright picture
## stays filled. tools/community/make_clips.sh films them all and adds the words.
## One scene by hand (needs a display, e.g. xvfb-run; writes picture and sound):
## (the film is as big as the project's window, so the script sets that in override.cfg first)
##   godot --path . --fixed-fps 60 --write-movie /tmp/bull.avi -- --ui-tour --screens=clips --clip=bull
## Scenes: bull bank royale powers paint now
## Prints "clip from X to Y": the seconds of the film worth keeping. Everything
## before X is loading and setting up.

const VIEW := Vector2i(1500, 1875)

var _main: Node
var _game: Match
var _follow: Callable
var _cam_x: float = NAN
var _from: float = 0.0
var _now: float = 0.0
## Only show this much of the height for a wide view, 1 = the arena fills the picture.
var _wide: float = 1.0


func _ready() -> void:
	process_priority = 100  # after Match has placed its camera
	_main = get_parent().get_parent()


func run() -> void:
	var clip: String = "bull"
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--clip="):
			clip = arg.trim_prefix("--clip=")
		elif arg.begins_with("--seed="):
			seed(int(arg.trim_prefix("--seed=")))
	get_window().content_scale_size = VIEW

	await call("_clip_" + clip)


func _process(delta: float) -> void:
	_now = Engine.get_process_frames() / 60.0
	if _game == null or not is_instance_valid(_game) or not _follow.is_valid():
		return
	var cam: Camera2D = _game._camera
	var seen: float = get_viewport().get_visible_rect().size.x / _game._fit_zoom() / _wide
	var want: float = _follow.call()
	var half: float = seen / 2.0
	var size_x: float = _game.layout.size.x
	want = clampf(want, half, size_x - half) if seen < size_x else size_x / 2.0
	_cam_x = want if is_nan(_cam_x) else lerpf(_cam_x, want, 1.0 - exp(-delta * 7.0))
	cam.position.x = _cam_x
	cam.zoom *= _wide


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _keep() -> void:
	_from = _now


func _cut() -> void:
	print("clip from %.2f to %.2f" % [_from, _now])


## A match with chosen fighters where we say, as [id, x, y, health share] from
## the arena's centre. The first is ours. Bots wait until told.
func _stage(arena: String, fighters: Array) -> void:
	_follow = Callable()
	_cam_x = NAN
	GameSettings.arena_id = arena
	GameSettings.paint_mode = GameSettings.PAINT_OFF  # the saved setting may say otherwise
	GameSettings.opponent_count = fighters.size() - 1
	GameSettings.player_character = fighters[0][0]
	GameSettings.cast.assign(fighters.slice(1).map(func(f: Array) -> String: return f[0]))
	_main.start_match()
	await _wait(1.0)
	GameSettings.cast.clear()
	_game = _main.current_screen() as Match
	_game.bots_active = false
	_hide_hud()
	await _wait(2.9)
	for i: int in fighters.size():
		var b: SimBody = _body(fighters[i][0])
		b.position = _game.layout.bounds.get_center() + Vector2(fighters[i][1], fighters[i][2])
		b.health = b.max_health * float(fighters[i][3])
		b.steady = 1.0
		b.velocity = Vector2.ZERO
		b.ability_wait = 0.0
		b.idle_time = 0.0
	_follow = func() -> float: return _game.player.position.x + 220.0
	await _wait(1.6)  # GO! has faded
	for f: Array in fighters:
		_body(f[0]).idle_time = 0.0


## The player list and menu buttons are for playing, not watching.
func _hide_hud() -> void:
	for c: CanvasItem in [_game._hud._status, _game._hud._pause, _game._hud._emote, _game._hud._hint, _game._hud._feed]:
		c.modulate.a = 0.0


func _body(id: String) -> SimBody:
	for b: SimBody in _game.world.bodies:
		if b.character_id == id:
			return b
	return null


func _go(id: String, toward: Vector2, power: float = 1.0) -> void:
	_game.world.launch(_body(id).id, toward, power)


func _use(id: String) -> void:
	_game.world.use_ability(_body(id).id)


func _event(pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.position = pos
	e.pressed = pressed
	_game._unhandled_input(e)


## Aims with the on-screen joystick like a thumb would, swinging onto the line.
func _aim_and_fire(dir: Vector2, seconds: float, swing: float = 0.5) -> void:
	var start := Vector2(VIEW.x * 0.5, VIEW.y * 0.8)
	_event(start, true)
	var t: float = 0.0
	while t < seconds:
		await get_tree().process_frame
		t += get_process_delta_time()
		var k: float = ease(clampf(t / (seconds * 0.75), 0.0, 1.0), -2.0)
		var drag := InputEventScreenDrag.new()
		drag.position = start - dir.normalized().rotated(swing * (1.0 - k)) * 190.0 * minf(1.0, 0.25 + k)
		_game._unhandled_input(drag)
	_event(start - dir.normalized() * 190.0, false)


## The hardest hit on `foe` with one bounce on the way, found by playing every
## angle in a copy of the arena.
func _bank(foe: String) -> Vector2:
	var best := Vector2.UP
	var hardest: float = 0.0
	for i: int in 360:
		var w := SimWorld.new(_game.layout, _game.world.tuning)
		var me: SimBody = w.add_body(_game.player.character_id, false, "", 0)
		var you: SimBody = w.add_body(foe, true, "", 1)
		me.position = _game.player.position
		you.position = _body(foe).position
		me.steady = 1.0
		w.running = true
		var dir := Vector2.from_angle(TAU * i / 360.0)
		w.launch(me.id, dir, 1.0)
		for step: int in 90:
			w.step(1.0 / 60.0)
			if you.damage_taken > 0.0:
				if me.flight_bounces == 1 and you.damage_taken > hardest:
					hardest = you.damage_taken
					best = dir
				break
	print("bank shot: ", hardest, " damage")
	return best


# --- Scenes -------------------------------------------------------------------------

## Rammer's Stampede straight through a queue of fighters.
func _clip_bull() -> void:
	await _stage("lava_forge", [["rammer", -640, 250, 1.0], ["toxic", -330, 252, 0.1], ["candy", -170, 262, 0.05],
		["jester", -10, 266, 0.05], ["frost", 170, 272, 0.03], ["robo", 300, -260, 0.9]])
	_keep()
	await _wait(0.5)
	_game.use_player_ability()
	await _wait(0.5)
	await _aim_and_fire(Vector2(1, 0.03), 1.3, -0.5)
	_game._hud._center_label.visible = false  # the callouts on the floor say it already
	# Every knockout readies Stampede again: press it as soon as the game takes it
	var until: float = _now + 4.0
	while _now < until:
		await get_tree().process_frame
		if _game.world.can_use_ability(_game.player) and _game.player.speed() > 200.0:
			_game.use_player_ability()
	_cut()


## A bounce shot round the block in the middle for the last knockout, slow
## motion and all. Without floor traps: the vortexes lie on the line.
func _clip_bank() -> void:
	GameSettings.traps_on = false
	_wide = 0.85
	await _stage("sunken_ruins", [["shark", -430, 0, 0.35], ["knight", 430, 0, 0.05]])
	GameSettings.traps_on = true
	_follow = func() -> float: return _game.layout.size.x / 2.0
	_cam_x = NAN
	_keep()
	await _wait(0.4)
	var p: SimBody = _game.player
	await _aim_and_fire(_bank("knight"), 1.7, 0.6)
	while _game._finale == null and _now - _from < 6.0:
		await get_tree().process_frame
	_follow = func() -> float: return p.position.x
	while _game._finale != null and not _game._finale.is_done():
		await get_tree().process_frame
	_cut()


## Eight fighters, all played by the computer: who wins?
func _clip_royale() -> void:
	var ids: Array = ["rammer", "draco", "shark", "wizard", "volt", "knight", "toxic", "boom"]
	await _stage("stone_ruins", ids.map(func(id: String) -> Array:
		var i: int = ids.find(id)
		var at: Vector2 = Vector2.from_angle(TAU * i / 8.0) * Vector2(480, 310)
		return [id, at.x, at.y, 0.4]))
	_game.bots.append(BotBrain.new(_game.world, _game.player.id, randi()))
	_game._hud._ability.scale = Vector2.ZERO
	_wide = 0.72
	_follow = _busiest
	_cam_x = NAN
	_keep()
	await _wait(1.6)
	_game.bots_active = true
	while _game._finale == null and _now - _from < 90.0:
		if _game._hud._overlay != null:
			_game._hud._overlay.hide()  # "knocked out", if ours is
		await get_tree().process_frame
	print("winner ", _game.world.winner.character_id if _game.world.winner else "none")
	while _game._finale != null and not _game._finale.is_done():
		await get_tree().process_frame
	_cut()


## Middle of the fighters still in.
func _busiest() -> float:
	var alive: Array[SimBody] = _game.world.alive_bodies()
	var sum: float = 0.0
	for b: SimBody in alive:
		sum += b.position.x
	return sum / maxf(1.0, alive.size())


## Five powers, a couple of seconds each. Each prints its own cut.
func _clip_powers() -> void:
	await _stage("desert_temple", [["boom", -560, 240, 1.0], ["biker", -90, 225, 0.8], ["thorn", 40, 140, 0.8], ["hive", 50, 320, 0.8]])
	_keep()
	await _aim_and_fire(Vector2(1, 0.0), 0.7)
	await _wait(0.2)
	_game.use_player_ability()
	await _wait(1.4)
	_cut()
	await _stage("stone_ruins", [["volt", -560, 240, 1.0], ["knight", -100, 240, 0.8], ["spike", 80, 140, 0.8], ["shogun", 90, 330, 0.8]])
	_keep()
	_game.use_player_ability()
	await _aim_and_fire(Vector2(1, 0.0), 0.8)
	await _wait(1.3)
	_cut()
	await _stage("lava_forge", [["frost", -520, 240, 1.0], ["blaze", -60, 240, 0.8], ["chilli", 110, 250, 0.8]])
	_keep()
	_game.use_player_ability()
	await _aim_and_fire(Vector2(1, 0.0), 0.8)
	await _wait(1.3)
	_cut()
	await _stage("twin_shrines", [["target", -400, 240, 1.0], ["pharaoh", -90, 200, 0.8], ["disco", -10, 290, 0.8]])
	_keep()
	await _wait(0.2)
	_game.use_player_ability()
	await _wait(2.4)
	_cut()
	await _stage("stone_ruins", [["draco", -560, 240, 1.0], ["steam", -100, 240, 0.8], ["fang", 80, 245, 0.8]])
	_keep()
	_game.use_player_ability()
	await _wait(0.3)
	await _aim_and_fire(Vector2(1, 0.0), 0.8)
	await _wait(1.3)
	_cut()


## Capture: the whole floor filling with colour.
func _clip_paint() -> void:
	GameSettings.paint_mode = GameSettings.PAINT_CAPTURE
	GameSettings.arena_id = "twin_shrines"
	GameSettings.opponent_count = 7
	GameSettings.player_character = "disco"
	_main.start_match()
	await _wait(1.0)
	_game = _main.current_screen() as Match
	_game.world.tuning.capture_time = 40.0
	_game.world.time_limit = 40.0
	_game.bots.append(BotBrain.new(_game.world, _game.player.id, randi()))
	_hide_hud()
	_game._hud._ability.scale = Vector2.ZERO
	_wide = 0.54
	_follow = func() -> float: return _game.layout.size.x / 2.0
	await _wait(2.4)
	_keep()
	while _game._finale == null and _now - _from < 60.0:
		await get_tree().process_frame
	while _game._finale != null and not _game._finale.is_done():
		await get_tree().process_frame
	_cut()
	GameSettings.paint_mode = GameSettings.PAINT_OFF


## Four fighters in a wide picture, with everything the player sees: the "now"
## half of the day 1 video. Set the window to 1920x1080 for this one.
func _clip_now() -> void:
	get_window().content_scale_size = Vector2i(1920, 1080)
	await _stage("lava_forge", [["rammer", -560, 235, 1.0], ["volt", 60, 250, 0.9], ["robo", 560, -270, 0.6], ["frost", -300, -280, 0.7]])
	_follow = Callable()
	for c: CanvasItem in [_game._hud._status, _game._hud._pause, _game._hud._emote]:
		c.modulate.a = 1.0
	await _wait(0.5)
	_game.use_player_ability()
	await _wait(0.8)
	_keep()
	await _aim_and_fire(Vector2(1, 0.03), 1.2, -0.5)
	_game.bots_active = true
	await _wait(6.5)
	_cut()
