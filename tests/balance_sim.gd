extends SceneTree
## Headless balance simulation: bots fight bots and we measure match length,
## draws and how many hits a knockout takes. Run with:
##   godot --headless --path . -s res://tests/balance_sim.gd -- [matches=40] [preset=current]
## Presets: current, sweep, capture, traps, characters (per-character win rates).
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
	elif preset == "capture_damage":
		_capture_damage_report()
	elif preset.begins_with("traps"):
		# "traps" = every arena with traps off and on, "traps:lava_forge" = one arena
		_traps_report(preset.get_slice(":", 1) if preset.contains(":") else "")
	elif preset == "ko_pace":
		_ko_pace_report()
	elif preset.begins_with("characters"):
		# "characters" = Normal and Hard bots, "characters:1" = Normal only
		var levels: Array[int] = [1, 2]
		if preset.contains(":"):
			levels = [int(preset.get_slice(":", 1))]
		_character_report(levels)
	else:
		_report("shipped tuning", SimTuning.new())
	quit(0)


func _report(title: String, tuning: SimTuning) -> void:
	print("== %s: health %.0f, damage_scale %.2f, exponent %.2f, min speed %.0f" % [
		title, tuning.max_health, tuning.damage_scale, tuning.damage_exponent, tuning.min_damage_speed])
	print("arena        | lvl    | n | median s | p10 s | p90 s | draws | unfinished | hits/KO | one-shot KOs | launches/player")
	for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06, ArenaLayout.arena_07, ArenaLayout.arena_08]:
		for difficulty: int in [0, 1, 2]:
			for count: int in [2, 4, 8]:
				var t: SimTuning = tuning.duplicate() as SimTuning
				t.bot_difficulty = difficulty
				var s: Dictionary = run_batch(layout_fn, t, count, _matches, false)
				print(_row(s))


## Traps off against on (D-044), Normal bots.
func _traps_report(only: String) -> void:
	for entry: Dictionary in ArenaLayout.ARENAS:
		var id: String = entry["id"]
		if only != "" and id != only:
			continue
		for count: int in [2, 4, 8]:
			for on: bool in [false, true]:
				var make: Callable = func() -> ArenaLayout:
					var layout: ArenaLayout = ArenaLayout.by_id(id)
					if on:
						layout.enable_traps()
					return layout
				var t := SimTuning.new()
				print("traps %-3s | %s" % ["on" if on else "off", _row(run_batch(make, t, count, _matches, false))])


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
		layout.use_starts(count)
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
			w.start_capture()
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
		"kos": kos,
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
				for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06, ArenaLayout.arena_07, ArenaLayout.arena_08]:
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
	for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_04, ArenaLayout.arena_05, ArenaLayout.arena_06, ArenaLayout.arena_07, ArenaLayout.arena_08]:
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


## Capture damage (D-033): with the real 45 s clock, how often a match ends by
## knockouts before the clock, and when, for a few damage multipliers.
func _capture_damage_report() -> void:
	print("mult | players | lvl    | ended by KO | median end s (KO-ended) | KOs/match")
	for mult: float in [1.0, 0.5, 0.4, 0.3]:
		for count: int in [2, 4]:
			for difficulty: int in [1, 2]:
				var ko_ends: Array[float] = []
				var n: int = 0
				var kos: int = 0
				for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_05]:
					var t := SimTuning.new()
					t.bot_difficulty = difficulty
					t.capture_damage = mult
					var s: Dictionary = run_batch(layout_fn, t, count, _matches, true)
					for d: float in s["durations"]:
						n += 1
						if d < t.capture_time - 0.01:
							ko_ends.append(d)
					kos += int(round(s["kos"]))
				print("%.2f | %d | %-6s | %5.0f%% | %5.1f | %.2f" % [mult, count,
					BotBrain.LEVELS[difficulty]["name"], 100.0 * ko_ends.size() / maxf(1.0, n),
					_median(ko_ends), float(kos) / maxf(1.0, n)])


## How long a player who ONLY fights needs to knock everyone out at a given
## Capture damage multiplier (bots in Elimination play pure fighting). Target
## (D-033): a 1v1 KO win lands around the 45 s Capture clock, not well before.
func _ko_pace_report() -> void:
	print("mult | players | lvl    | KO-only median s | p10 s | done by 45 s")
	for mult: float in [1.0, 0.65, 0.5]:
		for count: int in [2, 4]:
			for difficulty: int in [1, 2]:
				var all: Array[float] = []
				for layout_fn: Callable in [ArenaLayout.arena_02, ArenaLayout.arena_03, ArenaLayout.arena_05]:
					var t := SimTuning.new()
					t.bot_difficulty = difficulty
					t.damage_scale *= mult
					var s: Dictionary = run_batch(layout_fn, t, count, _matches, false)
					all.append_array(s["durations"])
				all.sort()
				var early: int = 0
				for d: float in all:
					if d <= 45.0:
						early += 1
				print("%.2f | %d | %-6s | %5.1f | %5.1f | %3.0f%%" % [mult, count, BotBrain.LEVELS[difficulty]["name"],
					_median(all), all[all.size() / 10] if not all.is_empty() else 0.0, 100.0 * early / maxf(1.0, all.size())])


