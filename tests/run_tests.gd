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
	_test_bot_match_finishes(ArenaLayout.arena_03())
	_test_bot_match_finishes(ArenaLayout.arena_02())
	_test_paint_mask(ArenaLayout.arena_03())
	_test_paint_mask(ArenaLayout.arena_02())
	_test_paint_trail_and_steal()
	_test_capture_match_ends_on_time()
	_test_mutual_ko_has_winner()
	_test_exact_mutual_ko_tiebreak()
	_test_audio_assets()
	_test_featured_character_picks()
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
	var w := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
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
	_check(w.launch(0, Vector2.LEFT, 0.8), "launch accepted at rest")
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



func _test_paint_mask(layout: ArenaLayout) -> void:
	var paint := SimPaint.new(layout, 16.0)
	var floor_share: float = float(paint.paintable_cells) / float(paint.owners.size())
	_check(floor_share > 0.5 and floor_share < 0.98, "%s: %.0f%% of cells are paintable floor" % [layout.display_name, floor_share * 100.0])
	var hub: Vector2 = layout.size / 2.0
	var hub_cell: int = int(hub.y / 16.0) * paint.columns + int(hub.x / 16.0)
	_check(paint.owners[hub_cell] == SimPaint.BLOCKED, "%s: centre obstacle is not paintable" % layout.display_name)


func _test_paint_trail_and_steal() -> void:
	var w := _world(2)
	w.enable_paint()
	var a: SimBody = w.bodies[0]
	var b: SimBody = w.bodies[1]
	var start_a: float = w.coverage(a)
	_check(start_a > 0.0, "spawn splat paints some floor (%.2f%%)" % (start_a * 100.0))
	w.launch(a.id, Vector2.LEFT, 0.8)
	_run(w, 6.0)
	var after_a: float = w.coverage(a)
	_check(after_a > start_a * 3.0, "travelling paints a trail (%.2f%% -> %.2f%%)" % [start_a * 100.0, after_a * 100.0])
	# B drives straight over A's start position and takes cells
	var before_b: int = w.paint.cells_owned(b.id)
	var a_cells: int = w.paint.cells_owned(a.id)
	w.paint.stamp(b.id, w.layout.spawns[0], 60.0)
	_check(w.paint.cells_owned(a.id) < a_cells and w.paint.cells_owned(b.id) > before_b, "painting over a rival takes their cells")
	var total: int = 0
	for i: int in w.paint.owners.size():
		if w.paint.owners[i] >= 0:
			total += 1
	_check(total == w.paint.cells_owned(a.id) + w.paint.cells_owned(b.id), "per-player cell counts match the grid")


func _test_capture_match_ends_on_time() -> void:
	var w := SimWorld.new(ArenaLayout.arena_02(), SimTuning.new())
	var bots: Array[BotBrain] = []
	for i: int in 4:
		var b: SimBody = w.add_body(CharacterRoster.ids()[i], true, "B%d" % i, i)
		bots.append(BotBrain.new(w, b.id, 99 + i))
	w.tuning.damage_scale = 0.0  # nobody can be knocked out, so time must end it
	w.enable_paint()
	w.time_limit = 30.0
	w.running = true
	var elapsed: float = 0.0
	while not w.finished and elapsed < 60.0:
		for bot: BotBrain in bots:
			bot.update(1.0 / 60.0)
		w.step(1.0 / 60.0)
		elapsed += 1.0 / 60.0
	_check(w.finished and absf(elapsed - 30.0) < 0.1, "capture match ends when time runs out (%.1f s)" % elapsed)
	var top: SimBody = w.winner
	var ok: bool = top != null and top.placement == 1
	for b: SimBody in w.bodies:
		if ok and b != top:
			ok = w.coverage(b) < w.coverage(top)
	_check(ok, "winner has the most floor (%.1f%%)" % (w.coverage(top) * 100.0 if top else 0.0))


## Two players on low health collide head-on: both would hit 0 HP in the same
## step. The one moving into the hit takes less damage and must win (D-021).
func _test_mutual_ko_has_winner() -> void:
	var w := _world(2)
	var a: SimBody = w.bodies[0]
	var b: SimBody = w.bodies[1]
	a.position = Vector2(800, 540)
	b.position = Vector2(1000, 540)
	a.health = 3.0
	b.health = 3.0
	a.velocity = Vector2(2400, 0)
	b.velocity = Vector2(-600, 0)
	a.at_rest = false
	b.at_rest = false
	_run(w, 0.5)
	_check(w.finished, "mutual KO ends the match")
	_check(w.winner == a, "mutual KO goes to the attacker, not a draw")
	_check(a.alive and a.health >= 1.0, "mutual KO winner survives on at least 1 HP")


func _test_exact_mutual_ko_tiebreak() -> void:
	var w := _world(2)
	var a: SimBody = w.bodies[0]
	var b: SimBody = w.bodies[1]
	a.health = -4.0
	b.health = -2.0
	w._resolve_eliminations()
	_check(w.finished and w.winner == b, "simultaneous KO: less overkill wins")
	var w2 := _world(2)
	w2.bodies[0].health = -2.0
	w2.bodies[1].health = -2.0
	w2.bodies[0].damage_dealt = 10.0
	w2.bodies[1].damage_dealt = 30.0
	w2._resolve_eliminations()
	_check(w2.winner == w2.bodies[1], "equal overkill: more damage dealt wins")


func _test_audio_assets() -> void:
	var sound: GDScript = load("res://scripts/autoload/sound.gd")
	var names: Array[String] = []
	names.append_array(sound.SFX_NAMES)
	names.append_array(sound.MUSIC_NAMES)
	var missing: Array[String] = []
	for n: String in names:
		if not load(sound.AUDIO_DIR + n + ".ogg") is AudioStream:
			missing.append(n)
	_check(missing.is_empty(), "all %d sounds load %s" % [names.size(), str(missing) if missing else ""])


func _test_featured_character_picks() -> void:
	var stats_script: GDScript = load("res://scripts/autoload/player_stats.gd")
	var none: Dictionary = {}
	_check(stats_script.pick_most_played(none) == "", "no main before any match")
	var per: Dictionary = {
		"blaze": {"matches": 10, "wins": 3, "kos": 8, "deaths": 7},
		"robo": {"matches": 4, "wins": 3, "kos": 9, "deaths": 1},
		"quake": {"matches": 2, "wins": 2, "kos": 6, "deaths": 0},
	}
	_check(stats_script.pick_most_played(per) == "blaze", "most played is the main")
	_check(stats_script.pick_best_kd(per) == "robo", "best K/D ignores characters under 3 matches")
	_check(is_equal_approx(stats_script.kd_of(per["quake"]), 6.0), "K/D with no deaths is the KO count")
	per["robo"]["matches"] = 10
	per["robo"]["wins"] = 2
	_check(stats_script.pick_most_played(per) == "blaze", "most played tie goes to more wins")
