extends SceneTree
## Headless balance simulation: bots fight bots and we measure match length,
## draws and how many hits a knockout takes. Run with:
##   godot --headless --path . -s res://tests/balance_sim.gd -- [matches=40] [preset=current]
## `preset` is "current" (the shipped tuning) or "sweep" (a grid of
## health / damage values, used to pick the defaults; see docs/BALANCE.md).

const DT: float = 1.0 / 60.0
const MAX_SECONDS: float = 600.0

var _matches: int = 40


func _initialize() -> void:
	var preset: String = "current"
	for arg: String in OS.get_cmdline_user_args():
		if arg.is_valid_int():
			_matches = int(arg)
		else:
			preset = arg
	if preset == "sweep":
		_sweep()
	elif preset == "capture":
		_capture_report()
	else:
		_report("shipped tuning", SimTuning.new())
	quit(0)


func _report(title: String, tuning: SimTuning) -> void:
	print("== %s: health %.0f, damage_scale %.2f, exponent %.2f, min speed %.0f" % [
		title, tuning.max_health, tuning.damage_scale, tuning.damage_exponent, tuning.min_damage_speed])
	print("arena        | lvl    | n | median s | p10 s | p90 s | draws | unfinished | hits/KO | one-shot KOs | launches/player")
	for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06]:
		for difficulty: int in [0, 1, 2]:
			for count: int in [2, 4, 8]:
				var t: SimTuning = tuning.duplicate() as SimTuning
				t.bot_difficulty = difficulty
				var s: Dictionary = run_batch(layout_fn, t, count, _matches, false)
				print(_row(s))


func _row(s: Dictionary) -> String:
	return "%-12s | %-6s | %d | %8.1f | %5.1f | %5.1f | %4.0f%% | %9.0f%% | %7.1f | %11.0f%% | %5.1f" % [
		s["arena"], s["level"], s["count"], s["median"], s["p10"], s["p90"],
		s["draw_rate"] * 100.0, s["unfinished_rate"] * 100.0, s["hits_per_ko"],
		s["one_shot_rate"] * 100.0, s["launches"]]


## Plays `matches` all-bot matches and returns summary statistics.
static func run_batch(layout_fn: Callable, tuning: SimTuning, count: int, matches: int, capture: bool) -> Dictionary:
	var durations: Array[float] = []
	var draws: int = 0
	var unfinished: int = 0
	var kos: int = 0
	var one_shots: int = 0
	var hits_on_victims: int = 0
	var launches: int = 0
	var timed_out: int = 0
	var ko_times: Array[float] = []
	var layout: ArenaLayout = null
	for m: int in matches:
		layout = layout_fn.call()
		var w := SimWorld.new(layout, tuning)
		var spawn_order: Array[int] = []
		for i: int in layout.spawns.size():
			spawn_order.append(i)
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (m + 1) + count * 31
		for i: int in range(spawn_order.size() - 1, 0, -1):
			var j: int = rng.randi_range(0, i)
			var tmp: int = spawn_order[i]
			spawn_order[i] = spawn_order[j]
			spawn_order[j] = tmp
		var bots: Array[BotBrain] = []
		for i: int in count:
			var b: SimBody = w.add_body("rammer", true, "B%d" % i, spawn_order[i])
			bots.append(BotBrain.new(w, b.id, rng.randi()))
		if capture:
			w.enable_paint()
			w.time_limit = tuning.capture_time
		var hits_taken: Dictionary = {}
		w.impact.connect(func(a: SimBody, b: SimBody, _p: Vector2, _s: float, da: float, db: float) -> void:
			if da >= 1.0:
				hits_taken[a.id] = int(hits_taken.get(a.id, 0)) + 1
			if db >= 1.0:
				hits_taken[b.id] = int(hits_taken.get(b.id, 0)) + 1)
		w.eliminated.connect(func(body: SimBody, _by: SimBody) -> void:
			ko_times.append(w.match_time))
		w.running = true
		while not w.finished and w.match_time < MAX_SECONDS:
			for bot: BotBrain in bots:
				bot.update(DT)
			w.step(DT)
		if not w.finished:
			unfinished += 1
			continue
		durations.append(w.match_time)
		if capture and w.time_limit > 0.0 and w.match_time >= w.time_limit:
			timed_out += 1
		if w.winner == null:
			draws += 1
		for b: SimBody in w.bodies:
			launches += b.launches
			if not b.alive:
				kos += 1
				var h: int = int(hits_taken.get(b.id, 0))
				hits_on_victims += h
				if h <= 1:
					one_shots += 1
	durations.sort()
	var n: int = durations.size()
	return {
		"arena": layout.display_name,
		"level": BotBrain.LEVELS[tuning.bot_difficulty]["name"],
		"count": count,
		"median": durations[n / 2] if n > 0 else 0.0,
		"p10": durations[n / 10] if n > 0 else 0.0,
		"p90": durations[mini(n - 1, n * 9 / 10)] if n > 0 else 0.0,
		"draw_rate": float(draws) / maxf(1.0, n),
		"unfinished_rate": float(unfinished) / matches,
		"hits_per_ko": float(hits_on_victims) / maxf(1.0, kos),
		"one_shot_rate": float(one_shots) / maxf(1.0, kos),
		"launches": float(launches) / maxf(1.0, n * count),
		"timeout_rate": float(timed_out) / maxf(1.0, n),
		"first_ko_median": _median(ko_times),
		"durations": durations,
	}