## Per-character balance (D-022): every character plays the same number of
## 1v1 duels against every other one and of 4-player free-for-alls with random
## opponents. A healthy roster keeps every win rate near the average
## (50% in duels, 25% in 4-player) with nobody far outside the pack.
func _character_report(levels: Array[int]) -> void:
	var ids: Array[String] = CharacterRoster.ids()
	for difficulty: int in levels:
		var duel_wins: Dictionary = {}
		var duel_games: Dictionary = {}
		var ffa_wins: Dictionary = {}
		var ffa_games: Dictionary = {}
		var ffa_place: Dictionary = {}
		var used: Dictionary = {}
		for id: String in ids:
			for d: Dictionary in [duel_wins, duel_games, ffa_wins, ffa_games, ffa_place, used]:
				d[id] = 0.0
		var t := SimTuning.new()
		t.bot_difficulty = difficulty
		var seed_n: int = 1
		# Duels: each pair plays `per_pair` games, alternating arenas and spawns
		var per_pair: int = maxi(2, _matches / 10)
		for i: int in ids.size():
			for j: int in range(i + 1, ids.size()):
				for g: int in per_pair:
					var layout_fn: Callable = ArenaLayout.arena_02 if g % 2 == 0 else ArenaLayout.arena_03
					var pick: Array[String] = [ids[i], ids[j]]
					if g % 4 >= 2:
						pick.reverse()
					var w: SimWorld = play_match(layout_fn, t, pick, seed_n)
					seed_n += 1
					for b: SimBody in w.bodies:
						duel_games[b.character_id] += 1.0
						used[b.character_id] += b.abilities_used
						if w.winner == b:
							duel_wins[b.character_id] += 1.0
		# Free-for-alls: random line-ups, each character appears equally often
		var rng := RandomNumberGenerator.new()
		rng.seed = 4242 + difficulty
		for m: int in _matches * 9:
			var pool: Array[String] = []
			pool.assign(ids)
			for k: int in range(pool.size() - 1, 0, -1):
				var r: int = rng.randi_range(0, k)
				var tmp: String = pool[k]
				pool[k] = pool[r]
				pool[r] = tmp
			var pick4: Array[String] = []
			pick4.assign(pool.slice(0, 4))
			var layout_fn2: Callable = ArenaLayout.arena_02 if m % 2 == 0 else ArenaLayout.arena_03
			var w2: SimWorld = play_match(layout_fn2, t, pick4, seed_n)
			seed_n += 1
			for b: SimBody in w2.bodies:
				ffa_games[b.character_id] += 1.0
				ffa_place[b.character_id] += b.placement if b.placement > 0 else 4
				used[b.character_id] += b.abilities_used
				if w2.winner == b:
					ffa_wins[b.character_id] += 1.0
		print("== Characters, %s bots: %d duels per pair, %d four-player matches" % [
			BotBrain.LEVELS[difficulty]["name"], per_pair, _matches * 9])
		print("character | duel win | 4p win | 4p avg place | abilities/match")
		var rows: Array = []
		for id: String in ids:
			var games: float = maxf(1.0, duel_games[id] + ffa_games[id])
			rows.append([id, duel_wins[id] / maxf(1.0, duel_games[id]), ffa_wins[id] / maxf(1.0, ffa_games[id]),
				ffa_place[id] / maxf(1.0, ffa_games[id]), used[id] / games])
		rows.sort_custom(func(x: Array, y: Array) -> bool: return x[1] + x[2] * 2.0 > y[1] + y[2] * 2.0)
		for row: Array in rows:
			print("%-9s | %7.0f%% | %5.0f%% | %12.2f | %5.1f" % [row[0], row[1] * 100.0, row[2] * 100.0, row[3], row[4]])


## Plays one all-bot match with the given characters and returns the world.
static func play_match(layout_fn: Callable, tuning: SimTuning, characters: Array[String], seed_value: int) -> SimWorld:
	var layout: ArenaLayout = layout_fn.call()
	layout.use_starts(characters.size())
	var w := SimWorld.new(layout, tuning)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value * 7919
	var spawns: Array[int] = []
	for i: int in layout.spawns.size():
		spawns.append(i)
	for i: int in range(spawns.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tmp: int = spawns[i]
		spawns[i] = spawns[j]
		spawns[j] = tmp
	var bots: Array[BotBrain] = []
	for i: int in characters.size():
		var b: SimBody = w.add_body(characters[i], true, characters[i], spawns[i])
		bots.append(BotBrain.new(w, b.id, rng.randi()))
	w.running = true
	while not w.finished and w.match_time < MAX_SECONDS:
		for bot: BotBrain in bots:
			bot.update(DT)
		w.step(DT)
	return w
