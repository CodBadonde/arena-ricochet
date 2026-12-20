extends SceneTree
## Headless simulation tests. Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
## Exits with code 1 if any test fails.

var _failures: int = 0
var _count: int = 0


func _initialize() -> void:
	_test_launch_moves_and_stops()
	_test_no_launch_while_moving()
	_test_head_on_beats_glancing()
	_test_no_tunnelling_at_max_speed()
	_test_bot_match_finishes(ArenaLayout.arena_01())
	_test_bot_match_finishes(ArenaLayout.arena_02())
	print("%d checks, %d failed" % [_count, _failures])
	quit(1 if _failures > 0 else 0)


func _check(cond: bool, what: String) -> void:
	_count += 1
	if cond:
		print("  ok   ", what)
	else:
		_failures += 1
		printerr("  FAIL ", what)


func _world(count: int) -> SimWorld:
	var w := SimWorld.new(ArenaLayout.arena_01(), SimTuning.new())
	for i: int in count:
		w.add_body("rammer", true, "B%d" % i, i)
	w.running = true
	return w


func _run(w: SimWorld, seconds: float) -> void:
	for _i: int in int(seconds * 60.0):
		w.step(1.0 / 60.0)


func _test_launch_moves_and_stops() -> void:
	var w := _world(1)
	var b: SimBody = w.bodies[0]
	var start: Vector2 = b.position
	_check(w.launch(0, Vector2.DOWN, 0.8), "launch accepted at rest")
	_run(w, 0.5)
	_check(b.position.distance_to(start) > 100.0, "body moved after launch")
	_run(w, 8.0)
	_check(b.at_rest and b.velocity == Vector2.ZERO, "body comes to a complete stop")


func _test_no_launch_while_moving() -> void:
	var w := _world(1)
	w.launch(0, Vector2.DOWN, 1.0)
	w.step(1.0 / 60.0)
	_check(not w.launch(0, Vector2.UP, 1.0), "launch rejected while moving")


func _test_head_on_beats_glancing() -> void:
	var t := SimTuning.new()
	var head_on := _pair_damage(t, Vector2(0, 0))
	var glancing := _pair_damage(t, Vector2(0, 75))
	_check(head_on > 0.0, "head-on impact deals damage (%.1f)" % head_on)
	_check(head_on > glancing * 2.0, "head-on (%.1f) much more than glancing (%.1f)" % [head_on, glancing])


func _pair_damage(t: SimTuning, offset: Vector2) -> float:
	# Open floor with no obstacles so only the two bodies interact
	var open := ArenaLayout.new()
	open.bounds = Rect2(0, 0, 1920, 1080)
	open.spawns = [Vector2(300, 540), Vector2(700, 540)]
	var w := SimWorld.new(open, t)
	var a: SimBody = w.add_body("rammer", true, "A", 0)
	var b: SimBody = w.add_body("dash", true, "B", 1)
	a.position = Vector2(300, 540) + offset
	b.position = Vector2(700, 540)
	w.running = true
	w.launch(a.id, Vector2.RIGHT, 1.0)
	_run(w, 1.0)
	return b.damage_taken


func _test_no_tunnelling_at_max_speed() -> void:
	var w := _world(1)
	var b: SimBody = w.bodies[0]
	var ok: bool = true
	for angle: int in range(0, 360, 15):
		b.position = w.layout.spawns[0]
		b.velocity = Vector2.ZERO
		b.at_rest = true
		w.launch(0, Vector2.RIGHT.rotated(deg_to_rad(angle)), 1.0)
		for _i: int in 300:
			w.step(1.0 / 60.0)
			if not w.layout.bounds.grow(1.0).has_point(b.position):
				ok = false
	_check(ok, "body never leaves the arena at full power")


func _test_bot_match_finishes(layout: ArenaLayout) -> void:
	var w := SimWorld.new(layout, SimTuning.new())
	var bots: Array[BotBrain] = []
	for i: int in 6:
		var b: SimBody = w.add_body(CharacterRoster.ids()[i], true, "B%d" % i, i)
		bots.append(BotBrain.new(w, b.id, 1234 + i))
	w.running = true
	var elapsed: float = 0.0
	while not w.finished and elapsed < 600.0:
		for bot: BotBrain in bots:
			bot.update(1.0 / 60.0)
		w.step(1.0 / 60.0)
		elapsed += 1.0 / 60.0
	_check(w.finished, "6-bot match on %s finishes (%.0f s)" % [layout.display_name, elapsed])
	_check(w.winner != null and w.winner.placement == 1, "match has a winner")