static func _median(values: Array[float]) -> float:
	if values.is_empty():
		return 0.0
	var v: Array[float] = values.duplicate()
	v.sort()
	return v[v.size() / 2]


func _sweep() -> void:
	print("health | dmg   | exp  | median s 2p/4p/8p (Stone/Ice, Normal bots) | draws | hits/KO | one-shot")
	for dmg: float in [0.5, 0.35, 0.25, 0.2]:
		for expo: float in [1.5, 1.3]:
			var t := SimTuning.new()
			t.damage_scale = dmg
			t.damage_exponent = expo
			t.bot_difficulty = 1
			var medians: Array[String] = []
			var draw_sum: float = 0.0
			var hits_sum: float = 0.0
			var one_sum: float = 0.0
			var rows: int = 0
			for count: int in [2, 4, 8]:
				var parts: Array[String] = []
				for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06]:
					var s: Dictionary = run_batch(layout_fn, t, count, _matches, false)
					parts.append("%.0f" % s["median"])
					draw_sum += s["draw_rate"]
					hits_sum += s["hits_per_ko"]
					one_sum += s["one_shot_rate"]
					rows += 1
				medians.append("/".join(parts))
			print("%6.0f | %.2f | %.2f | %-42s | %4.0f%% | %6.1f | %6.0f%%" % [
				t.max_health, dmg, expo, "  ".join(medians), draw_sum / rows * 100.0,
				hits_sum / rows, one_sum / rows * 100.0])


func _capture_report() -> void:
	print("Capture mode (shipped tuning): share of matches decided by the clock vs by KO")
	print("arena        | lvl    | n | KO-only median s | clock 30 s | clock 45 s | clock 60 s | clock 90 s")
	for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06]:
		for difficulty: int in [0, 1, 2]:
			for count: int in [2, 4, 8]:
				var t := SimTuning.new()
				t.bot_difficulty = difficulty
				t.capture_time = MAX_SECONDS
				var s: Dictionary = run_batch(layout_fn, t, count, _matches, true)
				var cells: Array[String] = []
				for clock: float in [30.0, 45.0, 60.0, 90.0]:
					var ended_by_time: int = 0
					for d: float in s["durations"]:
						if d >= clock:
							ended_by_time += 1
					cells.append("%5.0f%% time" % (100.0 * ended_by_time / maxf(1.0, s["durations"].size())))
				print("%-12s | %-6s | %d | %16.1f | %s" % [
					s["arena"], s["level"], s["count"], s["median"], " | ".join(cells)])
