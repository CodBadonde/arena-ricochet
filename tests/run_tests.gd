extends SceneTree
## Headless simulation tests. Run with:
##   godot --headless --path . -s res://tests/run_tests.gd
##   godot --headless --path . -s res://tests/run_tests.gd -- --online   (only the online tests)
## Exits with code 1 if any test fails.

var _failures: int = 0
var _count: int = 0


func _initialize() -> void:
	SeasonCatalog.season_one_start = "2026-12-21"  # a fixed calendar; the preseason has its own test
	if "--online" in OS.get_cmdline_user_args():
		_online_tests()
		_finish()
		return
	_test_launch_moves_and_stops()
	_test_no_launch_while_moving()
	_test_head_on_beats_glancing()
	_test_no_tunnelling_at_max_speed()
	for layout: ArenaLayout in ArenaLayout.all():
		_test_bot_match_finishes(layout)
		_test_paint_mask(layout)
		_test_spawns_clear(layout)
		_test_trap_layout(layout.id)
	_test_arena_ids_round_trip()
	_test_arena_traits()
	_test_paint_trail_and_steal()
	_test_crown_rules()
	_test_crown_ends()
	_test_crown_bots()
	_test_event_calendar()
	_test_event_rewards()
	_test_capture_match_ends_on_time()
	_test_capture_lowers_damage()
	_test_mutual_ko_has_winner()
	_test_exact_mutual_ko_tiebreak()
	_test_audio_assets()
	_test_sweeps()
	_test_graphics()
	_test_battle_feel()
	_test_featured_character_picks()
	_test_bank_shot_tracking()
	_test_economy_new_profile()
	_test_economy_match_rewards()
	_test_economy_daily_cap_and_drops()
	_test_economy_level_road_and_unlocks()
	_test_economy_challenges()
	_test_economy_achievements_and_save()
	_test_titles()
	_test_clear_goals()
	_test_unseen_rewards()
	_test_safe_save()
	_test_tumble_wall()
	_test_tumble_shots()
	_test_tumble_hero_and_end()
	_test_tumble_every_day()
	_test_tumble_pay()
	_test_menu_tour()
	_test_results_numbers()
	_test_skins()
	_test_season_dates_and_ranks()
	_test_reminder_plan()
	_test_trophies_from_matches()
	_test_season_pass_rewards()
	_test_attention()
	_test_login_gifts()
	_test_season_pass_pace()
	_test_season_rollover()
	_test_character_stats()
	_test_ability_rules()
	_test_abilities_hit_effects()
	_test_abilities_area_effects()
	_test_abilities_movement()
	_test_bots_use_abilities()
	_test_second_wave_abilities()
	_test_every_ability_fires()
	_test_ability_tuning_never_missing()
	_test_character_art_complete()
	_test_round2_art_complete()
	_test_emote_art_complete()
	_test_emote_rules()
	_test_token_faces()
	_test_winner_poses()
	_test_shop_fighter_of_the_day()
	_test_tutorial_steps()
	_test_tutorial_hit_is_reachable()
	_test_gear_and_spring()
	_test_vortex()
	_test_solid_traps()
	_test_breakables()
	_test_bots_smash()
	_test_ember_push()
	_test_break_paint()
	_test_net_break_state()
	_test_bots_use_vortex()
	_test_net_traps()
	for id: String in ["stone_ruins", "brassworks"]:
		_test_start_spots(id)
	_test_brassworks_floor()
	_test_round3_art_complete()
	_test_steady_power()
	_test_knock_recovery()
	_test_idling()
	_test_trophies_need_a_fight()
	_test_volt_duel()
	_test_twin_shrines()
	_online_tests()
	_finish()


func _online_tests() -> void:
	_test_net_protocol()
	_test_net_emotes()
	_test_player_looks()
	_test_net_room_rules()
	_test_hero_draft()
	_test_hero_draft_full()
	_test_net_picks()
	_test_net_mirror_matches_server(NetProtocol.MODE_ELIMINATION)
	_test_net_mirror_matches_server(NetProtocol.MODE_CAPTURE)
	_test_net_zones()
	_test_net_security_rules()
	_test_net_rejoin(NetProtocol.MODE_ELIMINATION)
	_test_net_rejoin(NetProtocol.MODE_CAPTURE)
	_test_net_abandoned_room()
	_test_net_starts()
	_test_predicted_wall_flight()
	_test_predicted_hit_waits()
	_test_predicted_launch_refused()
	_test_predicted_match_stays_true()
	_test_predicted_traps()
	_test_predicted_smash()
	_test_insight_rules()
	_test_insight_store()
	_test_account_codes()
	_test_account_store()
	_test_account_google()
	_test_account_save_data()
	_test_rewards_same_on_both()
	_test_rewards_cheats()
	_test_rewards_dates()
	_test_rewards_receipts()
	_test_rewards_opening()
	_test_rewards_owned_online()
	_test_name_filter()
	_test_safety_names_and_blocks()
	_test_safety_reports()
	_test_safety_matching()


func _finish() -> void:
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


func _trap_world(arena: String, count: int = 1) -> SimWorld:
	var layout: ArenaLayout = ArenaLayout.by_id(arena)
	layout.enable_traps()
	var w := SimWorld.new(layout, SimTuning.new())
	for i: int in count:
		w.add_body("rammer", true, "B%d" % i, i)
	w.running = true
	return w


## Every arena has a trap; layouts are fair, clear of spawns, and bots finish on them.
func _test_trap_layout(id: String) -> void:
	var w := _trap_world(id, 4)
	var layout: ArenaLayout = w.layout
	_check(not layout.traps.is_empty() and layout.trap_text() != "", "%s has traps" % id)
	var fair: bool = true
	var clear: bool = true
	var breakables: int = 0
	for t: Dictionary in layout.traps:
		var turned: Vector2 = layout.size - Vector2(t["c"])
		fair = fair and layout.traps.any(func(o: Dictionary) -> bool: return turned.distance_to(o["c"]) < 1.0)
		for count: int in range(2, 9):
			for s: Vector2 in ArenaLayout.start_spots(count, id):
				clear = clear and s.distance_to(t["c"]) > 46.0 + 100.0
		_check(ResourceLoader.exists("res://assets/props/%s.png" % t["art"]), "%s trap art exists" % id)
		if t.has("hits"):
			breakables += 1
			_check(ResourceLoader.exists("res://assets/props/%s_broken.png" % t["art"])
				and (int(t["hits"]) < 2 or ResourceLoader.exists("res://assets/props/%s_cracked.png" % t["art"])), "%s broken art exists" % id)
		if t.has("hits"):
			continue  # breakables only match across the middle (D-050)
		var mirrored := Vector2(layout.size.x - Vector2(t["c"]).x, Vector2(t["c"]).y)
		fair = fair and layout.traps.any(func(o: Dictionary) -> bool: return mirrored.distance_to(o["c"]) < 1.0)
	_check(fair, "%s traps are the same turned upside down" % id)
	_check(clear, "%s traps keep clear of spawns" % id)
	_check(breakables == (2 if ArenaLayout.BREAKABLES.has(id) else 0) and layout.traps.size() == 2 + breakables,
		"%s has two power-ups and two breakables, if any" % id)
	for i: int in layout.traps.size():
		if layout.traps[i].has("hits"):
			_check(_ways_round(w, i), "%s: a token fits round breakable %d" % [id, i])
	var bots: Array[BotBrain] = []
	for b: SimBody in w.bodies:
		bots.append(BotBrain.new(w, b.id, 40 + b.id))
	var used: Array[int] = [0]
	w.trap_used.connect(func(_k: String, _i: int, _b: SimBody, _p: Vector2) -> void: used[0] += 1)
	var inside: bool = true
	while not w.finished and w.match_time < 400.0:
		for bot: BotBrain in bots:
			bot.update(1.0 / 60.0)
		w.step(1.0 / 60.0)
		for b: SimBody in w.bodies:
			inside = inside and layout.bounds.has_point(b.position)
	_check(w.finished and inside, "%s bot match with traps finishes in bounds (%.0f s, %d pad uses)" % [id, w.match_time, used[0]])


## Speed left after rolling `power` right across the trap from 250 px away.
func _roll_over(w: SimWorld, trap: int, speed: float) -> float:
	var b: SimBody = w.bodies[0]
	var c: Vector2 = w.layout.traps[trap]["c"]
	b.position = c - Vector2(150, 0)
	b.velocity = Vector2.RIGHT * speed
	b.at_rest = false
	while b.position.x < c.x + 100.0 and not b.at_rest:
		w.step(1.0 / 60.0)
	return b.speed()


func _test_gear_and_spring() -> void:
	var w := _trap_world("lava_forge")
	var cap: float = w.traps.speed_ceiling(w.bodies[0])
	var boosted: float = _roll_over(w, 0, 1500.0)
	var resting: float = _roll_over(w, 0, 1500.0)
	_check(boosted > resting * 1.2, "gear speeds a token up (%.0f vs %.0f)" % [boosted, resting])
	_run(w, w.tuning.gear_rest + 0.1)
	_check(w.traps.is_ready(0), "gear works again after its rest")
	_check(_roll_over(w, 0, cap) <= cap, "gear never passes a full-power launch")
	_run(w, w.tuning.gear_rest + 0.1)
	_check(_roll_over(w, 0, cap + 800.0) > cap, "gear never slows a faster token down")
	var v := _trap_world("stone_ruins")
	var b: SimBody = v.bodies[0]
	_roll_over(v, 0, 1500.0)
	_check(v.traps.is_ready(0), "a spring waits for someone who is hurt")
	b.health = 50.0
	_roll_over(v, 0, 1500.0)
	_check(is_equal_approx(b.health, 50.0 + v.tuning.vine_heal) and not v.traps.is_ready(0), "a healing spring heals once, then rests")
	_roll_over(v, 0, 1500.0)
	_check(is_equal_approx(b.health, 50.0 + v.tuning.vine_heal), "a resting spring does nothing")


func _test_vortex() -> void:
	var w := _trap_world("sunken_ruins")
	var b: SimBody = w.bodies[0]
	var a: Vector2 = w.layout.traps[0]["c"]
	var z: Vector2 = w.layout.traps[1]["c"]
	b.position = a + Vector2(20, 200)
	var cast: Dictionary = w.cast_circle(b.position, Vector2.UP, 500.0, b.radius, b)
	_check(cast.has("via") and Vector2(cast["point"]).distance_to(z + Vector2(20, -300)) < 10.0, "aim line comes out of the other vortex")
	b.velocity = Vector2.UP * 1500.0
	b.at_rest = false
	while b.position.y > a.y - 100.0:
		w.step(1.0 / 60.0)
	_check(absf(b.position.x - z.x - 20.0) < 1.0, "token comes out of the other vortex")
	_check(b.velocity.normalized().dot(Vector2.UP) > 0.999 and b.speed() > 1000.0, "vortex keeps direction and speed")
	_check(w.traps.open_vortex_at(a) < 0 and w.traps.open_vortex_at(z) < 0, "both ends close after a trip")
	b.position = z
	b.velocity = Vector2.ZERO
	b.at_rest = true
	_run(w, w.tuning.vortex_rest + 0.5)
	_check(b.position.distance_to(z) < 1.0 and w.traps.open_vortex_at(z) == 1, "a token resting on a vortex stays put")
	w.launch(0, Vector2.UP, 0.6)
	_run(w, 0.3)
	_check(absf(b.position.x - z.x) < 1.0, "launching off a vortex does not send you through")


func _test_solid_traps() -> void:
	for id: String in ["desert_temple", "ice_temple"]:
		var w := _trap_world(id)
		var b: SimBody = w.bodies[0]
		var c: Vector2 = w.layout.traps[0]["c"]
		var before: Array[float] = [0.0]
		b.position = c - Vector2(0, 200)
		b.velocity = Vector2.DOWN * 1200.0
		b.at_rest = false
		w.wall_hit.connect(func(_b: SimBody, _p: Vector2, _n: Vector2, s: float, _bump: bool) -> void: before[0] = s)
		while b.velocity.y > 0.0:
			w.step(1.0 / 240.0)
		var ratio: float = b.speed() / before[0]
		if id == "desert_temple":
			_check(ratio > 0.96 and ratio <= 1.001, "tablet bounce loses no speed (%.2f)" % ratio)
			_check(is_equal_approx(b.flight_power, w.tuning.tablet_power), "bouncing off a power block makes the flight hit harder")
			_run_until_rest(w, b)
			_check(is_equal_approx(b.flight_power, 1.0), "the power block wears off when you stop")
		else:
			_check(ratio > 1.1, "crystal bounce adds speed (%.2f)" % ratio)
			b.position = c - Vector2(0, 200)
			b.velocity = Vector2.DOWN * w.traps.speed_ceiling(b)
			while b.velocity.y > 0.0:
				w.step(1.0 / 240.0)
			_check(b.speed() <= w.traps.speed_ceiling(b) + 1.0, "crystal never passes a full-power launch")


## No gap between the breakable and a wall or obstacle is too narrow for a token.
func _ways_round(w: SimWorld, trap: int) -> bool:
	var sides: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	for solid: Dictionary in w.layout.capsules + w.layout.circles:
		var line: Dictionary = {"a": solid.get("a", solid.get("c")), "b": solid.get("b", solid.get("c")), "r": solid["r"]}
		if int(solid.get("break", -1)) == trap:
			sides.append(line)
		else:
			others.append(line)
	for x: Dictionary in sides:
		if not w.layout.bounds.grow(-94.0).has_point(x["a"]):
			return false
		for y: Dictionary in others:
			var near: PackedVector2Array = Geometry2D.get_closest_points_between_segments(x["a"], x["b"], y["a"], y["b"])
			if near[0].distance_to(near[1]) - float(x["r"]) - float(y["r"]) < 94.0:
				return false
	return not sides.is_empty()


## Throws the token down at breakable `trap` and returns how it left: [velocity, events].
func _throw_at(w: SimWorld, trap: int, speed: float) -> Array:
	var b: SimBody = w.bodies[0]
	var c: Vector2 = w.layout.traps[trap]["c"]
	var seen: Array[String] = []
	var note: Callable = func(kind: String, index: int, _b: SimBody, _p: Vector2) -> void:
		if index == trap:
			seen.append(kind)
	w.trap_used.connect(note)
	b.velocity = Vector2.ZERO
	b.position = w.layout.spawns[0]
	_run(w, 0.2)  # hits right after each other count as one
	b.position = c - Vector2(0, 118)
	b.velocity = Vector2.DOWN * speed
	b.at_rest = false
	_run(w, 0.1)
	w.trap_used.disconnect(note)
	return [b.velocity, seen]


func _test_breakables() -> void:
	var w := _trap_world("stone_ruins")
	var b: SimBody = w.bodies[0]
	b.ability_wait = b.ability_cooldown
	var soft: Array = _throw_at(w, 2, 500.0)
	_check(soft[0].y < 0.0 and soft[1].is_empty() and w.traps.damage_state(2) == 0, "a soft bump bounces off a crate and does nothing")
	var first: Array = _throw_at(w, 2, 1200.0)
	_check(first[0].y < 0.0 and first[1] == ["crack"] and w.traps.damage_state(2) == 1, "a solid hit cracks a crate once and bounces")
	var waiting: float = b.ability_wait
	var second: Array = _throw_at(w, 2, 1200.0)
	_check(second[0].y > 500.0 and second[1] == ["smash"] and w.traps.is_broken(2), "the next one breaks it and carries on through")
	_check(waiting - b.ability_wait > b.ability_cooldown * w.tuning.smash_charge - 0.01, "breaking a crate charges the ability")
	var third: Array = _throw_at(w, 2, 1200.0)
	_check(third[0].y > second[0].y and third[1].is_empty(), "a broken crate is out of the way")
	var c: Vector2 = w.layout.traps[2]["c"]
	_check(w.cast_circle(c - Vector2(0, 150), Vector2.DOWN, 280.0, 46.0, b)["hit"] == false, "the aim line goes through a broken crate")
	_check(w.cast_circle(Vector2(w.layout.traps[3]["c"]) - Vector2(0, 150), Vector2.DOWN, 280.0, 46.0, b).get("break", -1) == 3, "the aim line stops at a whole one")
	var full: Array = _throw_at(w, 3, 2400.0)
	_check(full[0].y > 1200.0 and full[1] == ["smash"], "a full-power hit goes straight through a whole crate")
	var d := _trap_world("desert_temple")
	_check(_throw_at(d, 2, 1000.0)[1] == ["smash"], "an urn breaks on the first solid hit")


func _test_bots_smash() -> void:
	var w := _trap_world("stone_ruins", 2)
	var c: Vector2 = w.layout.traps[2]["c"]
	w.bodies[0].position = c - Vector2(170, 0)
	w.bodies[1].position = c + Vector2(170, 0)
	w.tuning.bot_difficulty = 0
	var shot: Dictionary = BotBrain.new(w, 0, 5)._plan_to(w.bodies[0], w.bodies[1])
	_check(not shot.is_empty() and Vector2(shot["dir"]).dot(Vector2.RIGHT) > 0.999 and shot["length"] >= 850.0, "bots shoot hard at a crate in their way")


func _test_ember_push() -> void:
	var w := _trap_world("lava_forge", 2)
	var other: SimBody = w.bodies[1]
	other.position = Vector2(w.layout.traps[2]["c"]) + Vector2(150, 0)
	other.at_rest = true
	var health: float = other.health
	_throw_at(w, 2, 2400.0)
	_check(other.velocity.x > 100.0 and other.health == health, "an ember crate pushes others away and never hurts")


func _test_break_paint() -> void:
	var w := _trap_world("ice_temple")
	w.start_capture()
	var c: Vector2 = w.layout.traps[2]["c"]
	var cell: int = int(c.y / w.paint.cell_size) * w.paint.columns + int(c.x / w.paint.cell_size)
	_check(w.paint.owners[cell] == SimPaint.NO_OWNER, "floor under a crate counts as floor")
	w.bodies[0].position = c - Vector2(300, 0)
	_throw_at(w, 2, 2400.0)
	_check(w.paint.owners[cell] == 0, "breaking a crate splashes paint where it stood")


## Crate state reaches phones by snapshot, also after coming back mid-match.
func _test_net_break_state() -> void:
	var w := _trap_world("lava_forge")
	var phone := _trap_world("lava_forge")
	_throw_at(w, 2, 1200.0)
	_throw_at(w, 3, 2400.0)
	phone.traps.unpack_damage(w.traps.pack_damage())
	_check(phone.traps.damage_state(2) == 1 and phone.traps.is_broken(3), "crate damage survives the trip to a phone")
	phone.traps.mark_used(2, SimTraps.SMASH)
	phone.traps.unpack_damage(w.traps.pack_damage(), true)
	_check(phone.traps.is_broken(2), "a crate you just broke doesn't pop back")
	phone.traps.unpack_damage(w.traps.pack_damage())
	_check(phone.traps.damage_state(2) == 1, "the server has the last word on crates")


func _test_bots_use_vortex() -> void:
	var w := _trap_world("sunken_ruins", 2)
	# Shooter left of the left vortex, target right of the right one: the well blocks the straight line
	w.bodies[0].position = Vector2(w.layout.traps[0]["c"]) - Vector2(200, 0)
	w.bodies[1].position = Vector2(w.layout.traps[1]["c"]) + Vector2(200, 0)
	var bot := BotBrain.new(w, 0, 5)
	var shot: Dictionary = bot._plan_vortex(w.bodies[0], w.bodies[1])
	_check(not shot.is_empty() and Vector2(shot["dir"]).dot(Vector2.RIGHT) > 0.999, "bots aim through the vortex")


func _test_net_traps() -> void:
	var room := NetRoom.new("TRAPS", 3)
	room.arena_id = "lava_forge"
	room.add_member(1, "ANA", "rammer")
	room.start(1)
	var mirror: NetMirror = null
	for item: Array in room.take_outbox():
		if int(item[2][0]) == NetProtocol.S_START:
			mirror = NetMirror.new(item[2][1])
	_check(mirror.layout.traps.size() == room.world.layout.traps.size(), "phone gets the server's traps")
	var seen: Array[int] = [0]
	mirror.world.trap_used.connect(func(kind: String, index: int, b: SimBody, _p: Vector2) -> void:
		if kind == SimTraps.GEAR and index == 0 and b.id == 0:
			seen[0] += 1)
	room._bots.clear()
	room.countdown = 0.0
	room.world.running = true
	room.world.bodies[0].position = Vector2(room.world.layout.traps[0]["c"]) - Vector2(200, 0)
	room.world.bodies[0].velocity = Vector2(1500, 0)
	room.world.bodies[0].at_rest = false
	for _i: int in 60:
		room.step(1.0 / 60.0)
		for item: Array in room.take_outbox():
			if int(item[2][0]) == NetProtocol.S_SNAPSHOT:
				mirror.on_snapshot(item[2])
			elif int(item[2][0]) == NetProtocol.S_EVENTS:
				mirror.on_events(item[2])
		mirror.update(1.0 / 60.0)
	_check(seen[0] == 1 and not mirror.world.traps.is_ready(0), "phone sees the gear go off and rest")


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
	_check((paint.owners[hub_cell] == SimPaint.BLOCKED) != layout.open_middle, "%s: the centre is paintable only where it is open floor" % layout.display_name)


## Every spawn point is open floor, clear of walls and obstacles by a token's width.
func _test_spawns_clear(layout: ArenaLayout) -> void:
	var clear: bool = layout.spawns.size() >= 8
	var r: float = SimTuning.new().token_radius
	var spots: Array[Vector2] = []
	for count: int in range(2, 9):
		spots.append_array(ArenaLayout.start_spots(count, layout.id))
	for p: Vector2 in spots:
		if not layout.bounds.grow(-r).has_point(p):
			clear = false
		for cap: Dictionary in layout.capsules:
			var c: Vector2 = Geometry2D.get_closest_point_to_segment(p, cap["a"], cap["b"])
			if p.distance_to(c) < float(cap["r"]) + r:
				clear = false
		for circ: Dictionary in layout.circles:
			if p.distance_to(circ["c"]) < float(circ["r"]) + r:
				clear = false
	_check(clear, "%s: every start spot is clear of walls and obstacles" % layout.display_name)


func _test_arena_ids_round_trip() -> void:
	var ok: bool = true
	for a: Dictionary in ArenaLayout.ARENAS:
		var layout: ArenaLayout = ArenaLayout.by_id(String(a["id"]))
		ok = ok and layout.id == a["id"] and layout.display_name == a["name"] and ResourceLoader.exists(layout.background_path)
	_check(ok and ArenaLayout.ARENAS.size() == 7, "all 7 arenas load by id with their art")


## The arena step of the match setup describes what makes each arena different.
func _test_arena_traits() -> void:
	_check(ArenaLayout.by_id("ice_temple").trait_text().contains("Slippery")
		and ArenaLayout.by_id("lava_forge").trait_text().contains("bouncy")
		and ArenaLayout.by_id("desert_temple").trait_text().contains("Grippy")
		and ArenaLayout.by_id("stone_ruins").trait_text() == "Classic bounce", "arena cards name each arena's twist")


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


## Capture (D-033): same hit, much less damage, so knockouts only come late.
func _crown_world(count: int = 3) -> SimWorld:
	var w := SimWorld.new(ArenaLayout.by_id("twin_shrines"), SimTuning.new())
	for i: int in count:
		w.add_body("rammer", true, "B%d" % i, i)
	w.start_crown()
	w.running = true
	return w


## Rams body `a` into body `b` at `speed`, away from the walls.
func _ram(w: SimWorld, a: int, b: int, speed: float) -> void:
	w.bodies[b].position = Vector2(960, 400)
	w.bodies[b].velocity = Vector2.ZERO
	w.bodies[a].position = Vector2(960 - 100, 400)
	w.bodies[a].velocity = Vector2(speed, 0)
	w.bodies[a].at_rest = false
	_run(w, 0.05)


func _test_crown_rules() -> void:
	var w := _crown_world()
	var taken: Array = []
	w.crown.taken.connect(func(b: SimBody, from: SimBody) -> void: taken.append([b.id, from.id if from != null else -1]))
	_check(w.crown.holder == SimCrown.NOBODY and w.crown.position == w.layout.bounds.get_center(), "crown: starts loose in the middle")
	for id: String in EventCatalog.ARENAS:
		var there := SimWorld.new(ArenaLayout.by_id(id), SimTuning.new())
		_check(not there.cast_circle(there.layout.bounds.get_center(), Vector2.UP, 1.0, there.tuning.token_radius)["hit"], "crown: %s has an open middle" % id)
	_run(w, 0.5)
	_check(w.bodies.all(func(b: SimBody) -> bool: return b.crown_time == 0.0), "crown: nobody scores while it is loose")
	w.bodies[0].position = w.crown.position + Vector2(70, 0)
	_run(w, 1.0)
	_check(taken == [[0, -1]] and absf(w.bodies[0].crown_time - 1.0) < 0.05, "crown: touching it takes it, a second is a second (%.2f)" % w.bodies[0].crown_time)
	_ram(w, 1, 0, 100.0)
	_check(w.crown.holder == 0, "crown: a nudge doesn't steal it")
	_ram(w, 0, 1, 1500.0)
	_check(w.crown.holder == 0, "crown: the holder keeps it when ramming someone")
	_ram(w, 1, 0, 1500.0)
	_check(w.crown.holder == 1 and taken[-1] == [1, 0] and w.bodies[1].crown_steals == 1, "crown: ramming the holder steals it")
	_ram(w, 2, 1, 1500.0)
	_check(w.crown.holder == 1, "crown: it can't be stolen again straight away")
	_run(w, w.tuning.crown_guard)
	_ram(w, 2, 1, 1500.0)
	_check(w.crown.holder == 2, "crown: a moment later it can")
	w.bodies[2].health = 0.0
	w._last_hitter[2] = 0
	w.step(1.0 / 60.0)
	_check(w.crown.holder == 0, "crown: knocking out the holder takes it")
	var d := _crown_world()
	d.crown._give(d.bodies[0], null)
	d.bodies[0].health = 0.0
	d.step(1.0 / 60.0)
	_check(d.crown.holder == SimCrown.NOBODY and d.crown.position == d.bodies[0].position, "crown: it stays where a holder fell on their own")


func _test_crown_ends() -> void:
	var w := _crown_world()
	w.crown._give(w.bodies[1], null)
	w.bodies[0].crown_time = 5.0
	w.bodies[1].crown_time = w.tuning.crown_goal - 0.5
	_run(w, 0.4)
	_check(not w.finished, "crown: not before the goal")
	_run(w, 0.2)
	_check(w.finished and w.winner == w.bodies[1] and w.bodies[0].placement == 2 and w.bodies[2].placement == 3, "crown: reaching the goal wins, the rest are ranked by crown time")
	var s: Dictionary = PlayerProgress.summary_from_match(w, w.bodies[1], w.is_capture())
	_check(s["event"] and s["crown"] == EventCatalog.MAX_SECONDS and s["took_part"] and not s["capture"], "crown: the summary counts all %d seconds, and not as Capture" % EventCatalog.MAX_SECONDS)
	_check(EventCatalog.MAX_SECONDS == roundi(SimTuning.new().crown_goal) and is_equal_approx(_shipped_tuning().crown_goal, SimTuning.new().crown_goal), "crown: rewards and rules agree on the goal")
	var t := _crown_world()
	t.bodies[2].crown_time = 3.0
	t.match_time = t.time_limit - 0.01
	t.step(1.0 / 60.0)
	_check(t.finished and t.winner == t.bodies[2], "crown: the most crown time wins when the clock runs out")


## The tuning the game ships with.
func _shipped_tuning() -> SimTuning:
	return load("res://resources/default_tuning.tres") as SimTuning


func _test_crown_bots() -> void:
	var decided: int = 0
	var steals: int = 0
	for m: int in 6:
		var layout: ArenaLayout = ArenaLayout.by_id(EventCatalog.arena(m))
		layout.enable_traps()
		layout.use_starts(EventCatalog.SEATS)
		var w := SimWorld.new(layout, SimTuning.new())
		var bots: Array[BotBrain] = []
		for i: int in EventCatalog.SEATS:
			w.add_body("rammer", true, "B", i)
			bots.append(BotBrain.new(w, i, m * 10 + i))
		w.start_crown()
		w.running = true
		while not w.finished and w.match_time < 90.0:
			for b: BotBrain in bots:
				b.update(1.0 / 60.0)
			w.step(1.0 / 60.0)
		decided += int(w.winner != null and w.winner.crown_time > 5.0)
		for b: SimBody in w.bodies:
			steals += b.crown_steals
	_check(decided == 6, "crown: bots play for it and somebody wins (%d of 6)" % decided)
	_check(steals > 30, "crown: it keeps changing hands (%d times in 6 matches)" % steals)


func _test_event_calendar() -> void:
	var on: Array = range(21, 28).map(func(d: int) -> bool: return EventCatalog.is_on("2026-12-%d" % d))
	_check(on == [false, false, false, false, true, true, true], "event: open Friday, Saturday and Sunday")
	_check(EventCatalog.time_left("2026-12-25", 0) == "3d 0h" and EventCatalog.time_left("2026-12-27", 86400 - 90) == "2m" and EventCatalog.time_left("2026-12-27", 3600 * 20) == "4h 0m", "event: closes on Sunday at midnight")
	var week: int = PlayerProgress.week_of("2026-12-25")
	_check(PlayerProgress.week_of("2026-12-27") == week and EventCatalog.arena(week) != EventCatalog.arena(week + 1), "event: one arena a weekend, another the next")
	var seconds: Array = EventCatalog.STEPS.map(func(s: Dictionary) -> int: return s["seconds"])
	var sorted: Array = seconds.duplicate()
	sorted.sort()
	_check(seconds == sorted and seconds[0] <= EventCatalog.MAX_SECONDS, "event: every step takes longer, and one good match reaches the first")
	var p := PlayerProgress.create()
	p.refresh("2026-12-23")
	var note: Dictionary = ReminderPlan.build("2026-12-23", 18, p, true, true)[1]
	_check(note["at"].begins_with("2026-12-25") and "Crown Rush" in note["title"] and note["channel"] == ReminderPlan.EVENTS, "event: a reminder on Friday")


func _crown_match(seconds: int, extra: Dictionary = {}) -> Dictionary:
	return _summary(false, 0, {"event": true, "crown": seconds}.merged(extra))


func _test_event_rewards() -> void:
	var p := PlayerProgress.create()
	p.tour = TourSteps.CHAPTERS.size()
	p.refresh("2026-12-24")
	p.record_match(_crown_match(20), "2026-12-24")
	_check(p.crown_seconds == 0 and Attention.event(p) == 0, "event: nothing counts on a Thursday")
	p.refresh("2026-12-25")
	_check(Attention.event(p) == 1 and Attention.tab("home", p) == 2, "event: a dot until it is played once")
	p.record_match(_crown_match(12), "2026-12-25")
	_check(p.crown_seconds == 12 and Attention.event(p) == 0 and p.claim_event(0).is_empty(), "event: then no dot, and nothing to claim yet")
	p.record_match(_crown_match(10), "2026-12-26")
	var coins: int = p.coins
	_check(p.crown_seconds == 22 and p.event_next_step() == 1 and Attention.event(p) == 1, "event: seconds add up over the weekend, and a reward brings the dot back")
	_check(p.claim_event(0)["amount"] == 100 and p.coins == coins + 100 and p.claim_event(0).is_empty() and p.claim_event(9).is_empty() and p.claim_event(-1).is_empty(), "event: a reward pays once")
	p.crown_seconds = 400
	var drops: int = p.drops_pending
	p.claim_event(1)
	_check(p.drops_pending == drops + 1 and p.claim_event(3)["amount"] == 10 and p.gems == 10, "event: Drops and Gems too")
	coins = p.coins
	p.unseen = []
	p.refresh("2026-12-28")
	_check(p.coins == coins + 200 and p.has_item("title_crown_keeper") and p.unseen.size() == 2, "event: rewards not collected are handed over on Monday")
	_check(p.crown_seconds == 0 and p.crown_claimed.is_empty() and p.crown_battles == 0 and not p.event_on(), "event: and the next weekend starts from zero")
	p.refresh("2027-01-01")
	p.crown_seconds = 400
	_check(p.claim_event(4) == {"kind": "coins", "amount": 500}, "event: Coins for whoever has the title")
	var sent: Dictionary = Ledger.unpack(RewardRules.phone_battle(Ledger.pack(_crown_match(5000, {"field": 4}))))
	_check(sent["crown"] == EventCatalog.MAX_SECONDS and sent["event"], "event: the server believes one match's worth of seconds")
	_check(Ledger.unpack(RewardRules.phone_battle(Ledger.pack(_summary(true, 0, {"crown": 20}))))["crown"] == 0, "event: and none from other modes")


func _test_capture_lowers_damage() -> void:
	var hits: Array[float] = []
	for capture: bool in [false, true]:
		var w := SimWorld.new(ArenaLayout.arena_02(), SimTuning.new())
		var a: SimBody = w.add_body("rammer", true, "A", 0)
		var b: SimBody = w.add_body("rammer", true, "B", 1)
		if capture:
			w.start_capture()
		w.running = true
		a.position = Vector2(700, 540)
		b.position = Vector2(900, 540)
		a.at_rest = true
		b.at_rest = true
		w.launch(a.id, Vector2(1, 0), 1.0)
		for i: int in 120:
			w.step(1.0 / 60.0)
		hits.append(b.max_health - b.health)
	_check(hits[0] > 0.0 and absf(hits[1] - hits[0] * SimTuning.new().capture_damage) < hits[0] * 0.05 + 0.01 and hits[1] < hits[0] * 0.75,
		"Capture hits deal %.0f%% damage (%.1f vs %.1f)" % [100.0 * hits[1] / maxf(0.01, hits[0]), hits[1], hits[0]])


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


func _scripts_in(dir: String) -> Array[String]:
	var out: Array[String] = []
	for f: String in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir + "/" + f)
	for d: String in DirAccess.get_directories_at(dir):
		out.append_array(_scripts_in(dir + "/" + d))
	return out


## The aim line and the bots skip what a sweep can't reach. Every step along it
## must still agree with checking everything on the floor.
func _test_sweeps() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 95
	var wrong: int = 0
	var hits: int = 0
	for layout: ArenaLayout in ArenaLayout.all():
		layout.enable_traps()
		var w := SimWorld.new(layout, SimTuning.new())
		for i: int in 8:
			w.add_body("rammer", true, "", i)
		var everything: Array = []
		everything.append_array(layout.capsules)
		everything.append_array(layout.circles)
		everything.append_array(w.bodies.slice(1))
		for i: int in 60:
			for b: SimBody in w.bodies:
				b.position = Vector2(rng.randf_range(150.0, 1770.0), rng.randf_range(150.0, 930.0))
			var from: Vector2 = w.bodies[0].position
			var dir: Vector2 = Vector2.from_angle(rng.randf() * TAU)
			var cast: Dictionary = w.cast_circle(from, dir, 900.0, 46.0, w.bodies[0], true, false)
			var at: float = 0.0
			var slow: Dictionary = {}
			while at < 900.0 and slow.is_empty():
				at = minf(at + SimWorld.CAST_STEP, 900.0)
				slow = w._overlap_at(from + dir * at, 46.0, everything)
			hits += int(cast["hit"])
			if cast["hit"] == slow.is_empty() or (cast["hit"] and (not is_equal_approx(float(cast["distance"]), maxf(0.0, at - SimWorld.CAST_STEP)) or cast["body"] != slow["body"])):
				wrong += 1
	_check(wrong == 0 and hits > 100, "sweeps find the same first hit as checking everything (%d wrong)" % wrong)


## The graphics setting and how AUTO decides (D-095).
func _test_graphics() -> void:
	_check(GraphicsRules.auto_level(12_000_000_000, false) == GraphicsRules.HIGH, "a big phone starts on high graphics")
	_check(GraphicsRules.auto_level(3_800_000_000, false) == GraphicsRules.LOW, "a 4 GB phone starts on low")
	_check(GraphicsRules.auto_level(0, false) == GraphicsRules.HIGH and GraphicsRules.auto_level(12_000_000_000, true) == GraphicsRules.LOW, "a phone that proves slow moves to low")
	_check(GraphicsRules.fps_cap(false, 120.0) == 0 and GraphicsRules.fps_cap(true, 120.0) == 60 and GraphicsRules.fps_cap(true, 90.0) == 0, "only low graphics hold a 120 Hz screen to 60")
	var smooth := SlowWatch.new()
	var tripped: bool = false
	for i: int in 3600:
		tripped = smooth.frame(0.2 if i % 60 == 0 else 1.0 / 60.0) or tripped
	_check(not tripped, "a hiccup every second does not lower the graphics")
	var slow := SlowWatch.new()
	var seconds: float = 0.0
	while seconds < 60.0 and not slow.frame(1.0 / 30.0):
		seconds += 1.0 / 30.0
	_check(seconds > 12.0 and seconds < 20.0, "30 pictures a second lowers them after two stretches (%.0f s)" % seconds)


func _test_audio_assets() -> void:
	var names: Array[String] = SoundBank.file_names()
	var missing: Array[String] = []
	for n: String in names:
		if not load(SoundBank.DIR + n + ".ogg") is AudioStream:
			missing.append(n)
	_check(missing.is_empty(), "all %d sounds load %s" % [names.size(), str(missing) if missing else ""])
	var base: AudioStream = load(SoundBank.DIR + "music_battle.ogg")
	var hot: AudioStream = load(SoundBank.DIR + "music_battle_hot.ogg")
	_check(absf(base.get_length() - hot.get_length()) < 0.002, "both layers of the battle music are equally long")
	# Every sound the code asks for by its full name exists (not "ab_" + hero)
	var asked := RegEx.create_from_string("(?:Sound\\.play(?:_varied)?(?:\\.bind)?\\(|\"snd\": |sfx = |set_meta\\(\"sfx\", )\"(\\w+)\"(?! \\+)")
	var unknown: Array[String] = []
	var found: int = 0
	for path: String in _scripts_in("res://scripts"):
		for m: RegExMatch in asked.search_all(FileAccess.get_file_as_string(path)):
			found += 1
			if not SoundBank.has(m.get_string(1)):
				unknown.append("%s in %s" % [m.get_string(1), path.get_file()])
	_check(found > 80 and unknown.is_empty(), "the %d sounds the code plays exist %s" % [found, str(unknown) if unknown else ""])
	var t := SimTuning.new()
	_check(not BattleFeel.is_close(t, 5, 8, 0.1, INF) and BattleFeel.is_close(t, 2, 8, 1.0, INF), "the music heats up for the last two")
	_check(not BattleFeel.is_close(t, 2, 2, 0.9, INF) and BattleFeel.is_close(t, 2, 2, 0.2, INF), "and in a duel once somebody is nearly out")
	_check(BattleFeel.is_close(t, 4, 4, 1.0, 9.0), "and when the clock runs down")


## Big hits and the last knockout (D-068): rules only, and never slower than the
## online clock can catch up with.
func _test_battle_feel() -> void:
	var t := SimTuning.new()
	_check(BattleFeel.hit_size(t, 5.0) == BattleFeel.Hit.NORMAL and BattleFeel.hit_size(t, 14.0) == BattleFeel.Hit.SMASH \
		and BattleFeel.hit_size(t, 20.0) == BattleFeel.Hit.CRUSH, "hits are sorted by damage")
	var mine: float = BattleFeel.freeze(t, 14.0, BattleFeel.Hit.SMASH, true)
	_check(mine > BattleFeel.freeze(t, 14.0, BattleFeel.Hit.SMASH, false), "only your own big hits freeze longer")
	_check((t.crush_freeze + 0.14) * NetProtocol.TICK_RATE < NetMirror.MAX_LAG_TICKS, "freezes stay within what the online clock catches up")
	_check(BattleFeel.streak_text(1) == "KO!" and BattleFeel.streak_text(9) == "MEGA KO!", "knockout streak names")
	_check(BattleFeel.finale_speed(t, 0.05, true) == 0.0 and BattleFeel.finale_speed(t, 0.4, true) < 0.3 \
		and BattleFeel.finale_speed(t, BattleFeel.winner_at(t, true), true) == 1.0, "last knockout: freeze, slow motion, full speed again")
	_check(BattleFeel.finale_speed(t, 0.05, false) == 1.0, "no slow motion when the clock ends the match")
	_check(BattleFeel.finale_length(t, true, true, true) < 4.0, "results come within four seconds")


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


func _test_bank_shot_tracking() -> void:
	# A launches left, bounces off the wall and comes back into B: a bank shot.
	var open := ArenaLayout.new()
	open.bounds = Rect2(0, 0, 1920, 1080)
	open.spawns = [Vector2(200, 540), Vector2(700, 540)]
	var w := SimWorld.new(open, SimTuning.new())
	var a: SimBody = w.add_body("rammer", true, "A", 0)
	var b: SimBody = w.add_body("dash", true, "B", 1)
	b.health = 1.0
	w.running = true
	w.launch(a.id, Vector2.LEFT, 1.0)
	_run(w, 1.5)
	_check(a.bank_hits >= 1, "hit after a wall bounce counts as a bank shot")
	_check(a.bank_kos == 1 and a.best_flight_kos == 1, "bank-shot KO and KOs-per-flight are tracked")


func _summary(won: bool, kos: int, extra: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {"character": "robo", "matches": 1, "wins": 1 if won else 0, "kos": kos,
		"damage": 40 * kos, "best_hit": 20, "top_half": 1 if won else 0, "field": 4, "placement": 1 if won else 3,
		"bank_hits": 0, "bank_kos": 0, "multi_ko": 0, "health_ratio": 0.5, "paint_pct": 0, "capture": false}
	s.merge(extra, true)
	return s


func _test_season_dates_and_ranks() -> void:
	_check(SeasonCatalog.season_of("2026-12-21") == 1 and SeasonCatalog.season_of("2027-01-19") == 1, "season 1 lasts 30 days")
	_check(SeasonCatalog.season_of("2027-01-20") == 2, "season 2 starts on day 31")
	_check(SeasonCatalog.season_of("2026-12-20") == 0, "before season 1 is the preseason")
	_check(SeasonCatalog.days_left(1, "2026-12-21") == 30 and SeasonCatalog.days_left(1, "2027-01-19") == 1, "days left counts today")
	_check(SeasonCatalog.rank_name(0) == "BRONZE III" and SeasonCatalog.rank_name(99) == "BRONZE I", "Bronze divisions")
	_check(SeasonCatalog.rank_name(300) == "GOLD III" and SeasonCatalog.rank_name(5000) == "CHAMPION", "rank names by Trophies")
	var ok: bool = true
	for t: int in 2000:
		var step: Array[int] = SeasonCatalog.step_range(t)
		if t < step[0] or t >= step[1] or SeasonCatalog.rank_name(step[1]) == SeasonCatalog.rank_name(t) \
				or SeasonCatalog.rank_name(step[1] - 1) != SeasonCatalog.rank_name(t):
			ok = false
	_check(ok, "every Trophy count sits inside its own rank step")


func _test_reminder_plan() -> void:
	var p: PlayerProgress = PlayerProgress.create()
	p.refresh("2026-12-22")  # a Tuesday
	var plan: Array[Dictionary] = ReminderPlan.build("2026-12-22", 18, p, true, true)
	_check(plan.size() == ReminderPlan.DAYS.size(), "reminders: one for each planned day")
	_check(plan[0]["at"] == "2026-12-23T18:00:00", "reminders: the first is tomorrow, never today")
	_check(plan[-1]["at"] == "2027-01-21T18:00:00", "reminders: dates run over the end of the year")
	var days: Dictionary = {}
	var clean: bool = true
	for r: Dictionary in plan:
		days[String(r["at"]).left(10)] = true
		if "{" in r["title"] + r["text"] or r["title"] == "" or r["text"] == "":
			clean = false
	_check(days.size() == plan.size(), "reminders: never two on one day")
	_check(clean, "reminders: every text is filled in")
	_check(plan[0]["channel"] == ReminderPlan.DAILY and "150 Coins" in plan[0]["text"], "reminders: the usual one is about daily challenges")
	_check(plan[5]["at"].begins_with("2026-12-28") and plan[5]["channel"] == ReminderPlan.EVENTS, "reminders: Monday is about the new free heroes")
	_check(ReminderPlan.build("2026-12-22", 2, p, true, true)[0]["at"].ends_with("T10:00:00"), "reminders: not before 10:00")
	_check(ReminderPlan.build("2026-12-22", 23, p, true, true)[0]["at"].ends_with("T20:00:00"), "reminders: not after 20:00")
	_check(ReminderPlan.build("2026-12-22", 18, p, false, false).is_empty(), "reminders: both switches off means none")
	var daily: Array[Dictionary] = ReminderPlan.build("2026-12-22", 18, p, true, false)
	_check(daily.size() == plan.size() and daily.all(func(r: Dictionary) -> bool: return r["channel"] == ReminderPlan.DAILY), "reminders: events off leaves the daily ones")
	var events: Array[Dictionary] = ReminderPlan.build("2027-01-16", 18, p, false, true)
	_check("ends tomorrow" in events[0]["title"] and events[0]["at"].begins_with("2027-01-18"), "reminders: a season's last days")
	_check(events[1]["title"] == "Season 2 has started" and events[1]["at"].begins_with("2027-01-20"), "reminders: a new season")
	for id: String in CharacterRoster.ids():
		p.owned[id] = true
	_check(ReminderPlan.build("2026-12-22", 18, p, true, true).all(func(r: Dictionary) -> bool: return not "free" in r["title"]), "reminders: no free heroes for a player who owns them all")
	p.drops_pending = 1
	_check("Drop" in ReminderPlan.build("2026-12-22", 18, p, true, true)[0]["title"], "reminders: an unopened Drop comes first")


func _test_trophies_from_matches() -> void:
	for field: int in range(2, 9):
		for start: int in [0, 200, 500, 800, 1500, 3000]:
			var pays: Array = range(1, field + 1).map(func(place: int) -> int: return SeasonCatalog.trophies_for(place, field, 1, start))
			var sorted_pays: Array = pays.duplicate()
			sorted_pays.sort()
			sorted_pays.reverse()
			_check(pays == sorted_pays and pays[-1] >= 1 and pays[0] >= 12, "better places never pay less and nobody loses (%d fighters, %d Trophies)" % [field, start])
	_check(SeasonCatalog.trophies_for(1, 4, 0, 0) < SeasonCatalog.trophies_for(1, 4, 1, 0), "Easy bots pay less")
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	p.trophies = 95
	p.best_trophies = 95
	var r: Dictionary = p.record_match(_summary(true, 0), "2026-12-22")
	_check(int(r["trophies"]) == 23 and p.trophies == 118 and p.season_best == 118, "a 4-player win gives 18 Trophies, 23 in season 1")
	_check(r["rank_rewards"].size() == 1, "reaching Silver pays once")
	p.trophies = 99
	r = p.record_match(_summary(true, 0), "2026-12-22")
	_check(r["rank_rewards"].is_empty(), "reaching Silver again pays nothing")
	var before: int = p.trophies
	p.record_match(_summary(true, 0, {"ranked": false, "private": true}), "2026-12-22")
	_check(p.trophies == before, "private rooms don't move Trophies")
	_test_big_battles_and_bots()
	_test_preseason()


## Battle sizes, the easier first season and seats filled by bots (D-078).
func _test_big_battles_and_bots() -> void:
	var at: Callable = func(place: int, field: int, start: int, season: int = 2, share: float = 1.0) -> int:
		return SeasonCatalog.trophies_for(place, field, 1, start, true, season, share)
	_check([2, 4, 8].map(func(n: int) -> int: return at.call(1, n, 450)) == [12, 18, 36], "a win pays 12, 18 or 36")
	_check([2, 4, 8].map(func(n: int) -> int: return at.call(n, n, 3000)) == [1, 1, 1], "last place still pays 1, even for a Champion")
	_check(at.call(1, 8, 450, 1) == 45 and at.call(1, 2, 3000, 1) == 15, "season 1 pays 25% more at every rank")
	_check(at.call(1, 4, 450, 2, 0.0) == 18, "bots in the seats count in full up to Gold")
	_check(at.call(1, 4, 700, 2, 1.0 / 3.0) == 6 and at.call(1, 4, 700, 2, 0.0) == 5, "from Platinum a battle counts by its share of people, at least a quarter")
	_check(at.call(1, 8, 700, 1, 0.0) == 23, "season 1: only bots still counts for half")
	_check([50, 250, 500, 900, 1500, 9000].map(func(n: int) -> int: return SeasonCatalog.after_reset(n)) == [50, 250, 100, 100, 300, 650], "a new season starts two ranks lower, not below Silver")
	var bodies: Array = [{"bot": false}, {"bot": false}, {"bot": true}, {"bot": true}]
	_check(is_equal_approx(NetProtocol.real_share(bodies), 1.0 / 3.0), "one real rival of three is a third")
	_check(NetProtocol.valid_seats(8) == 8 and NetProtocol.valid_seats(2) == 2 and NetProtocol.valid_seats(5) == 4 and NetProtocol.valid_seats("8") == 4, "quick match sizes from phones are checked")


func _test_preseason() -> void:
	var date: String = SeasonCatalog.season_one_start
	SeasonCatalog.season_one_start = ""
	var p := PlayerProgress.create()
	p.season = 1  # a test save from when season 1 had a date
	p.refresh("2026-12-22")
	_check(p.season == 0 and SeasonCatalog.season_name(0) == "PRESEASON" and SeasonCatalog.days_left(0, "2026-12-22") == -1, "no launch date means preseason")
	for _i: int in SeasonCatalog.SEASON_REWARD_BATTLES:
		p.record_match(_summary(true, 0), "2026-12-22")
	_check(p.trophies == 230, "the preseason uses season 1's easier rules")
	p.trophies = 700
	p.season_best = 700
	_check(ReminderPlan.build("2026-12-22", 18, p, true, true).all(func(r: Dictionary) -> bool: return not "eason" in r["title"]), "reminders: no season dates in the preseason")
	SeasonCatalog.season_one_start = "2027-03-01"
	p.refresh("2027-02-28")
	_check(p.season == 0 and p.trophies == 700, "the preseason lasts until launch day")
	p.refresh("2027-03-01")
	_check(p.season == 1 and p.trophies == 0 and p.season_best == 0, "season 1 starts everyone at zero")
	_check(p.has_item("title_rank_0_platinum") and SeasonCatalog.item_name("title_rank_0_platinum") == "PRESEASON PLATINUM", "testers keep a preseason title")
	_check(PlayerLook.clean({"title": "title_rank_0_platinum"}).get("title", "") == "title_rank_0_platinum", "other players see a preseason title")
	SeasonCatalog.season_one_start = date


## The red dots (D-064): on while something waits, off once it is done or taken.
func _test_attention() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	_check(Attention.dailies(p) == EconomyCatalog.DAILY_COUNT and Attention.tab("missions", p) > 0, "a new day's challenges put a dot on MISSIONS")
	for c: Dictionary in p.daily:
		c["done"] = true
	_check(Attention.tab("missions", p) == 1, "today's side game keeps the dot")
	p.record_tumble(1000, "2026-12-22")
	_check(Attention.tab("missions", p) == 0, "finished challenges take it away, unfinished weekly ones don't bring it back")
	p.drops_pending = 1
	_check(Attention.tab("missions", p) == 1, "a Drop puts it back")
	p.open_drop(RandomNumberGenerator.new())
	_check(Attention.tab("missions", p) == 0, "opening the Drop takes it away")
	p.pass_xp = SeasonCatalog.total_xp(25)
	_check(Attention.tab("progress", p) == p.unclaimed_tiers().size() and Attention.season(p) > 0, "season rewards put a dot on PROGRESS")
	for t: int in p.unclaimed_tiers():
		p.claim_tier(t)
	_check(Attention.tab("progress", p) == 1, "a fighter still to pick keeps it")
	p.pick_fighter("alien")
	_check(Attention.tab("progress", p) == 0, "nothing left to collect, no dot")
	p.fighter_picks = 1
	for id: String in CharacterRoster.ids():
		p.owned[id] = true
	_check(Attention.season(p) == 0, "a pick with no fighter left to choose has no dot")
	_check(Attention.tab("home", p) == 1, "today's login gift puts a dot on HOME")
	p.claim_gift()
	for id: String in ["home", "heroes", "shop"]:
		_check(Attention.tab(id, p) == 0, "%s has nothing to collect" % id)
	p.refresh("2026-12-23")
	_check(Attention.tab("missions", p) > 0, "the next day brings new challenges and the dot")


func _test_login_gifts() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-23")
	_check(LoginGifts.GIFTS.size() == LoginGifts.DAYS, "gifts: one for each of the 14 days")
	_check(p.claim_gift() == {"kind": "coins", "amount": 200} and p.coins == 200, "gifts: a new player gets day 1 straight away")
	_check(p.claim_gift().is_empty() and p.coins == 200, "gifts: only one a day")
	p.refresh("2026-12-28")
	_check(p.claim_gift()["kind"] == "drop" and p.drops_pending == 1 and p.gifts_claimed == 2, "gifts: days away don't lose any")
	_check(PlayerProgress.from_dict(p.to_dict()).claim_gift().is_empty(), "gifts: claimed stays claimed after a restart")
	p.drops_pending = 0
	var plan: Dictionary = ReminderPlan.build("2026-12-28", 18, p, true, false)[0]
	_check(plan["title"] == "Your day 3 gift is waiting", "gifts: tomorrow's reminder names the gift")
	_check("hero on day 7" in plan["text"], "gifts: and the hero to look forward to")
	for i: int in LoginGifts.DAYS - 3:
		p.refresh(ReminderPlan.add_days("2026-12-29", i))
		if p.gifts_claimed == LoginGifts.HERO_DAY - 1:
			_check(p.claim_gift().is_empty() and p.claim_gift("alien").is_empty() and p.claim_gift("robo").is_empty() and p.gift_ready(),
				"gifts: day 7 waits for a hero, and only takes a Rare one you don't own")
			_check(LoginGifts.hero_options(p).size() == 7 and p.claim_gift("toxic") == {"kind": "fighter", "id": "toxic"} and p.is_owned("toxic") and not p.gift_ready(),
				"gifts: day 7 unlocks the Rare hero you pick")
		p.claim_gift()
	_check(p.coins + p.gems * EconomyCatalog.COINS_PER_GEM < SkinCatalog.COIN_PRICES["RARE"] * 0.6, "gifts: the small ones stay well below a Rare skin")
	p.items["skin_rammer_red_alert"] = true
	p.refresh("2027-01-20")
	var last: Dictionary = p.claim_gift()
	_check(last["item"] == "skin_robo_lime" and p.skin_of("robo") == "skin_robo_lime", "gifts: day 14 is a Rare skin you don't have yet, worn at once")
	p.refresh("2027-01-21")
	_check(p.gifts_claimed == 14 and not p.gift_ready() and Attention.gifts(p) == 0, "gifts: nothing after day 14")
	for id: String in SkinCatalog.available():
		p.items[id] = true
	_check(LoginGifts.gift(LoginGifts.DAYS, p) == {"kind": "coins", "amount": LoginGifts.SKIN_FALLBACK_COINS}, "gifts: Coins for a player with every Rare skin")
	for id: String in LoginGifts.hero_options(p):
		p.owned[id] = true
	_check(LoginGifts.gift(LoginGifts.HERO_DAY, p) == {"kind": "coins", "amount": 2000}, "gifts: Coins for a player with every Rare hero")
	_check(EconomyCatalog.WEEKLY.size() * EconomyCatalog.WEEKLY_COINS + EconomyCatalog.WEEKLY_SET_BONUS == 600, "a full week of challenges pays 600 Coins")
	var cloud: Dictionary = SaveData.make(p, {}, "A", "robo")
	cloud["progress"]["gifts_claimed"] = 99
	_check(SaveData.clean(cloud)["progress"]["gifts_claimed"] == LoginGifts.DAYS, "gifts: a broken online save can't go past day 14")


func _test_season_pass_rewards() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	_check(p.pass_tier() == 0 and p.claim_tier(1).is_empty(), "nothing to claim at the start")
	p.add_xp(SeasonCatalog.total_xp(25))
	_check(p.pass_tier() == 25, "tier 25 at exactly its XP")
	var coins: int = p.coins
	_check(p.claim_tier(1)["kind"] == "coins" and p.coins == coins + SeasonCatalog.PASS_COINS_EARLY, "tier 1 pays Coins")
	_check(p.claim_tier(1).is_empty() and p.coins == coins + SeasonCatalog.PASS_COINS_EARLY, "a tier pays only once")
	_check(p.claim_tier(26).is_empty(), "an unfinished tier can't be claimed")
	for t: int in p.unclaimed_tiers():
		p.claim_tier(t)
	_check(p.fighter_picks == 1 and p.drops_pending == 2, "tier 25 gives a pick, tiers 5 and 15 a Drop")
	_check(not p.pick_fighter("draco") and not p.pick_fighter("robo"), "the pick can't be a Legendary or an owned fighter")
	_check(p.pick_fighter("alien") and p.is_owned("alien") and p.fighter_picks == 0, "the pick unlocks an Epic")
	_check(not p.pick_fighter("boom"), "one pick, one fighter")
	p.add_xp(SeasonCatalog.total_xp(SeasonCatalog.PASS_TIERS) - p.pass_xp)
	for t: int in p.unclaimed_tiers():
		p.claim_tier(t)
	_check(p.equip("border_season_1") and p.border == "border_season_1", "tier 50 border can be worn")
	_check(p.equip("title_season_1") and PlayerProgress.title_text(p.title) == "SEASON 1 STAR", "tier 40 title can be worn")
	_check("border_season_1" in p.owned_of("border") and "title_season_1" in p.owned_of("title"), "season items show in the shop")
	coins = p.coins
	var lines: Array[String] = p.add_xp(SeasonCatalog.PASS_BONUS_XP)
	_check(lines.any(func(l: String) -> bool: return l.begins_with("SEASON BONUS")) and p.pass_bonuses == 1, "Coins keep coming after tier 50")
	var all := PlayerProgress.create()
	for id: String in CharacterRoster.ids():
		all.owned[id] = true
	all.refresh("2026-12-22")
	all.pass_xp = SeasonCatalog.total_xp(25)
	_check(int(all.claim_tier(25)["amount"]) == SeasonCatalog.PICK_FALLBACK_COINS and all.fighter_picks == 0, "owning everything turns the pick into Coins")
	for t: int in SeasonCatalog.PASS_PAID_PLAN:
		_check(not "DROP" in String(SeasonCatalog.PASS_PAID_PLAN[t]), "no Drops on the paid track (tier %d)" % t)
	var copy: PlayerProgress = PlayerProgress.from_dict(p.to_dict())
	_check(copy.pass_claimed == p.pass_claimed and copy.pass_xp == p.pass_xp and copy.season == 1, "season survives save and load")
	var old: Dictionary = PlayerProgress.create().to_dict()
	for key: String in ["trophies", "season", "pass_xp", "pass_claimed", "season_report"]:
		old.erase(key)
	var updated: PlayerProgress = PlayerProgress.from_dict(old)
	updated.refresh("2026-12-22")
	_check(updated.season == 1 and updated.season_report.is_empty(), "a save from before seasons just joins the season")


## The plan (docs/ECONOMY.md section 5): regular players finish in about three
## weeks, casual ones reach about tier 30 in the season.
func _test_season_pass_pace() -> void:
	var reached: Dictionary = {}
	for plan: Array in [["casual", 4, 4], ["regular", 10, 6]]:
		var p := PlayerProgress.create()
		var match_no: int = 0
		var done_day: int = 99
		for day: int in SeasonCatalog.SEASON_DAYS:
			var date: String = Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_datetime_string("2026-12-21T00:00:00")) + day * 86400)
			if day % 7 >= int(plan[2]):
				continue
			for _i: int in int(plan[1]):
				match_no += 1
				p.record_match(_summary(match_no % 4 == 0, 1, {"top_half": match_no % 2, "damage": 90, "bank_hits": 1, "best_hit": 26}), date)
			if p.pass_tier() >= SeasonCatalog.PASS_TIERS:
				done_day = mini(done_day, day + 1)
		reached[plan[0]] = [p.pass_tier(), done_day]
	print("  pass pace (tier, day finished): ", reached)
	_check(reached["casual"][0] >= 25 and reached["casual"][0] <= 38, "a casual player reaches about tier 30")
	_check(reached["regular"][1] >= 15 and reached["regular"][1] <= 26, "a regular player finishes in about three weeks")


func _test_season_rollover() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	p.trophies = 700
	p.season_best = 700
	p.season_matches = 12
	p.season_ranked = 9
	var short: PlayerProgress = PlayerProgress.from_dict(p.to_dict())
	short.refresh("2027-01-20")
	_check(short.coins == p.coins and not short.season_report.has("title"), "fewer than 10 ranked battles earn no season reward")
	p.season_ranked = 10
	p.add_xp(SeasonCatalog.total_xp(3))
	var coins: int = p.coins
	p.refresh("2027-01-20")
	_check(p.season == 2 and p.pass_xp == 0 and p.pass_claimed.is_empty(), "a new season starts the pass again")
	_check(p.trophies == 100 and p.season_best == 100, "Platinum starts the next season in Silver")
	_check(p.coins == coins + 700 + 2 * SeasonCatalog.PASS_COINS_EARLY, "season reward and unclaimed tiers are paid")
	_check(p.equip("title_rank_1_platinum") and PlayerProgress.title_text(p.title) == "SEASON 1 PLATINUM", "Platinum gives a dated title")
	_check(int(p.season_report["claimed"]) == 2, "the season report lists what was handed over")
	p.season_report = {}
	p.refresh("2026-12-30")
	_check(p.season == 2 and p.trophies == 100, "turning the clock back changes nothing")
	p.refresh("2027-02-25")
	_check(p.season_report.is_empty(), "no report for a season you didn't play")


func _test_economy_new_profile() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-21")
	_check(p.owned.size() == 4 and p.is_owned("robo"), "new profile owns the 4 starters")
	_check(EconomyCatalog.STARTERS.size() + EconomyCatalog.ROAD.size() + EconomyCatalog.PRICES.size() == CharacterRoster.count(),
		"every character is a starter, a road unlock or for sale")
	var counts: Dictionary = {}
	for id: String in CharacterRoster.ids():
		counts[EconomyCatalog.rarity(id)] = int(counts.get(EconomyCatalog.rarity(id), 0)) + 1
	_check(counts == {"COMMON": 10, "RARE": 10, "EPIC": 9, "LEGENDARY": 7}, "36 heroes in four rarities")
	var worst: int = 0
	var climbs: bool = true
	for road_level: int in EconomyCatalog.ROAD:
		var rank: int = EconomyCatalog.RARITIES.find(EconomyCatalog.rarity(EconomyCatalog.ROAD[road_level]))
		climbs = climbs and rank >= worst
		worst = maxi(worst, rank)
	_check(climbs and worst == 3, "the level road climbs to a Legendary")
	for r: String in EconomyCatalog.RARITIES:
		_check(EconomyCatalog.RARITY_COLORS.has(r), "%s has a colour" % r)
	var old: PlayerProgress = PlayerProgress.from_dict({"level": 28, "owned": {"pharaoh": true}})
	_check(old.is_owned("hive") and old.is_owned("pharaoh") and old.is_owned("champ"),
		"a save from before the road's order changed gets the hero it is owed and keeps the other")
	_check(not PlayerProgress.from_dict({"level": 26}).is_owned("hive"), "but nothing early")
	_check(not "quake" in p.pick_options() and "volt" in p.pick_options(), "the season pick offers heroes sold for Coins")
	var trials: Array[String] = PlayerProgress.trial_ids(p.week)
	_check(trials.size() == 3 and p.can_play(trials[0]) and not p.is_owned(trials[0]), "3 free-trial characters this week")
	_check(PlayerProgress.trial_ids(p.week + 1) != trials, "trial characters rotate weekly")
	var total: int = 0
	for e: Dictionary in EconomyCatalog.DROP_TABLE:
		total += int(e["w"])
	_check(total == 100, "Drop odds add up to 100%")


func _test_economy_match_rewards() -> void:
	var p := PlayerProgress.create()
	var r: Dictionary = p.record_match(_summary(true, 2), "2026-12-21")
	var match_coins: int = EconomyCatalog.COINS_MATCH + 2 * EconomyCatalog.COINS_PER_KO + EconomyCatalog.COINS_WIN + EconomyCatalog.COINS_FIRST_WIN
	_check(p.coins >= match_coins and int(r["coins_total"]) == p.coins, "win pays match, KO, win and first-win Coins (%d)" % p.coins)
	_check(p.drops_pending == 1 and int(r["drops"]) == 1, "first win of the day gives a Drop")
	_check(int(r["xp"]) >= EconomyCatalog.XP_MATCH + 2 * EconomyCatalog.XP_PER_KO + EconomyCatalog.XP_WIN, "match gives XP")
	_check(p.mastery_points("robo") == 30, "mastery points for the character played")
	var r2: Dictionary = p.record_match(_summary(true, 0), "2026-12-21")
	_check(not r2["coins"].any(func(l: Array) -> bool: return l[0] == "FIRST WIN TODAY"), "first-win bonus only once a day")


func _test_economy_daily_cap_and_drops() -> void:
	var p := PlayerProgress.create()
	for _i: int in 40:
		p.record_match(_summary(true, 3), "2026-12-21")
	_check(p.match_coins_today == EconomyCatalog.DAILY_MATCH_COIN_CAP, "match Coins stop at the daily cap")
	_check(p.drops_pending == EconomyCatalog.DROP_WINS.size(), "at most %d Drops a day" % EconomyCatalog.DROP_WINS.size())
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var before: int = p.coins + p.gems
	var reward: Dictionary = p.open_drop(rng)
	_check(not reward.is_empty() and p.drops_pending == 2, "opening a Drop gives a reward")
	_check(p.coins + p.gems >= before or reward["label"].ends_with("XP") or reward["label"].begins_with("TITLE"), "Drop reward is paid")
	_check(reward.get("kind", "") in ["coins", "gems", "xp", "item"] and (reward["kind"] == "item" or int(reward["amount"]) > 0),
		"Drop reward says what it is and how much, for the opening")
	# Several at once: one prize of each kind, adding up to what was paid
	p = PlayerProgress.create()
	p.drops_pending = 60
	var coins_from: int = p.coins
	var prizes: Array[Dictionary] = []
	var bonus: int = 0
	while p.drops_pending > 0:
		var was: int = p.coins
		prizes.append(p.open_drop(rng))
		if prizes[-1]["kind"] != "coins":  # level and achievement Coins
			bonus += p.coins - was
		else:
			bonus += p.coins - was - int(prizes[-1]["amount"])
	var merged: Array[Dictionary] = PlayerProgress.merge_drops(prizes)
	var coin_prize: Dictionary = merged.filter(func(r: Dictionary) -> bool: return r["kind"] == "coins")[0]
	_check(merged.size() <= 4 and int(coin_prize["amount"]) == p.coins - coins_from - bonus and coin_prize["label"] == "%d COINS" % coin_prize["amount"],
		"OPEN ALL adds prizes of a kind together")
	_check(int(merged[0]["odds"]) >= int(merged[-1]["odds"]), "the rarest prize comes last")
	p.record_match(_summary(true, 0), "2026-12-22")
	_check(p.wins_today == 1 and p.match_coins_today < EconomyCatalog.DAILY_MATCH_COIN_CAP, "daily counters reset on a new day")


func _test_economy_level_road_and_unlocks() -> void:
	var p := PlayerProgress.create()
	var levels: Array[String] = p.add_xp(EconomyCatalog.xp_for_level(1) + EconomyCatalog.xp_for_level(2))
	_check(p.level == 3 and p.is_owned("champ") and p.is_owned("tide"), "level road unlocks Champ (2) and Tide (3)")
	_check(levels.size() == 2, "each level reports its reward")
	_check(not p.unlock("volt"), "can't unlock without enough Coins")
	p.coins = 3500
	_check(p.unlock("volt") and p.coins == 500 and p.is_owned("volt"), "unlocking spends Coins")
	_check(not p.unlock("volt"), "can't buy an owned character twice")
	_check(not p.unlock("robo"), "starters aren't for sale")
	p.coins = 600
	_check(not p.buy("title_bumper_car") and not p.buy("title_pocket_change"), "an earned title isn't for sale, and a title needs enough Coins")
	p.coins = 1100
	_check(p.buy("title_pocket_change") and p.coins == 100, "buying a title spends Coins")
	_check(not p.buy("title_lucky"), "earned-only items can't be bought")
	_check(p.equip("title_pocket_change") and p.title == "title_pocket_change", "equip an owned title")
	_check(not p.equip("border_gold"), "can't equip an item you don't own")
	_check(p.avatar_id() == EconomyCatalog.STARTERS[0], "a new player has a starter as avatar")
	_check(p.set_avatar("volt") and p.avatar_id() == "volt", "an owned fighter can be the avatar")
	_check(not p.set_avatar("gravity") and p.avatar_id() == "volt", "a locked fighter can't be the avatar")
	p.player_name = "TESTER"
	var copy: PlayerProgress = PlayerProgress.from_dict(p.to_dict())
	_check(copy.player_name == "TESTER" and copy.avatar == "volt", "name and avatar are saved with the progress")


func _test_economy_challenges() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-21")
	var ids: Array = p.daily.map(func(c: Dictionary) -> String: return c["id"])
	_check(ids.size() == 3 and ids[0] != ids[1] and ids[1] != ids[2] and ids[0] != ids[2], "3 different daily challenges")
	var rng := RandomNumberGenerator.new()
	_check(p.reroll(0, rng) and not p.reroll(1, rng), "one free reroll a day")
	_check(not p.daily[0]["id"] in ids, "reroll gives a different challenge")
	_check(p.daily[1]["id"] == ids[1] and p.daily[2]["id"] == ids[2], "reroll leaves the other two alone")
	var coins_before: int = p.coins
	for _i: int in 6:
		p.record_match(_summary(true, 5, {"bank_hits": 1, "top_half": 1, "best_hit": 30, "paint_pct": 40, "field": 8}), "2026-12-21")
	_check(p.daily.all(func(c: Dictionary) -> bool: return c["done"]), "daily challenges complete")
	_check(p.weekly.filter(func(c: Dictionary) -> bool: return c["done"]).size() >= 2, "weekly challenges progress")
	_check(p.coins > coins_before, "challenges pay Coins")
	# The fifth weekly challenge pays the bonus and queues its page, once (D-072)
	for c: Dictionary in p.weekly:
		c["done"] = c["id"] != "w_kos"
	p.weekly_bonus_claimed = false
	p.unseen.clear()
	var last: Dictionary = p.weekly.filter(func(c: Dictionary) -> bool: return not c["done"])[0]
	last["progress"] = 19
	var paid: Dictionary = p.record_match(_summary(false, 1), "2026-12-21")
	var pages: Callable = func() -> int: return p.unseen.filter(func(r: Dictionary) -> bool: return r["kind"] == "weekly").size()
	_check(p.weekly_bonus_claimed and pages.call() == 1 and paid["challenges"][-1].begins_with("ALL WEEKLY"), "finishing the week pays the bonus and gets a page")
	p.record_match(_summary(false, 1), "2026-12-21")
	_check(pages.call() == 1, "the weekly bonus comes once")
	_check(PlayerProgress.merge_rewards([{"kind": "weekly", "amount": 200}] as Array[Dictionary])[-1] == {"kind": "coins", "amount": 200}, "its Coins count in the YOU GOT list")
	p.refresh("2026-12-28")
	_check(p.weekly.all(func(c: Dictionary) -> bool: return not c["done"]), "weekly challenges reset on Monday")


func _test_economy_achievements_and_save() -> void:
	var p := PlayerProgress.create()
	p.counters["kos"] = 49
	p.record_match(_summary(false, 1), "2026-12-21")
	_check(p.claimable_tiers("a_kos") == 1 and p.tiers_claimed("a_kos") == 0, "50 KOs makes Knockout Artist bronze ready to claim")
	var before: int = p.coins
	_check(p.claim_achievement("a_kos").size() == 1 and p.coins == before + EconomyCatalog.ACHIEVEMENT_COINS[0], "claiming it pays its Coins")
	p.record_match(_summary(false, 1), "2026-12-21")
	before = p.coins
	_check(p.claim_achievement("a_kos").is_empty() and p.coins == before and p.claim_achievement("nothing").is_empty(), "a tier is paid only once")
	p.counters["bank_kos"] = 1000
	_check(p.claimable_tiers("a_bank") == 3 and not p.has_item("title_bank_shot"), "a title waits to be claimed")
	while not p.claim_achievement("a_bank").is_empty():
		pass
	_check(p.has_item("title_bank_shot") and p.has_item("title_ricochet_king"), "silver and gold tiers give their earned-only titles")
	var copy: PlayerProgress = PlayerProgress.from_dict(p.to_dict())
	_check(copy.coins == p.coins and copy.level == p.level and copy.has_item("title_bank_shot") and copy.daily.size() == 3,
		"progress survives save and load")



## What players see about achievements, titles and borders ties together (D-085).
func _test_clear_goals() -> void:
	var given: Dictionary = {}
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		for t: int in 3:
			_check(not "%s" in EconomyCatalog.tier_goal(a, t) and (t == 0 or int(a["tiers"][t]) > int(a["tiers"][t - 1])), "goals: %s: %s" % [a["id"], EconomyCatalog.tier_goal(a, t)])
			var prize: String = a.get(EconomyCatalog.TIER_ITEMS[t], "")
			if prize != "":
				_check(not EconomyCatalog.item(prize).is_empty() and not given.has(prize), "goals: %s is a real item, given once" % prize)
				given[prize] = true
	_check(EconomyCatalog.tier_goal(EconomyCatalog.achievement("a_eight"), 0) == "Win a battle of 8 players", "goals: a target of 1 reads naturally")
	_check(PlayerProgress.look_how("title_painter") == "Paint 10,000% of the floor, all battles added up", "goals: percent signs")
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	var looks: Array[String] = SeasonCatalog.items_of(p.season)
	for entry: Dictionary in EconomyCatalog.ITEMS:
		if not entry.get("default", false) and int(entry.get("price", 0)) == 0:
			looks.append(entry["id"])
	for hero: String in CharacterRoster.ids():
		for level: int in PlayerProgress.MASTERY_ITEM_LEVELS:
			looks.append("m%d_%s" % [level, hero])
	for id: String in looks:
		_check(PlayerProgress.look_how(id) != "" and (id == "title_lucky" or int(p.look_goal(id)["target"]) > 0), "goals: %s says how to get it and how far you are" % id)

	# Winning with half your health, and what the results point at
	p.counters["kos"] = 48
	var r: Dictionary = p.record_match(_summary(true, 1, {"health_ratio": 0.5, "best_hit": 10}), "2026-12-22")
	_check(p.stat_value("healthy_wins") == 1, "goals: half your health is enough for Untouchable")
	_check(r["tiers"] == [{"id": "a_flawless", "tier": 0}] and r["nearest"] == "a_kos", "goals: the results say what was reached and what is close %s %s" % [r["tiers"], r["nearest"]])
	_check(Attention.achievements(p) == 1 and Attention.tab("progress", p) >= 1, "goals: a tier to claim has a dot")
	p.claim_achievement("a_flawless")
	_check(Attention.achievements(p) == 0, "goals: claiming clears it")
	_check(p.record_match(_summary(false, 0, {"best_hit": 10}), "2026-12-22")["tiers"].is_empty(), "goals: a tier is announced once")

	# Saves from before
	var old: Dictionary = PlayerProgress.create().to_dict()
	old["counters"] = {"full_health_wins": 1, "damage": 60000}
	old["achievements"] = {"a_flawless": 1, "a_dmg": 1, "a_owned": 3}
	old["items"]["border_collector"] = true
	var q: PlayerProgress = PlayerProgress.from_dict(old)
	_check(q.stat_value("healthy_wins") == 1 and q.claimable_tiers("a_flawless") == 0, "goals: full-health wins still count, and aren't paid twice")
	_check(q.claimable_tiers("a_dmg") == 1 and q.claim_achievement("a_dmg")[1]["item"] == "title_bumper_car", "goals: an easier target can be claimed straight away")
	_check(q.claimable_tiers("a_owned") == 0 and q.tiers_claimed("a_owned") == 3 and q.has_item("border_collector"), "goals: a harder target takes nothing away")

	# Season 1's border again for someone who got it in the preseason
	p.items["border_season_1"] = true
	p.pass_xp = SeasonCatalog.total_xp(SeasonCatalog.PASS_TIERS)
	_check(p.claim_tier(SeasonCatalog.PASS_TIERS) == {"kind": "coins", "amount": SeasonCatalog.BORDER_FALLBACK_COINS}, "goals: a border you own pays Coins instead")


## Titles are earned with hard feats, or bought to show off Coins (D-074).
func _test_titles() -> void:
	for entry: Dictionary in EconomyCatalog.items_of("title"):
		var id: String = entry["id"]
		var ways: int = int(entry.get("default", false)) + int(int(entry.get("price", 0)) > 0) + int(entry.has("source")) + int(not EconomyCatalog.goal_of(id).is_empty())
		_check(ways == 1 and entry["rarity"] in EconomyCatalog.RARITIES, "titles: %s has one way to get it and a rarity" % id)
		_check(not "%" in PlayerProgress.look_how(id).replace("% of", "").replace("5% health", ""), "titles: %s says how: %s" % [id, PlayerProgress.look_how(id)])
	_check(int(EconomyCatalog.item("title_full_house")["target"]) == CharacterRoster.ids().size(), "titles: FULL HOUSE needs every hero")
	_check(PlayerProgress.look_how("title_wrecking_ball") == "Knock out 5,000 rivals" and PlayerProgress.look_how("m10_toxic") == "Reach mastery 10 with TOXIC", "titles: how to get them")

	var p := PlayerProgress.create()
	var feat: Dictionary = {"field": 8, "triple_ko": 1, "health_ratio": 0.04}
	for unfair: Dictionary in [{"difficulty": 0}, {"private": true}]:
		p.record_match(_summary(true, 5, feat.merged(unfair)), "2026-12-21")
	_check(p.streak == 0 and not p.has_item("title_hat_trick") and not p.has_item("title_battle_boss"), "titles: Easy bots and private rooms don't count")
	var report: Dictionary = p.record_match(_summary(true, 5, feat), "2026-12-21")
	_check(p.has_item("title_hat_trick") and p.has_item("title_battle_boss") and p.stat_value("clutch_wins") == 1, "titles: feats in a fair battle give theirs")
	_check("TITLE EARNED: HAT-TRICK HERO" in report["achievements"], "titles: the results say so")
	for _i: int in 3:
		p.record_match(_summary(true, 0), "2026-12-21")
	p.record_match(_summary(false, 0, {"difficulty": 0}), "2026-12-21")
	_check(p.streak == 4, "titles: an Easy battle leaves the streak alone")
	p.record_leave(_summary(false, 0), "2026-12-21")
	_check(p.streak == 0, "titles: walking out ends the streak")
	p.coins = 25000
	p.check_titles()
	_check(p.has_item("title_coin_dragon"), "titles: holding 25,000 Coins gives COIN DRAGON")

	# Saves from before D-074
	var old: Dictionary = PlayerProgress.create().to_dict()
	old.erase("new_looks")
	old["items"]["title_bumper_car"] = true
	old["title"] = "title_bumper_car"
	old["achievements"] = {"a_streak": 3}
	var q: PlayerProgress = PlayerProgress.from_dict(old)
	q.check_titles()
	_check(q.title == "title_bumper_car" and q.has_item("title_bumper_car"), "titles: a title bought earlier is kept")
	_check(q.has_item("title_unstoppable") and q.has_item("title_on_fire") and q.unseen.size() == 2, "titles: tiers reached earlier hand over their titles")
	q.check_titles()
	_check(q.unseen.size() == 2, "titles: only once")

	# Red dot until looked at or worn
	_check(Attention.looks(q, "title") == 2 and Attention.looks(q, "border") == 0, "titles: new ones have a dot")
	q.equip("title_on_fire")
	_check(Attention.looks(q) == 1, "titles: wearing one clears its dot")
	_check(q.see_looks(["title_unstoppable"] as Array[String]) and Attention.looks(q) == 0, "titles: looking clears it too")
	p.coins = 5000
	p.new_looks.clear()
	p.buy("title_gold_collector")
	_check(Attention.looks(p) == 0, "titles: a bought one has no dot")


## Big rewards wait to be shown, once each, and survive closing the app (D-056).
func _test_unseen_rewards() -> void:
	var p := PlayerProgress.create()
	p.add_xp(EconomyCatalog.xp_for_level(1))
	_check(p.unseen.size() == 1 and p.unseen[0]["id"] == "champ", "a level road fighter waits to be shown")
	p.trophies = 130
	p.take_rank_rewards()
	p.take_rank_rewards()
	p.counters["triple_ko"] = 1
	p.check_titles()
	p.check_titles()
	var kinds: Array = p.unseen.map(func(r: Dictionary) -> String: return r["kind"])
	_check(kinds == ["fighter", "rank", "title"], "a rank and earned titles wait too, once each %s" % [kinds])
	_check(PlayerProgress.from_dict(p.to_dict()).unseen.size() == 3, "they are still waiting after a restart")
	var got: Array[Dictionary] = [{"kind": "coins", "amount": 100}, {"kind": "drop"}, {"kind": "coins", "amount": 150}, {"kind": "border", "item": "border_gold"}]
	var tiles: Array[Dictionary] = PlayerProgress.merge_rewards(got)
	_check(tiles.size() == 3 and tiles[1]["amount"] == 250 and tiles[2]["amount"] == 1, "the summary adds up Coins and Drops")
	_check(PlayerProgress.split_line("HEAVY HITTER GOLD  +500  +CRIMSON") == ["HEAVY HITTER GOLD  +CRIMSON", 500], "report lines split into text and Coins")


## A save cut short at any point must never lose progress (D-056).
func _test_safe_save() -> void:
	var path: String = "user://test_safe_save.cfg"
	var files: Array[String] = [path, path + ".new", path + ".bak"]
	for f: String in files:
		DirAccess.remove_absolute(f)
	_check(SafeFile.load_newest(path).is_empty(), "no save yet")
	_check(SafeFile.save(path, {"coins": 1}) and SafeFile.save(path, {"coins": 2}), "saving works")
	_check(SafeFile.load_newest(path) == {"coins": 2}, "the newest save loads")
	var whole: String = FileAccess.get_file_as_string(path)
	for part: float in [0.0, 0.3, 0.6, 0.9]:
		var f := FileAccess.open(path, FileAccess.WRITE)
		f.store_string(whole.substr(0, int(whole.length() * part)))
		f.close()
		_check(SafeFile.load_newest(path) == {"coins": 1}, "a save cut at %d%% falls back to the backup" % roundi(part * 100))
	_check(SafeFile.save(path, {"coins": 3}) and SafeFile.read(path + ".bak") == {"coins": 1}, "a damaged save never replaces the backup")
	DirAccess.rename_absolute(path, path + ".new")
	_check(SafeFile.load_newest(path) == {"coins": 3}, "stopping between the two renames loses nothing")
	for f: String in files:
		DirAccess.remove_absolute(f)


# --- Characters and abilities (D-022) ---------------------------------------------

## A world with the given characters placed by hand, abilities ready.
func _cast(chars: Array[String], positions: Array[Vector2]) -> SimWorld:
	var w := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
	for i: int in chars.size():
		var b: SimBody = w.add_body(chars[i], true, chars[i], 0)
		b.position = positions[i]
		b.ability_wait = 0.0
	w.running = true
	return w


func _test_character_stats() -> void:
	var w := _cast(["robo", "champ", "dash", "shadow"], [Vector2(300, 400), Vector2(500, 400), Vector2(300, 700), Vector2(500, 700)])
	var robo: SimBody = w.bodies[0]
	var champ: SimBody = w.bodies[1]
	_check(is_equal_approx(robo.mass, 1.0) and is_equal_approx(robo.max_health, 100.0), "Robo is the 3/3/3/3 baseline")
	_check(champ.mass > 1.1 and champ.max_health < 95.0, "Champ is heavy (%.2f) and fragile (%.0f HP)" % [champ.mass, champ.max_health])
	_check(w.launch_speed(w.bodies[2], 1.0) > w.launch_speed(robo, 1.0) * 1.1, "Dash launches faster than Robo")
	_check(w.bodies[3].mass < 0.85, "Shadow is the lightest")
	var total_ok: bool = true
	for id: String in CharacterRoster.ids():
		var st: Dictionary = CharacterRoster.stats(id)
		var sum: int = 0
		for v: int in st.values():
			sum += v
		total_ok = total_ok and sum == 12
	_check(total_ok, "every character has 12 stat points")
	var t := SimTuning.new()
	t.character_stats = false
	var w2 := SimWorld.new(ArenaLayout.arena_03(), t)
	var c2: SimBody = w2.add_body("champ", true, "c", 0)
	_check(is_equal_approx(c2.mass, 1.0) and is_equal_approx(c2.max_health, 100.0), "stats off makes everyone equal")


func _test_ability_rules() -> void:
	var w := _cast(["frost", "dash"], [Vector2(300, 400), Vector2(300, 700)])
	var frost: SimBody = w.bodies[0]
	var dash: SimBody = w.bodies[1]
	var fresh := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
	var f2: SimBody = fresh.add_body("robo", true, "r", 0)
	fresh.running = true
	_check(not fresh.use_ability(f2.id) and f2.ability_charge() > 0.4 and f2.ability_charge() < 0.6, "abilities start half charged")
	_check(w.use_ability(dash.id) and dash.armed, "Nitro tapped while stopped waits for the launch")
	_check(w.use_ability(frost.id) and frost.armed, "Frost arms Deep Freeze while stopped")
	_check(not w.use_ability(frost.id), "can't use it again until it recharges")
	w.launch(frost.id, Vector2.RIGHT, 0.5)
	_check(frost.flight_effect and not frost.armed, "the next launch carries the armed effect")
	var slow: float = w.launch_speed(dash, 0.5)
	w.launch(dash.id, Vector2.RIGHT, 0.5)
	_check(not dash.armed and dash.velocity.length() > slow * 1.2, "queued Nitro fires on launch")
	dash.ability_wait = 0.0
	w.step(1.0 / 60.0)
	_check(w.use_ability(dash.id), "Nitro works while moving")
	frost.ability_wait = 0.0
	frost.flight_effect = false
	_check(w.use_ability(frost.id) and frost.flight_effect, "Deep Freeze tapped mid-flight powers the current flight")
	# Pressed while the next shot is being aimed (D-100)
	for b: SimBody in [frost, dash] as Array[SimBody]:
		b.ability_wait = 0.0
		b.flight_effect = false
		var rolling: Vector2 = b.velocity
		_check(not b.at_rest and w.use_ability(b.id, true) and b.armed and not b.flight_effect and b.velocity == rolling,
			"%s pressed while aiming mid-roll waits for the aimed shot" % b.character_id)
		b.armed = false
	var before: float = dash.ability_wait
	var robo: SimBody = w.add_body("robo", true, "r", 0)
	w._deal(robo, dash, 20.0)
	_check(dash.ability_wait < before - 1.5, "dealing damage charges the ability faster")
	var t := SimTuning.new()
	t.abilities_enabled = false
	var off := SimWorld.new(ArenaLayout.arena_03(), t)
	var q: SimBody = off.add_body("quake", true, "q", 0)
	q.ability_wait = 0.0
	off.running = true
	_check(not off.use_ability(q.id), "abilities can be switched off")


func _test_abilities_hit_effects() -> void:
	# Rammer plows through
	var w := _cast(["rammer", "robo"], [Vector2(250, 550), Vector2(450, 550)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 1.0)
	var peak: float = w.bodies[0].speed()
	var hit_speed: float = -1.0
	for _i: int in 30:
		w.step(1.0 / 60.0)
		if not w.bodies[0].flight_effect and hit_speed < 0.0:
			hit_speed = w.bodies[0].speed()
	_check(hit_speed > peak * 0.45, "Stampede keeps Rammer moving after the hit (%.0f of %.0f)" % [hit_speed, peak])
	# Frost freezes the target
	w = _cast(["frost", "robo"], [Vector2(250, 550), Vector2(450, 550)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.8)
	_run(w, 0.3)
	_check(w.bodies[1].freeze_time > 0.0 and not w.can_launch(w.bodies[1]), "Deep Freeze stops the target launching")
	# Volt chains to a second enemy and stuns it
	w = _cast(["volt", "robo", "quake"], [Vector2(250, 550), Vector2(450, 550), Vector2(500, 800)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.8)
	_run(w, 0.3)
	_check(w.bodies[2].damage_taken >= 8.0 and w.bodies[2].stun_time > 0.0, "Chain Lightning hits and stuns a second enemy")
	# Spike Shell reflects damage
	w = _cast(["robo", "spike"], [Vector2(250, 550), Vector2(450, 550)])
	w.use_ability(1)
	w.launch(0, Vector2.RIGHT, 1.0)
	_run(w, 0.3)
	_check(w.bodies[0].damage_taken > 1.0, "Spike Shell sends damage back to the attacker (%.1f)" % w.bodies[0].damage_taken)
	# Shadow is hidden and hits harder
	w = _cast(["shadow", "robo"], [Vector2(250, 550), Vector2(650, 550)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.6)
	w.step(1.0 / 60.0)
	_check(w.bodies[0].is_hidden(), "Vanish hides Shadow during the launch")
	var bot := BotBrain.new(w, 1, 1)
	w.bodies[1].at_rest = true
	var shot: Dictionary = bot.choose_shot(w.bodies[1])
	_check(shot.get("target") == null, "bots can't target a hidden Shadow")
	# Champ: wall slam bonus
	w = _cast(["champ", "robo"], [Vector2(300, 550), Vector2(420, 550)])
	w.bodies[1].position = Vector2(300, 400)
	w.bodies[0].position = Vector2(300, 600)
	w.use_ability(0)
	w.launch(0, Vector2.UP, 0.9)
	_run(w, 1.0)
	_check(w.bodies[1].damage_taken > 15.0, "Body Slam into a wall adds bonus damage (%.1f)" % w.bodies[1].damage_taken)


func _test_abilities_area_effects() -> void:
	# Boom
	var w := _cast(["boom", "robo", "quake"], [Vector2(400, 550), Vector2(520, 550), Vector2(400, 420)])
	w.use_ability(0)
	w.step(1.0 / 60.0)
	var boom_dmg: float = w.tuning.abilities.boom_damage
	_check(w.bodies[1].damage_taken >= boom_dmg and w.bodies[2].damage_taken >= boom_dmg, "Detonate hits everyone close by")
	_check(is_equal_approx(w.bodies[0].damage_taken, w.tuning.abilities.boom_self_damage) and w.bodies[1].speed() > 300.0, "Detonate costs Boom some HP and knocks back")
	for rivals: int in [1, 2]:
		w = _cast(["boom", "robo", "robo"], [Vector2(400, 550), Vector2(520, 550), Vector2(400, 420) if rivals == 2 else Vector2(1500, 850)])
		w.bodies[0].health = 50.0
		w.use_ability(0)
		var want: float = 50.0 - w.tuning.abilities.boom_self_damage + w.tuning.abilities.boom_crowd_heal * (rivals - 1)
		_check(is_equal_approx(w.bodies[0].health, want), "Detonate on %d: Boom ends on %.0f health" % [rivals, w.bodies[0].health])
	# Robo repair, interrupted by a hit
	w = _cast(["robo", "quake"], [Vector2(300, 550), Vector2(600, 800)])
	w.bodies[0].health = 50.0
	w.use_ability(0)
	_run(w, 1.0)
	_check(w.bodies[0].health > 52.5, "Repair heals over time (%.1f)" % w.bodies[0].health)
	w._deal(w.bodies[0], w.bodies[1], 5.0)
	var after_hit: float = w.bodies[0].health
	_run(w, 1.0)
	_check(is_equal_approx(w.bodies[0].health, after_hit), "a hit stops Repair")
	# Toxic acid pool
	w = _cast(["toxic", "robo"], [Vector2(300, 550), Vector2(380, 550)])
	w.use_ability(0)
	_run(w, 2.0)
	_check(w.bodies[1].damage_taken > 5.0 and w.bodies[0].damage_taken < 0.1, "Acid Pool hurts enemies, not Toxic")
	# Toxic leaks waste puddles as it moves, and they hurt whoever touches them
	w = _cast(["toxic", "robo"], [Vector2(400, 550), Vector2(1300, 550)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.8)
	_run(w, 1.5)
	var leaks: Array = w.abilities.zones.filter(func(z: Dictionary) -> bool: return z["kind"] == "leak")
	_check(leaks.size() >= 4, "Toxic Leak drops waste puddles along its path (%d)" % leaks.size())
	w.abilities.zones = w.abilities.zones.filter(func(z: Dictionary) -> bool: return z["kind"] == "leak")
	w.bodies[0].leak_time = 0.0
	var victim: SimBody = w.bodies[1]
	var before: float = victim.damage_taken
	victim.position = leaks[leaks.size() - 1]["pos"]
	victim.velocity = Vector2.ZERO
	_run(w, 0.5)
	var leak_dmg: float = victim.damage_taken - before
	_check(leak_dmg > 0.5 and leak_dmg < 3.0, "leak puddles hurt, without stacking (%.2f)" % leak_dmg)
	# Spore cloud weakens launches
	w = _cast(["spore", "robo"], [Vector2(300, 550), Vector2(400, 550)])
	var normal: float = w.launch_speed(w.bodies[1], 1.0)
	w.use_ability(0)
	w.step(1.0 / 60.0)
	_check(w.launch_speed(w.bodies[1], 1.0) < normal * 0.8, "Spore Cloud weakens enemy launches")
	# Quake stuns
	w = _cast(["quake", "robo"], [Vector2(300, 550), Vector2(450, 550)])
	w.use_ability(0)
	_check(not w.can_launch(w.bodies[1]) and w.bodies[1].speed() > 100.0, "Shockwave pushes and stuns")
	# Magnet repel when stopped
	w = _cast(["magnet", "robo"], [Vector2(300, 550), Vector2(450, 550)])
	w.use_ability(0)
	_check(w.bodies[1].velocity.x > 300.0 and w.can_launch(w.bodies[0]), "Polarity repels when Magnet is stopped")
	# Gravity well pulls a stopped enemy, who can still launch
	w = _cast(["gravity", "robo"], [Vector2(250, 550), Vector2(500, 750)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.35)
	_run(w, 3.0)
	_check(w.abilities.zones.size() == 1 or w.bodies[1].position.y < 749.0, "Singularity opens where Gravity stops")
	var start: Vector2 = w.bodies[1].position
	_run(w, 0.5)
	_check(w.bodies[1].position.distance_to(start) > 20.0 or w.abilities.zones.is_empty(), "the well drags a stopped enemy")
	_check(w.bodies[1].at_rest, "a stopped enemy in the well can still launch")
	# Blaze burns
	w = _cast(["blaze", "robo"], [Vector2(250, 550), Vector2(450, 650)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.6)
	_run(w, 1.0)
	w.bodies[1].position = Vector2(330, 550)
	_run(w, 1.5)
	_check(w.bodies[1].damage_taken > 2.0, "Fire Trail burns enemies who touch it (%.1f)" % w.bodies[1].damage_taken)


func _test_abilities_movement() -> void:
	var w := _cast(["void", "robo"], [Vector2(250, 550), Vector2(600, 850)])
	w.launch(0, Vector2.RIGHT, 0.5)
	w.step(1.0 / 60.0)
	var x0: float = w.bodies[0].position.x
	var v0: float = w.bodies[0].speed()
	w.use_ability(0)
	_check(w.bodies[0].position.x - x0 > 200.0 and is_equal_approx(w.bodies[0].speed(), v0), "Blink teleports ahead and keeps speed")
	w = _cast(["dash", "robo"], [Vector2(250, 550), Vector2(600, 850)])
	w.launch(0, Vector2.RIGHT, 0.3)
	w.step(1.0 / 60.0)
	var slow: float = w.bodies[0].speed()
	w.use_ability(0)
	_check(w.bodies[0].speed() > slow * 1.5, "Nitro boosts Dash")
	# Tide current
	w = _cast(["tide", "robo"], [Vector2(250, 550), Vector2(450, 650)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.6)
	_run(w, 0.8)
	w.bodies[1].position = Vector2(330, 560)
	var p0: Vector2 = w.bodies[1].position
	_run(w, 0.5)
	_check(w.bodies[1].position.x > p0.x + 30.0, "Riptide sweeps others along its path")
	# Saw: glancing hits count as head-on
	var glance: Array[float] = []
	for buzz: bool in [false, true]:
		w = _cast(["saw", "robo"], [Vector2(250, 550), Vector2(500, 630)])
		if buzz:
			w.use_ability(0)
		w.launch(0, Vector2.RIGHT, 1.0)
		_run(w, 0.4)
		glance.append(w.bodies[1].damage_taken)
	w = _cast(["saw", "robo"], [Vector2(250, 550), Vector2(500, 630)])
	w.use_ability(0)
	w.deal_ability_damage(w.bodies[0], w.bodies[1], 10.0)
	_check(is_equal_approx(w.bodies[0].damage_taken, 10.0 * w.tuning.abilities.buzz_mult), "Buzzsaw softens hits on Saw")
	_check(glance[1] > glance[0] * 1.5 + 1.0, "Buzzsaw makes glancing hits count (%.1f vs %.1f)" % [glance[1], glance[0]])


func _test_bots_use_abilities() -> void:
	var w := SimWorld.new(ArenaLayout.arena_02(), SimTuning.new())
	var bots: Array[BotBrain] = []
	var ids: Array[String] = CharacterRoster.ids()
	for i: int in 8:
		var b: SimBody = w.add_body(ids[i * 2], true, ids[i * 2], i)
		bots.append(BotBrain.new(w, b.id, 100 + i))
	w.running = true
	while not w.finished and w.match_time < 300.0:
		for bot: BotBrain in bots:
			bot.update(1.0 / 60.0)
		w.step(1.0 / 60.0)
	var used: int = 0
	for b: SimBody in w.bodies:
		used += b.abilities_used
	_check(w.finished and used >= 6, "bots use abilities in a full match (%d uses)" % used)


func _test_second_wave_abilities() -> void:
	# Fang heals from the first hit
	var w := _cast(["fang", "robo"], [Vector2(250, 550), Vector2(450, 550)])
	w.bodies[0].health = 50.0
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 1.0)
	_run(w, 0.3)
	_check(w.bodies[0].health > 50.0, "Bloodbite heals Fang (%.1f)" % w.bodies[0].health)
	# Steam's armed launch is faster
	w = _cast(["steam", "robo"], [Vector2(250, 550), Vector2(600, 850)])
	var normal: float = w.launch_speed(w.bodies[0], 1.0)
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 1.0)
	_check(w.bodies[0].speed() > normal * 1.25, "Overpressure launches faster than full power")
	w.deal_ability_damage(w.bodies[0], w.bodies[1], 10.0)
	_check(is_equal_approx(w.bodies[0].damage_taken, 10.0 * w.tuning.abilities.overpressure_mult), "Overpressure softens hits on Steam")
	# Pharaoh curses
	w = _cast(["pharaoh", "robo"], [Vector2(250, 550), Vector2(450, 550)])
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.8)
	_run(w, 0.3)
	_check(w.bodies[1].curse_time > 0.0, "Curse marks the first enemy hit")
	# Draco takes half damage
	w = _cast(["draco", "robo"], [Vector2(300, 550), Vector2(600, 850)])
	w.use_ability(0)
	w._deal(w.bodies[0], w.bodies[1], 10.0)
	_check(is_equal_approx(w.bodies[0].damage_taken, 10.0 * w.tuning.abilities.scales_mult), "Dragon Scales cuts damage")
	# Jester swaps
	w = _cast(["jester", "robo"], [Vector2(300, 550), Vector2(500, 700)])
	w.use_ability(0)
	_check(w.bodies[0].position == Vector2(500, 700) and w.bodies[1].position == Vector2(300, 550), "Switcheroo swaps places")
	# Alien holds the nearest enemy
	w = _cast(["alien", "robo"], [Vector2(300, 550), Vector2(500, 700)])
	w.use_ability(0)
	_check(not w.can_launch(w.bodies[1]), "Tractor Beam holds the nearest enemy")
	# Knight is heavier, then back to normal
	w = _cast(["knight", "robo"], [Vector2(300, 550), Vector2(600, 850)])
	var m0: float = w.bodies[0].mass
	w.use_ability(0)
	_check(w.bodies[0].mass > m0 * 2.5, "Bulwark makes Knight much heavier")
	_run(w, 3.5)
	_check(is_equal_approx(w.bodies[0].mass, m0), "Bulwark wears off")
	# Hive's swarm stings
	w = _cast(["hive", "robo"], [Vector2(300, 550), Vector2(600, 600)])
	w.use_ability(0)
	_run(w, 3.0)
	_check(w.bodies[1].damage_taken > 4.0, "Swarm chases and stings (%.1f)" % w.bodies[1].damage_taken)
	# Wizard rewinds
	w = _cast(["wizard", "robo"], [Vector2(300, 550), Vector2(600, 850)])
	_run(w, 0.5)
	w.launch(0, Vector2.RIGHT, 0.8)
	_run(w, 1.0)
	w.use_ability(0)
	_check(w.bodies[0].position.distance_to(Vector2(300, 550)) < 5.0 and w.can_launch(w.bodies[0]), "Rewind returns Wizard, ready to launch")
	# Biker swerves at the nearest enemy
	w = _cast(["biker", "robo"], [Vector2(300, 550), Vector2(400, 850)])
	w.launch(0, Vector2.RIGHT, 0.8)
	w.step(1.0 / 60.0)
	w.use_ability(0)
	_check(w.bodies[0].velocity.normalized().dot((w.bodies[1].position - w.bodies[0].position).normalized()) > 0.99, "Swerve turns Biker at the nearest enemy")
	# A knockout heals Biker and Rammer and readies the ability; nobody else gets that (D-059, D-060)
	for id: String in ["biker", "rammer", "robo"]:
		w = _cast([id, "robo", "robo"], [Vector2(300, 550), Vector2(700, 850), Vector2(1500, 850)])
		w.bodies[0].health = 20.0
		w.bodies[0].ability_wait = 5.0
		w.bodies[1].health = 1.0
		w.deal_ability_damage(w.bodies[1], w.bodies[0], 2.0)
		w.step(1.0 / 60.0)
		var refuelled: bool = w.bodies[0].health > 30.0 and w.bodies[0].ability_ready()
		_check(not w.bodies[1].alive and refuelled == (id != "robo"), "%s after a knockout: refuelled %s" % [id, refuelled])
	# Target's airstrike explodes after the fuse
	w = _cast(["target", "robo"], [Vector2(300, 550), Vector2(600, 800)])
	w.use_ability(0)
	_run(w, 1.0)
	_check(w.bodies[1].damage_taken < 0.1, "Airstrike waits for its fuse")
	_run(w, 0.7)
	_check(w.bodies[1].damage_taken >= w.tuning.abilities.strike_damage * 0.9, "Airstrike explodes on the marked spot")
	# Shark finishes weakened enemies
	w = _cast(["shark", "robo"], [Vector2(250, 550), Vector2(450, 550)])
	w.bodies[1].health = 40.0
	var base_hit: float = _first_hit_damage(["shark", "robo"], false)
	var frenzy_hit: float = _first_hit_damage(["shark", "robo"], true)
	_check(frenzy_hit > base_hit * 1.3, "Frenzy hits weakened enemies harder (%.1f vs %.1f)" % [frenzy_hit, base_hit])
	# Storm slides further
	var reach: Array[float] = []
	for glide: bool in [false, true]:
		w = _cast(["storm", "robo"], [Vector2(200, 900), Vector2(300, 250)])
		if glide:
			w.use_ability(0)
		w.launch(0, Vector2.RIGHT, 0.25)
		_run(w, 1.5)
		reach.append(w.bodies[0].position.x)
	_check(reach[1] > reach[0] + 60.0, "Tailwind slides further (%.0f vs %.0f)" % [reach[1], reach[0]])
	# Chilli stops sooner
	w = _cast(["chilli", "robo"], [Vector2(250, 550), Vector2(600, 950)])
	w.use_ability(0)
	_check(w.tuning.stop_speed * w.abilities.stop_mult(w.bodies[0]) > w.tuning.stop_speed * 3.0, "Hot Feet raises the stop threshold")
	# Thorn's brambles slow an enemy rolling in
	var travel: Array[float] = []
	for thorns: bool in [false, true]:
		w = _cast(["thorn", "robo"], [Vector2(300, 250), Vector2(200, 900)])
		if thorns:
			w.abilities._add_zone("bramble", Vector2(330, 900), 120.0, 6.0, w.bodies[0])
		w.launch(1, Vector2.RIGHT, 0.4)
		_run(w, 2.0)
		travel.append(w.bodies[1].position.x)
	_check(travel[1] < travel[0] - 100.0, "Brambles stop enemies (%.0f vs %.0f)" % [travel[1], travel[0]])


## Damage the first character deals on a full-power head-on hit, with or without its ability.
func _first_hit_damage(chars: Array[String], ability: bool) -> float:
	var w := _cast(chars, [Vector2(250, 550), Vector2(450, 550)])
	w.bodies[1].health = 40.0
	if ability:
		w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 1.0)
	_run(w, 0.3)
	return w.bodies[1].damage_taken


## Every character's button does something when charged, stopped or moving (D-031).
## The Android export loaded default_tuning.tres with no ability numbers, so on
## phones every cooldown fell back to 15 s and Toxic (and others) crashed (D-034).
func _test_ability_tuning_never_missing() -> void:
	var t: SimTuning = (load("res://resources/default_tuning.tres") as SimTuning).duplicate() as SimTuning
	_check(t.abilities != null, "default tuning has ability numbers")
	t.abilities = null
	_check(t.abilities != null, "ability numbers can't be cleared to null")
	_check(is_equal_approx(t.abilities.cooldown("toxic"), 14.0), "Toxic cooldown is 14 s, not the 15 s fallback")
	var world := SimWorld.new(ArenaLayout.by_id("stone_ruins"), t)
	var toxic: SimBody = world.add_body("toxic", false, "YOU", 0)
	_check(is_equal_approx(toxic.ability_cooldown, 14.0), "Toxic body gets its own cooldown")
	for cid: String in CharacterRoster.ids():
		_check(t.abilities.cooldowns.has(cid), "%s has a cooldown entry" % cid)


func _test_every_ability_fires() -> void:
	var dead: Array[String] = []
	for cid: String in CharacterRoster.ids():
		for moving: bool in [false, true]:
			var w := _cast([cid, "robo"] as Array[String], [Vector2(600, 540), Vector2(1000, 540)] as Array[Vector2])
			var me: SimBody = w.bodies[0]
			if moving:
				w.launch(me.id, Vector2.UP, 0.6)
				w.step(1.0 / 60.0)
			var fired: Array = [false]
			w.ability_used.connect(func(b: SimBody) -> void: fired[0] = fired[0] or b == me)
			if not w.use_ability(me.id) or not fired[0] or me.ability_wait <= 0.0:
				dead.append(cid + (" moving" if moving else " stopped"))
	_check(dead.is_empty(), "all %d abilities fire when tapped, stopped or moving %s" % [CharacterRoster.ids().size(), str(dead) if dead else ""])
	# Toxic specifically: tapping drops a pool and starts the leak
	var tw := _cast(["toxic", "robo"] as Array[String], [Vector2(600, 540), Vector2(1000, 540)] as Array[Vector2])
	tw.use_ability(0)
	var pools: Array = tw.abilities.zones.filter(func(z: Dictionary) -> bool: return z["kind"] == "acid")
	_check(pools.size() == 1 and tw.bodies[0].leak_time > 0.0, "tapping Toxic drops a pool and starts the leak")


## D-035: every character has Conor's pose, portrait and ability icon, and the
## UI kit pieces the screens use are all there (GameArt falls back silently,
## so a missing file would only show up as old art on the phone).
func _test_character_art_complete() -> void:
	for id: String in CharacterRoster.ids():
		for folder: String in ["poses", "portraits", "abilities"]:
			var path: String = "res://assets/%s/%s.png" % [folder, id]
			_check(ResourceLoader.exists(path), "%s has art in %s" % [id, folder])
	for name: String in ["logo", "coin", "gem", "star", "trophy", "lock", "drop_closed", "drop_open",
			"button", "panel", "frame_blue", "frame_purple", "frame_gold", "splash"]:
		_check(ResourceLoader.exists("res://assets/ui/%s.png" % name), "UI art %s exists" % name)



## D-038: the tutorial's steps finish on the right events, in order.
func _test_tutorial_steps() -> void:
	var t := TutorialSteps.new(true)
	_check(t.total() == 5 and t.number() == 1 and t.current_id() == "aim", "tutorial starts on aiming, 5 steps")
	_check(not t.notify("wall", 900.0) and not t.notify("damage", 50.0), "aim step ignores walls and hits")
	_check(t.notify("launch") and t.current_id() == "bounce", "a launch finishes the aim step")
	_check(not t.notify("wall", 900.0), "bounce step needs a launch made during it")
	t.notify("launch")
	_check(not t.notify("wall", TutorialSteps.MIN_BOUNCE_SPEED - 1.0), "a gentle wall nudge is not a bounce")
	_check(t.notify("wall", 900.0) and t.current_id() == "hit", "a real wall bounce finishes the bounce step")
	_check(not t.notify("damage", 1.0), "a tiny bump doesn't finish the hit step")
	_check(t.notify("damage", TutorialSteps.HIT_DAMAGE) and t.current_id() == "ability", "enough damage finishes the hit step")
	_check(t.notify("ability") and t.current_id() == "win" and t.number() == 5, "using the ability moves on to the final fight")
	_check(not t.notify("launch") and t.notify("won") and t.done(), "winning the match completes the tutorial")
	for cid: String in CharacterRoster.ids():
		var lesson := TutorialSteps.new(true)
		lesson.index = 3
		if "%" in lesson.text(cid).replace("%.", "").replace("% ", "") or not CharacterAbility.display_name(cid) in lesson.text(cid):
			_check(false, "the ability lesson names the ability of %s" % cid)
		if TutorialSteps.first_opponents(cid).size() != 3 or cid in TutorialSteps.first_opponents(cid):
			_check(false, "the first battle has three other heroes for %s" % cid)
	var off := TutorialSteps.new(false)
	off.notify("launch")
	off.notify("launch")
	off.notify("wall", 900.0)
	off.notify("damage", 10.0)
	_check(off.total() == 4 and off.current_id() == "win" and off.number() == 4, "with abilities off the ability step is skipped")
	for cid: String in CharacterRoster.ids():
		if TutorialSteps.dummy_for(cid) == cid:
			_check(false, "tutorial dummy differs from player %s" % cid)
	_check(CharacterRoster.ids().has(TutorialSteps.dummy_for("robo")) and CharacterRoster.ids().has(TutorialSteps.dummy_for("rammer")), "tutorial dummy is a real character")


## A straight full-power launch at the still dummy in the tutorial arena deals
## enough damage to finish the "hit" step in one go.
func _test_tutorial_hit_is_reachable() -> void:
	var w := SimWorld.new(ArenaLayout.by_id(TutorialSteps.ARENA), SimTuning.new())
	var me: SimBody = w.add_body("rammer", false, "YOU", TutorialSteps.PLAYER_SPAWN)
	var dummy: SimBody = w.add_body("robo", true, TutorialSteps.DUMMY_NAME, TutorialSteps.DUMMY_SPAWN)
	w.running = true
	var dealt: Array = [0.0]
	w.impact.connect(func(a: SimBody, _b: SimBody, _p: Vector2, _s: float, da: float, db: float) -> void:
		dealt[0] += db if a == me else da)
	w.launch(me.id, dummy.position - me.position, 1.0)
	for i: int in 240:
		w.step(1.0 / 60.0)
	_check(dealt[0] >= TutorialSteps.HIT_DAMAGE, "full-power hit on the tutorial dummy deals %.1f (needs %.1f)" % [dealt[0], TutorialSteps.HIT_DAMAGE])


# --- Online (D-037) -------------------------------------------------------------------

func _test_net_protocol() -> void:
	var msg: Array = [NetProtocol.C_LAUNCH, Vector2(0.6, -0.8), 0.75]
	_check(NetProtocol.decode(NetProtocol.encode(msg)) == msg, "net: packets round-trip")
	_check(NetProtocol.decode(PackedByteArray([1, 2, 3])).is_empty(), "net: garbage packets are ignored")
	_check(NetProtocol.decode(var_to_bytes({"a": 1})).is_empty(), "net: non-array packets are ignored")
	var w := _world(2)
	var a: SimBody = w.bodies[0]
	a.position = Vector2(123.5, 456.25)
	a.velocity = Vector2(-50, 20)
	a.health = 42.5
	a.armed = true
	a.placement = 3
	a.eliminations = 2
	var copy := SimBody.new()
	NetProtocol.unpack_body(copy, NetProtocol.pack_body(a, true))
	_check(copy.position.is_equal_approx(a.position) and copy.velocity.is_equal_approx(a.velocity)
		and is_equal_approx(copy.health, 42.5) and copy.armed and copy.placement == 3 and copy.eliminations == 2,
		"net: body state and stats survive packing")
	var light := SimBody.new()
	light.eliminations = 7
	NetProtocol.unpack_body(light, NetProtocol.pack_body(a, false))
	_check(light.eliminations == 7 and light.armed, "net: state-only packets leave stats alone")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var code: String = NetProtocol.make_code(rng)
	_check(code.length() == NetProtocol.CODE_LENGTH and NetProtocol.clean_code(code.to_lower() + " ") == code,
		"net: join codes are %d letters and typing them in lower case works" % NetProtocol.CODE_LENGTH)
	_check(NetProtocol.clean_name("") == "PLAYER" and NetProtocol.clean_name("A very very long name!").length() <= 14,
		"net: player names are never empty or too long")
	_check(NetProtocol.valid_mode(99) == NetProtocol.MODE_ELIMINATION and NetProtocol.valid_mode(2) == NetProtocol.MODE_CAPTURE,
		"net: unknown modes fall back to Elimination")


## Skins: bought once, worn by their own hero only, seen by others (D-071).
func _test_skins() -> void:
	var ids: Dictionary = {}
	for skin: Dictionary in SkinCatalog.SKINS:
		ids[skin["id"]] = true
		_check(CharacterRoster.ids().has(skin["hero"]) and SkinCatalog.COIN_PRICES.has(skin["rarity"]) and SkinCatalog.GEM_PRICES.has(skin["rarity"])
			and EconomyCatalog.RARITY_COLORS.has(skin["rarity"]), "skins: %s has a hero, a price and a colour" % skin["id"])
	_check(ids.size() == SkinCatalog.SKINS.size(), "skins: every id is different")
	for id: String in SkinCatalog.available():
		var strip: Texture2D = load(SkinCatalog.art_path(id, "tokens"))
		_check(strip.get_width() == strip.get_height() * TokenFace.COUNT, "skins: %s has all six expressions" % id)
	var red: String = "skin_rammer_red_alert"
	_check(red in SkinCatalog.available("rammer") and not red in SkinCatalog.available("robo"), "skins: listed for their own hero")

	var p := PlayerProgress.create()
	_check(p.skin_of("rammer") == "" and not p.wear_skin("rammer", red), "skins: can't be worn before they are bought")
	p.coins = SkinCatalog.price(red) - 1
	_check(not p.buy_skin(red) and p.coins == SkinCatalog.price(red) - 1, "skins: too few Coins buys nothing")
	p.coins += 1
	_check(p.buy_skin(red) and p.coins == 0 and p.skin_of("rammer") == red, "skins: buying one pays and puts it on")
	p.coins = 100000
	_check(not p.buy_skin(red) and p.coins == 100000, "skins: never paid for twice")
	_check(not p.wear_skin("robo", red) and p.skin_of("robo") == "", "skins: only fit their own hero")
	_check(not p.buy_skin("skin_toxic_hazmat") and not p.buy_skin("skin_nobody"), "skins: need the hero first")
	p.gems = SkinCatalog.price("skin_robo_lime", true)
	_check(p.buy_skin("skin_robo_lime", true) and p.gems == 0 and p.coins == 100000, "skins: Gems work too")

	var save: Dictionary = SaveData.make(p, {}, "ANA", "rammer")
	save["progress"]["skins"]["dash"] = 7
	save["progress"]["skins"]["nobody"] = red
	var loaded: PlayerProgress = PlayerProgress.from_dict(SaveData.clean(save)["progress"])
	_check(loaded.skins == {"rammer": red, "robo": "skin_robo_lime"}, "skins: kept in an online save, broken ones dropped")
	var look: Dictionary = PlayerLook.clean(PlayerLook.of(p, "rammer"))
	_check(PlayerLook.skin_for(look, "rammer") == red and PlayerLook.skin_for(look, "dash") == "", "skins: others see it, on that hero only")
	_check(p.wear_skin("rammer", "") and p.skin_of("rammer") == "" and p.has_item(red), "skins: taking one off keeps it")
	var room := NetRoom.new("SKINS", 5)
	room.add_member(1, "ANA", "robo", {})
	room.set_look(1, PlayerLook.of(p, "robo"))
	_check(room.lobby_info()["players"][0]["look"]["skin"] == "skin_robo_lime", "skins: changing one in the lobby shows it")


## Avatars, borders and titles reach the other phones, and only real ones (D-062).
func _test_player_looks() -> void:
	for id: String in ["border_gold", "m8_toxic", "border_season_1"]:
		_check(PlayerLook.is_known(id, "border") and not PlayerLook.is_known(id, "title"), "look: %s is a border" % id)
	for entry: Dictionary in EconomyCatalog.ITEMS:
		_check(PlayerLook.is_known(entry["id"], entry["type"]), "look: %s can be shown to others" % entry["id"])
	for id: String in ["m5_toxic", "m10_toxic", SeasonCatalog.pass_title(1), SeasonCatalog.rank_title(2, 5)]:
		_check(PlayerLook.is_known(id, "title"), "look: %s is a title" % id)
	for id: String in ["", "title_season_RUDE", "title_rank_1_rude", "title_rank_RUDE_gold", "m5_nobody", "title_season_1_2", "title_season_-1"]:
		_check(not PlayerLook.is_known(id, "title"), "look: '%s' is refused as a title" % id)
	var none: Dictionary = {"avatar": EconomyCatalog.STARTERS[0], "border": "border_none", "title": "", "skin": ""}
	for bad: Variant in [null, 5, [], {"avatar": 3, "border": [], "title": {}}, {"avatar": "../x", "border": "res://x", "title": "HELLO", "skin": "../x"}]:
		_check(PlayerLook.clean(bad) == none, "look: %s falls back to the plain look" % str(bad))
	var look: Dictionary = {"avatar": "toxic", "border": "m8_toxic", "title": "title_rank_1_champion", "skin": "skin_robo_golden_king"}
	_check(PlayerLook.clean(look) == look, "look: a real look is passed on unchanged")
	_check(PlayerLook.of(PlayerProgress.create()) == PlayerLook.clean(PlayerLook.of(PlayerProgress.create())), "look: a new player's look is valid")
	var hello: Array = [NetProtocol.C_HELLO, NetProtocol.VERSION, "WWWWWWWWWWWWWW", "alien", "f".repeat(32), look]
	_check(NetProtocol.encode(hello).size() < NetProtocol.MAX_CLIENT_PACKET, "look: the hello message fits in a packet")
	var room := NetRoom.new("LOOKS", 5)
	room.add_member(1, "ANA", "rammer", look)
	room.add_member(2, "BEN", "boom", none)
	_check(room.lobby_info()["players"][0]["look"] == look, "look: the lobby shows it")
	room.start(1)
	for item: Array in room.take_outbox():
		if int(item[2][0]) == NetProtocol.S_START and int(item[0][0]) == 2:
			var mirror := NetMirror.new(item[2][1])
			_check(mirror.looks.size() == 2 and mirror.looks[mirror.you] == none and mirror.looks.values().has(look),
				"look: the other phone has everyone's look, and none for the bot")


func _test_net_room_rules() -> void:
	var room := NetRoom.new("ABCDE", 11)
	room.arena_id = "ice_temple"
	_check(room.add_member(10, "ANA", "rammer") and room.add_member(20, "BEN", "boom"), "net room: two players join")
	_check(room.host_peer == 10, "net room: first to join is the host")
	_check(not room.add_member(10, "ANA", "rammer"), "net room: the same phone cannot join twice")
	room.take_outbox()
	_check(room.start(2) and room.world.bodies.size() == 4, "net room: starts with 2 players + 2 bots")
	var starts: Dictionary = {}
	for item: Array in room.take_outbox():
		if int(item[2][0]) == NetProtocol.S_START:
			starts[int(item[0][0])] = int(item[2][1]["you"])
	_check(starts.size() == 2 and starts[10] != starts[20], "net room: each phone is told which fighter is theirs")
	_check(not room.launch(10, Vector2.RIGHT, 1.0), "net room: no launches during the countdown")
	for _i: int in 200:
		room.step(1.0 / 60.0)
	var ana: SimBody = room.world.get_body(starts[10])
	_check(not room.launch(99, Vector2.RIGHT, 1.0), "net room: phones not in the room cannot launch")
	_check(not room.launch(10, "left", 1.0) and not room.launch(10, Vector2.RIGHT, NAN) and not room.launch(10, Vector2.ZERO, 1.0),
		"net room: malformed launches are refused")
	_check(room.launch(10, Vector2(5, 0), 7.0) and ana.speed() <= room.world.launch_speed(ana, 1.0) + 1.0,
		"net room: power is capped at full")
	_check(not room.launch(10, Vector2.LEFT, 1.0), "net room: no second launch while moving")
	room.remove_member(20)
	var ben: SimBody = room.world.get_body(starts[20])
	_check(ben.is_bot and room.state == NetRoom.State.PLAYING, "net room: a player who drops is replaced by a bot")
	var join_late := room.add_member(30, "CAL", "tide")
	_check(not join_late, "net room: nobody joins a match in progress")


## One of each hero, first to lock in gets it (D-086).
func _test_hero_draft() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	var some: int = HeroDraft.mask(["rammer", "robo", "volt"])
	_check(HeroDraft.has_hero(some, "volt") and not HeroDraft.has_hero(some, "boom") and not HeroDraft.has_hero(some, "nobody"), "picks: heroes fit in one number")
	for bad: Variant in [null, "x", 0]:
		_check(HeroDraft.clean_mask(bad) == HeroDraft.mask(EconomyCatalog.STARTERS), "picks: '%s' as heroes means the starters" % str(bad))
	var d := HeroDraft.new(rng)
	d.add_player(1, "ANA", {}, "rammer", some)
	d.add_player(2, "BEN", {}, "rammer", -1)
	_check(d.seats[0]["hero"] == "rammer" and d.seats[1]["hero"] == "rammer", "picks: both may look at the same hero")
	_check(not d.pick(1, "boom", true) and not d.pick(1, "nobody", true) and not d.pick(9, "robo", true), "picks: only heroes you have, only for your own seat")
	_check(d.pick(2, "rammer", true) and d.seats[0]["hero"] == "", "picks: locking in takes it from the other")
	_check(not d.pick(1, "rammer", true) and not d.pick(1, "rammer", false), "picks: a taken hero can't be had")
	_check(not d.pick(2, "robo", true) and d.seats[1]["hero"] == "rammer", "picks: locked in is final")
	d.step(1.0)
	_check(not d.ready, "picks: waits for the last player")
	_check(d.pick(1, "robo", false, "skin_robo_lime") and d.seats[0]["look"]["skin"] == "skin_robo_lime", "picks: a hero comes in its skin")
	_check(d.pick(1, "volt", false, "skin_robo_lime") and d.seats[0]["look"]["skin"] == "", "picks: but never in another hero's")
	d.step(NetProtocol.PICK_TIME)
	_check(d.ready and d.seats[0]["hero"] == "volt" and d.seats[0]["locked"], "picks: when time is up you get the hero you were looking at")
	_check(not d.is_over(), "picks: then everyone sees the line-up")
	d.step(NetProtocol.READY_TIME + 0.1)
	_check(d.is_over(), "picks: and the match begins")


## Eight people with the same four heroes, and one of them among bots.
func _test_hero_draft_full() -> void:
	var all_ok: bool = true
	var kept: bool = true
	var quick: bool = true
	for seed_value: int in 60:
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value + 1
		var starters: int = HeroDraft.mask(EconomyCatalog.STARTERS)
		var people: int = 8 if seed_value % 2 == 0 else 1
		var d := HeroDraft.new(rng)
		for i: int in people:
			d.add_player(i + 1, "P", {}, "rammer", starters)
		for i: int in 8 - people:
			d.add_bot()
		if people == 1:
			for i: int in 60 * 12:  # bots pick while the player thinks
				d.step(1.0 / 60.0)
			for id: String in EconomyCatalog.STARTERS:
				kept = kept and not d.taken().has(id)
			d.pick(1, "robo", true)
			var waited: float = 0.0
			while not d.ready:
				d.step(1.0 / 60.0)
				waited += 1.0 / 60.0
			quick = quick and waited < 3.0
		else:
			d.lock_everyone()
			for s: Dictionary in d.seats.slice(4):
				all_ok = all_ok and EconomyCatalog.rarity(s["hero"]) == "COMMON"
		var seen: Dictionary = {}
		for id: String in d.taken():
			seen[id] = true
		all_ok = all_ok and seen.size() == 8 and d.ready
	_check(all_ok, "picks: 8 new players always get 8 different heroes, borrowed Common ones if theirs are gone")
	_check(kept, "picks: bots never take a hero a new player may need")
	_check(quick, "picks: bots hurry once every player has locked in")
	_check(HeroDraft.choices(-1, []).size() == CharacterRoster.count(), "picks: an unknown collection can use everyone")


## The picks as part of an online room: messages, leaving, and losing connection.
func _test_net_picks() -> void:
	var room := NetRoom.new("PICKS", 9)
	for i: int in 3:
		room.add_member(i + 1, "P%d" % (i + 1), "rammer")
	room.take_outbox()
	_check(room.begin_pick(1) and room.state == NetRoom.State.PICK and room.arena_id != "random", "net picks: the arena is drawn before the picks")
	_check(not room.add_member(7, "LATE", "boom") and not room.begin_pick(1), "net picks: nobody joins during the picks")
	_check(not room.pick(1, 5, true, "") and not room.pick(1, "rammer", "yes", "") and not room.pick(1, "rammer", true, null), "net picks: malformed picks are refused")
	_check(room.pick(2, "rammer", true, "") and not room.pick(1, "rammer", true, ""), "net picks: the first to ask gets the hero")
	room.take_outbox()
	for i: int in 12:
		room.step(1.0 / 60.0)
	var infos: Array = room.take_outbox().filter(func(o: Array) -> bool: return int(o[2][0]) == NetProtocol.S_LOBBY)
	var last: Dictionary = infos[-1][2][1] if not infos.is_empty() else {}
	_check(infos.size() == 3 and last["phase"] == "pick" and last["players"].size() == 4 and last["players"][1]["locked"]
		and last["players"][0]["character"] == "" and last["time"] > 0.0, "net picks: every phone hears about it once")
	_check(room.drop_member(1) and room.rejoin(1, 11) and room.pick(11, "volt", true, ""), "net picks: a phone that drops out gets its seat back")
	room.remove_member(3)
	_check(room.draft.seats.size() == 4 and room.draft.seats[2]["bot"], "net picks: a bot takes the seat of someone who leaves")
	room.drop_member(2)
	var steps: int = 0
	while room.state == NetRoom.State.PICK and steps < 60 * 30:
		room.step(1.0 / 60.0)
		steps += 1
	var heroes: Dictionary = {}
	for b: SimBody in room.world.bodies:
		heroes[b.character_id] = true
	_check(room.state == NetRoom.State.PLAYING and heroes.size() == 4 and room.world.bodies[0].character_id == "volt" and room.world.bodies[1].character_id == "rammer",
		"net picks: the match has the heroes that were picked, all different")
	_check(steps < 60 * 10, "net picks: locking in early starts the match early (%.1f s)" % (steps / 60.0))
	_check(room.world.bodies[1].is_bot and room.rejoin(2, 12) and not room.world.bodies[1].is_bot, "net picks: someone lost before the start can still come back to the match")


## The phone's mirror, fed only the packets the server sends, ends up with the
## same result, KOs, stats and floor paint as the server.
func _test_net_mirror_matches_server(mode: int) -> void:
	var label: String = "capture" if mode == NetProtocol.MODE_CAPTURE else "elimination"
	var room := NetRoom.new("MIRRR", 21)
	room.mode = mode
	room.arena_id = "stone_ruins"
	room.add_member(1, "ANA", "rammer")
	room.start(3)
	var mirror: NetMirror = null
	var outs: Array[int] = [0, 0]  # [phone, server] (lambdas capture arrays by reference)
	room.world.eliminated.connect(func(_b: SimBody, _by: SimBody) -> void: outs[1] += 1)
	var steps: int = 0
	while room.state == NetRoom.State.PLAYING and steps < 60 * 240:
		room.step(1.0 / 60.0)
		steps += 1
		for item: Array in room.take_outbox():
			var msg: Array = item[2]
			match int(msg[0]):
				NetProtocol.S_START:
					mirror = NetMirror.new(msg[1])
					mirror.world.eliminated.connect(func(_b: SimBody, _by: SimBody) -> void: outs[0] += 1)
				NetProtocol.S_SNAPSHOT:
					if steps % 7 != 0:  # drop some snapshots, as UDP can
						mirror.on_snapshot(msg)
				NetProtocol.S_EVENTS:
					mirror.on_events(msg)
				NetProtocol.S_OVER:
					mirror.on_over(msg)
		if mirror != null:
			mirror.update(1.0 / 60.0)
	for _i: int in 30:
		mirror.update(1.0 / 60.0)
	var sw: SimWorld = room.world
	var mw: SimWorld = mirror.world
	_check(sw.finished and mirror.over and mw.finished, "net mirror (%s): server and phone both finish" % label)
	_check((sw.winner == null and mw.winner == null) or (sw.winner != null and mw.winner != null and sw.winner.id == mw.winner.id),
		"net mirror (%s): same winner on the phone" % label)
	_check((outs[1] > 0 or mode == NetProtocol.MODE_CAPTURE) and outs[0] == outs[1], "net mirror (%s): every KO is replayed on the phone (%d/%d)" % [label, outs[0], outs[1]])
	var same: bool = true
	for b: SimBody in sw.bodies:
		var m: SimBody = mw.get_body(b.id)
		if m.placement != b.placement or m.alive != b.alive or not is_equal_approx(m.damage_dealt, b.damage_dealt) \
				or m.eliminations != b.eliminations or m.position.distance_to(b.position) > 1.0:
			same = false
	_check(same, "net mirror (%s): placements, stats and final positions match" % label)
	if mode == NetProtocol.MODE_CAPTURE:
		_check(mw.paint != null and mw.paint.owners == sw.paint.owners, "net mirror (capture): floor paint matches cell for cell")


## Round 2 art (D-039): every border, rarity card, results piece, UI piece and
func _test_round2_art_complete() -> void:
	for key: String in ["classic", "steel", "ice", "lava", "neon", "gold", "crimson", "ricochet",
			"last_one", "collector", "mastery"]:
		_check(ResourceLoader.exists("res://assets/ui/borders/border_%s.png" % key), "border art %s exists" % key)
	for id: String in CharacterRoster.ids():
		var rarity: String = EconomyCatalog.rarity(id).to_lower()
		_check(ResourceLoader.exists("res://assets/ui/cards/card_%s.png" % rarity), "%s has a %s card frame" % [id, rarity])
	for name: String in ["podium_1", "podium_2", "podium_3", "medal_1", "medal_2", "medal_3",
			"banner_victory", "banner_defeat", "tag_mvp"]:
		_check(ResourceLoader.exists("res://assets/ui/results/%s.png" % name), "results art %s exists" % name)
	for name: String in ["button_dark", "button_green", "badge_pill", "window_frame", "hud_card",
			"ability_ring", "healthbar_frame"]:
		_check(ResourceLoader.exists("res://assets/ui/%s.png" % name), "UI art %s exists" % name)


func _test_emote_art_complete() -> void:
	for id: String in CharacterRoster.ids():
		_check(ResourceLoader.exists("res://assets/emotes/%s.webp" % id), "%s has an emote sheet" % id)
	for name: String in ["coach", "splash"]:
		_check(ResourceLoader.exists("res://assets/ui/%s.png" % name), "UI art %s exists" % name)
	_check(ResourceLoader.exists("res://assets/ui/key_art.jpg"), "loading screen art exists")


func _emote_world() -> SimWorld:
	var world := SimWorld.new(ArenaLayout.arena_03(), SimTuning.new())
	world.add_body("dash", false, "ANA", 0)
	world.add_body("boom", true, "BOT", 1)
	return world


func _test_emote_rules() -> void:
	_check(Emotes.is_valid(Emotes.SALUTE) and not Emotes.is_valid(Emotes.COUNT) and not Emotes.is_valid(-1) and not Emotes.is_valid("0"),
		"emotes: only the six faces are valid")
	_check(Emotes.region(Vector2(768, 512), Emotes.THUMBS_UP) == Rect2(256, 256, 256, 256), "emotes: thumbs up is bottom middle of the sheet")
	var world: SimWorld = _emote_world()
	var bank := EmoteBank.new(world, 3)
	var seen: Array[int] = [0, 0]  # [player, bot]
	bank.emoted.connect(func(b: SimBody, _index: int) -> void: seen[1 if b.is_bot else 0] += 1)
	var ana: SimBody = world.bodies[0]
	_check(bank.request(ana, Emotes.LAUGH) and seen[0] == 1, "emotes: a player can emote")
	_check(not bank.request(ana, Emotes.LAUGH), "emotes: no spamming, there is a short wait")
	for _round: int in 12:
		for _i: int in int(EmoteBank.BOT_COOLDOWN * 60.0) + 10:
			bank.update(1.0 / 60.0)
		bank.request(ana, Emotes.LAUGH)
	_check(seen[0] == 13, "emotes: ready again after the wait")
	_check(seen[1] >= 4 and seen[1] <= 12, "emotes: bots answer most of the time (%d of 12)" % seen[1])
	ana.alive = false
	bank.update(10.0)
	_check(not bank.request(ana, Emotes.CRY), "emotes: knocked out fighters cannot emote")


func _stance_ok(s: Vector4) -> bool:
	return s.x > 0.3 and s.x < 0.7 and s.y >= 0.0 and s.y <= s.z + 0.02 and s.z < 0.35 and s.w > 0.8 and s.w <= 1.0


## Without its own picture a skin shows its standing pose, so this is not a crash,
## but every skin so far has one.
func _test_winner_poses() -> void:
	for skin: String in SkinCatalog.available():
		var hero: String = SkinCatalog.entry(skin)["hero"]
		_check(ResourceLoader.exists(SkinCatalog.art_path(skin, "win")), "%s has a winner pose" % skin)
		_check(_stance_ok(CharacterRoster.winner_stance(hero, skin)), "%s stands on the podium" % skin)


func _test_token_faces() -> void:
	for id: String in CharacterRoster.ids():
		var anchor: Vector2 = CharacterRoster.POSE_ANCHORS.get(id, Vector2.ZERO)
		_check(anchor.x > 0.3 and anchor.x < 0.7 and anchor.y > 0.85 and anchor.y <= 1.0, "%s has a podium anchor" % id)
		_check(CharacterRoster.WINNER_STANCES.has(id) and ResourceLoader.exists("res://assets/poses/win/%s.webp" % id), "%s has a winner pose" % id)
		_check(_stance_ok(CharacterRoster.winner_stance(id)), "%s's winner pose has a sensible stance" % id)
		var strip: Texture2D = load("res://assets/token_faces/%s.webp" % id)
		_check(strip != null and strip.get_width() == strip.get_height() * TokenFace.COUNT, "%s has all six token faces" % id)
	var f := TokenFace.new()
	_check(f.current(1.0, false) == TokenFace.NORMAL, "faces: calm token shows its painted face")
	_check(f.current(1.0, true) == TokenFace.LAUNCH, "faces: determined while aiming")
	_check(f.current(0.2, false) == TokenFace.LOW, "faces: worried on low health")
	f.on_launched()
	_check(f.current(0.2, false) == TokenFace.LAUNCH, "faces: launching beats low health")
	f.on_hit(12.0, 4.0)
	f.on_damage(4.0)  # the health bar drops for the same hit
	_check(f.current(1.0, false) == TokenFace.HIT, "faces: laughs after winning a hit")
	f.on_hit(4.0, 12.0)
	_check(f.current(1.0, false) == TokenFace.HURT, "faces: shocked after losing a hit")
	f.update(TokenFace.HURT_TIME + 0.01)
	_check(f.current(1.0, false) == TokenFace.NORMAL, "faces: back to normal afterwards")
	f.on_damage(0.2)
	_check(f.current(1.0, false) == TokenFace.NORMAL, "faces: poison ticks do not flicker")
	f.on_damage(8.0)
	_check(f.current(1.0, false) == TokenFace.HURT, "faces: ability damage counts as being hit")
	f.on_eliminated()
	f.on_won()
	_check(f.current(0.0, false) == TokenFace.KO, "faces: knocked out stays dizzy")


func _test_net_emotes() -> void:
	var room := NetRoom.new("EMOTE", 5)
	room.add_member(1, "ANA", "rammer")
	_check(not room.emote(1, Emotes.LAUGH), "net emotes: refused before the match")
	room.start(1)
	var mirror: NetMirror = null
	var got: Array = []
	var sent: bool = false
	for _i: int in 300:
		room.step(1.0 / 60.0)
		if mirror != null and not sent:
			sent = true
			_check(not room.emote(99, Emotes.LAUGH) and not room.emote(1, 77) and not room.emote(1, "hi"),
				"net emotes: strangers and bad numbers are refused")
			_check(room.emote(1, Emotes.SALUTE), "net emotes: a player in the room can emote")
			_check(not room.emote(1, Emotes.SALUTE), "net emotes: the server enforces the wait")
		for item: Array in room.take_outbox():
			var msg: Array = item[2]
			match int(msg[0]):
				NetProtocol.S_START:
					mirror = NetMirror.new(msg[1])
					mirror.emoted.connect(func(b: SimBody, index: int) -> void: got.append([b.is_bot, index]))
				NetProtocol.S_SNAPSHOT:
					mirror.on_snapshot(msg)
				NetProtocol.S_EVENTS:
					mirror.on_events(msg)
		if mirror != null:
			mirror.update(1.0 / 60.0)
	_check([false, Emotes.SALUTE] in got, "net emotes: the emote shows on the phone")


func _test_shop_fighter_of_the_day() -> void:
	var p := PlayerProgress.create()
	var picks: Dictionary = {}
	for day: int in range(1, 29):
		var id: String = EconomyCatalog.featured("2026-12-%02d" % day, p.is_owned)
		picks[id] = true
		if p.is_owned(id) or EconomyCatalog.price(id) <= 0:
			_check(false, "fighter of the day can be bought (%s)" % id)
	_check(picks.size() > 5, "fighter of the day changes (%d different in 28 days)" % picks.size())
	p.refresh("2026-12-01")
	var deal: String = p.hero_of_day
	var cost: int = p.hero_price(deal)
	_check(p.is_deal(deal) and cost * 10 == EconomyCatalog.price(deal) * 9, "hero of the day is 10% off")
	var other: String = "volt" if deal != "volt" else "fang"
	_check(p.hero_price(other) == EconomyCatalog.price(other), "other heroes keep their price")
	p.coins = cost - 1
	_check(not p.unlock(deal), "the discounted price still has to be paid")
	p.coins = cost
	_check(p.unlock(deal) and p.coins == 0, "buying the hero of the day costs the discounted price")
	p.refresh("2026-12-01")
	_check(p.hero_of_day == deal and not p.is_deal(deal), "one discount a day, also after buying it")
	p = PlayerProgress.from_dict(p.to_dict())
	p.refresh("2026-12-02")
	_check(p.hero_of_day != deal and p.is_deal(p.hero_of_day), "a new hero of the day tomorrow")
	for entry: Dictionary in EconomyCatalog.ITEMS:
		_check(EconomyCatalog.item_rarity(entry["id"]) in EconomyCatalog.RARITIES, "%s has a rarity" % entry["id"])
	_check(EconomyCatalog.featured("2026-12-01", func(_id: String) -> bool: return true) == "", "no fighter of the day once everything is owned")


# --- Real servers (D-043): packed zones, encryption rules, rejoin, instant launches ------

func _test_net_zones() -> void:
	var w := _world(2)
	w.abilities._add_zone("swarm", Vector2(300, 400), 60.0, 5.0, w.bodies[1])["target"] = 0
	w.abilities._add_zone("current", Vector2(500, 600), 40.0, 2.0, w.bodies[0])["dir"] = Vector2.UP
	_check(NetProtocol.unpack_zones(NetProtocol.pack_zones(w.abilities.zones)) == w.abilities.zones, "net: ability zones survive packing")


func _test_net_security_rules() -> void:
	for a: String in ["127.0.0.1", "192.168.1.20", "10.0.0.4", "172.20.1.1", "localhost"]:
		_check(NetSecurity.is_local(a), "net security: %s is a local address" % a)
	for a: String in ["8.8.8.8", "172.32.0.1", "192.169.1.1", "play.example.com", "10.evil.com", "127.0.0.1.evil.com"]:
		_check(not NetSecurity.is_local(a) and not NetSecurity.client_options(a).is_unsafe_client(),
			"net security: %s must prove who it is" % a)
	_check(NetSecurity.make_token().length() == 32 and NetSecurity.make_token() != NetSecurity.make_token(), "net security: tickets are long and random")


## A phone and a server with `delay` ticks each way between them (120 ms round
## trip at 4). Player 1 against bots that `still` keeps from acting.
class LagLink:
	var room: NetRoom
	var mirror: NetMirror
	var delay: int
	var tick: int = 0
	var connected: bool = true
	var to_phone: Array = []
	var to_server: Array = []

	func _init(p_room: NetRoom, p_delay: int) -> void:
		room = p_room
		delay = p_delay

	func step() -> void:
		tick += 1
		while not to_server.is_empty() and int(to_server[0][0]) <= tick:
			var cmd: Array = to_server.pop_front()[1]
			if not room.launch(1, cmd[0], cmd[1]):
				to_phone.append([tick + delay, [NetProtocol.S_REFUSED, cmd[2]]])
		room.step(1.0 / 60.0)
		for item: Array in room.take_outbox():
			if connected:
				to_phone.append([tick + delay, item[2]])
		while not to_phone.is_empty() and int(to_phone[0][0]) <= tick:
			var msg: Array = to_phone.pop_front()[1]
			match int(msg[0]):
				NetProtocol.S_START:
					mirror = NetMirror.new(msg[1])
				NetProtocol.S_SNAPSHOT:
					mirror.on_snapshot(msg)
				NetProtocol.S_EVENTS:
					mirror.on_events(msg)
				NetProtocol.S_OVER:
					mirror.on_over(msg)
				NetProtocol.S_REFUSED:
					mirror.on_refused(msg)
		if mirror != null:
			mirror.update(1.0 / 60.0)

	func launch(dir: Vector2, power: float) -> void:
		to_server.append([tick + delay, [dir, power, mirror.predict_launch(dir, power, 2.0 * delay / 60.0)]])


func _lag_link(spots: Array[Vector2], delay: int = 4, still: bool = true, arena: String = "stone_ruins") -> LagLink:
	var room := NetRoom.new("LAGGY", 77)
	room.arena_id = arena
	room.add_member(1, "ANA", "rammer")
	room.start(maxi(1, spots.size() - 1))
	if still:
		room._bots.clear()
	for i: int in spots.size():
		room.world.bodies[i].position = spots[i]
	var link := LagLink.new(room, delay)
	for _i: int in 240:
		link.step()
	return link


func _test_predicted_wall_flight() -> void:
	var link: LagLink = _lag_link([Vector2(300, 860), Vector2(1600, 250)])
	var me: SimBody = link.mirror.player()
	var walls: Array[int] = [0, 0]  # [phone, server]
	var launches: Array[int] = [0]
	link.mirror.world.wall_hit.connect(func(_b: SimBody, _p: Vector2, _n: Vector2, _s: float, _u: bool) -> void: walls[0] += 1)
	link.room.world.wall_hit.connect(func(_b: SimBody, _p: Vector2, _n: Vector2, _s: float, _u: bool) -> void: walls[1] += 1)
	link.mirror.world.launched.connect(func(_b: SimBody) -> void: launches[0] += 1)
	var from: Vector2 = me.position
	link.launch(Vector2.DOWN.rotated(0.35), 1.0)
	link.step()
	link.step()
	_check(me.position.distance_to(from) > 25.0 and link.room.world.bodies[0].at_rest,
		"net launch: you move at once (%.0f px in 2 ticks) before the server has even heard" % me.position.distance_to(from))
	var biggest: float = 0.0
	var last: Vector2 = me.position
	for _i: int in 420:
		link.step()
		biggest = maxf(biggest, me.position.distance_to(last))
		last = me.position
	_check(biggest <= 60.0, "net launch: no jumps on the way (biggest step %.0f px)" % biggest)
	_check(walls[1] > 0 and walls[0] == walls[1], "net launch: each wall hit shows exactly once (%d/%d)" % [walls[0], walls[1]])
	_check(launches[0] == 1, "net launch: the launch shows exactly once")
	_check(me.at_rest and me.position.distance_to(link.room.world.bodies[0].position) < 1.0, "net launch: you stop where the server says")


func _test_predicted_hit_waits() -> void:
	var link: LagLink = _lag_link([Vector2(400, 860), Vector2(800, 860)])
	var me: SimBody = link.mirror.player()
	var foe: SimBody = link.mirror.world.bodies[1]
	var hits: Array[float] = []
	link.mirror.world.impact.connect(func(a: SimBody, b: SimBody, _p: Vector2, _s: float, _da: float, _db: float) -> void:
		hits.append(a.position.distance_to(b.position)))
	var deepest: float = INF
	link.launch(Vector2.RIGHT, 1.0)
	for _i: int in 300:
		link.step()
		if hits.is_empty():
			deepest = minf(deepest, me.position.distance_to(foe.position))
	_check(hits.size() >= 1 and hits[0] < 150.0, "net launch: a hit lands with both fighters touching (%.0f px apart)" % (hits[0] if not hits.is_empty() else -1.0))
	_check(deepest >= 70.0, "net launch: you never slide through someone while waiting for the server (closest %.0f px)" % deepest)
	_check(me.position.distance_to(link.room.world.bodies[0].position) < 1.0 and is_equal_approx(foe.health, link.room.world.bodies[1].health),
		"net launch: after a hit the phone ends exactly where the server does")


func _test_predicted_launch_refused() -> void:
	var link: LagLink = _lag_link([Vector2(400, 860), Vector2(1600, 250)], 6)
	var me: SimBody = link.mirror.player()
	# Knocked away on the server an instant before the launch gets there
	link.room.world.bodies[0].velocity = Vector2(0, -700)
	link.room.world.bodies[0].at_rest = false
	link.launch(Vector2.RIGHT, 1.0)
	for _i: int in 300:
		link.step()
	_check(me.position.distance_to(link.room.world.bodies[0].position) < 1.0 and me.at_rest and link.room.world.bodies[0].launches == 0,
		"net launch: a refused launch slides back to the server's position")


## A whole match with delay: the player launches whenever it can. The phone must
## agree with the server at the end and never show a second launch as possible too early.
func _test_predicted_match_stays_true() -> void:
	var link: LagLink = _lag_link([Vector2(400, 860), Vector2(1600, 250), Vector2(1000, 860)], 5, false)
	var me: SimBody = link.mirror.player()
	var sent: int = 0
	var worst: float = 0.0
	var last: Vector2 = me.position
	for _i: int in 60 * 90:
		if link.mirror.over:
			break
		if link.mirror.world.can_launch(me):
			var foe: SimBody = link.mirror.world.bodies[1] if link.mirror.world.bodies[1].alive else link.mirror.world.bodies[2]
			link.launch(foe.position - me.position, 0.9)
			sent += 1
		link.step()
		worst = maxf(worst, me.position.distance_to(last))
		last = me.position
	var srv: SimBody = link.room.world.bodies[0]
	_check(link.mirror.over and sent > 3, "net launch: a full laggy match finishes (%d launches)" % sent)
	_check(me.launches == srv.launches and me.position.distance_to(srv.position) < 1.0 and me.placement == srv.placement,
		"net launch: phone and server agree after a full match")
	_check(worst < 170.0, "net launch: no big jumps in a full match (biggest step %.0f px)" % worst)


## Your own launch through each pad: shown at once, once, and true at the end.
func _test_predicted_traps() -> void:
	for arena: String in ["sunken_ruins", "lava_forge", "stone_ruins"]:
		var pad: Vector2 = ArenaLayout.TRAPS[arena]["at"][0] * 1.2
		var link: LagLink = _lag_link([pad - Vector2(150, 0), Vector2(1500, 900)], 5, true, arena)
		var me: SimBody = link.mirror.player()
		link.room.world.bodies[0].health = 50.0  # a healing spring only works on the hurt
		for _i: int in 20:
			link.step()
		var used: Array[int] = [0, 0, -1, -1]  # uses and first tick: [phone, server, phone, server]
		for side: int in 2:
			var w: SimWorld = link.mirror.world if side == 0 else link.room.world
			w.trap_used.connect(func(_k: String, _i: int, _b: SimBody, _p: Vector2) -> void:
				used[side] += 1
				if used[side + 2] < 0:
					used[side + 2] = link.tick)
		link.launch(Vector2.RIGHT, 0.9)
		var jumps: Array[int] = []
		var last: Vector2 = me.position
		for _i: int in 420:
			link.step()
			if me.position.distance_to(last) > 400.0:
				jumps.append(link.tick)
			last = me.position
		_check(used[1] >= 1 and used[0] == used[1], "net traps (%s): each trap use shows exactly once (%d/%d)" % [arena, used[0], used[1]])
		_check(used[2] <= used[3] + 1, "net traps (%s): your own trap shows without waiting for the server" % arena)
		_check(me.position.distance_to(link.room.world.bodies[0].position) < 1.0, "net traps (%s): you stop where the server says" % arena)
		if arena == "sunken_ruins":
			_check(jumps.size() == 1, "net traps: one clean trip through the vortex, no flicker %s" % [jumps])


## Your own launch through a crate online: breaks at once, once, and stays broken.
func _test_predicted_smash() -> void:
	var crate: Vector2 = ArenaLayout.BREAKABLES["stone_ruins"]["at"][0] * 1.2
	var link: LagLink = _lag_link([crate - Vector2(0, 170), Vector2(1500, 900)], 5, true, "stone_ruins")
	for _i: int in 20:
		link.step()
	var phone: SimWorld = link.mirror.world
	var server: SimWorld = link.room.world
	var used: Array[int] = [0, 0, -1, -1]
	for side: int in 2:
		var w: SimWorld = phone if side == 0 else server
		w.trap_used.connect(func(kind: String, index: int, _b: SimBody, _p: Vector2) -> void:
			if kind == SimTraps.SMASH and index == 2:
				used[side] += 1
				used[side + 2] = link.tick)
	link.launch(Vector2.DOWN, 1.0)
	var flicker: bool = false
	for _i: int in 420:
		link.step()
		flicker = flicker or (used[0] > 0 and not phone.traps.is_broken(2))
	_check(used[0] == 1 and used[1] == 1, "net crates: a smash shows exactly once (%d/%d)" % [used[0], used[1]])
	_check(used[2] <= used[3] + 1, "net crates: your own smash shows without waiting for the server")
	_check(not flicker, "net crates: a broken crate never pops back")
	_check(link.mirror.player().position.distance_to(server.bodies[0].position) < 1.0, "net crates: you stop where the server says")


func _test_net_rejoin(mode: int) -> void:
	var label: String = "capture" if mode == NetProtocol.MODE_CAPTURE else "elimination"
	var room := NetRoom.new("AGAIN", 31)
	room.mode = mode
	room.arena_id = "stone_ruins"
	room.add_member(1, "ANA", "rammer")
	room.add_member(2, "BEN", "boom")
	_check(not room.rejoin(1, 9), "net rejoin (%s): nothing to come back to before the start" % label)
	room.start(2)
	for _i: int in 600:
		room.step(1.0 / 60.0)
	_check(room.drop_member(1) and room.world.bodies[0].is_bot and not 1 in Array(room.peers()), "net rejoin (%s): a bot covers a lost phone" % label)
	for _i: int in 300:
		room.step(1.0 / 60.0)
	room.take_outbox()
	_check(room.state == NetRoom.State.PLAYING and not room.rejoin(77, 9), "net rejoin (%s): a stranger gets no seat" % label)
	_check(room.rejoin(1, 9) and not room.world.bodies[0].is_bot, "net rejoin (%s): the phone gets its fighter back" % label)
	var mirror: NetMirror = null
	var steps: int = 0
	while (mirror == null or not mirror.over) and steps < 60 * 240:
		steps += 1
		for item: Array in room.take_outbox():
			var to: PackedInt32Array = item[0]
			if not to.is_empty() and not 9 in Array(to):
				continue
			var msg: Array = NetProtocol.decode(NetProtocol.encode(item[2]))
			match int(msg[0]):
				NetProtocol.S_START:
					mirror = NetMirror.new(msg[1])
					_check(mirror.you == 0 and mirror.world.running and mirror.player().position.distance_to(room.world.bodies[0].position) < 1.0,
						"net rejoin (%s): the phone starts from the match as it is now" % label)
				NetProtocol.S_SNAPSHOT:
					mirror.on_snapshot(msg)
				NetProtocol.S_EVENTS:
					mirror.on_events(msg)
				NetProtocol.S_OVER:
					mirror.on_over(msg)
		mirror.update(1.0 / 60.0)
		room.step(1.0 / 60.0)
	var same: bool = mirror.over
	for b: SimBody in room.world.bodies:
		var m: SimBody = mirror.world.get_body(b.id)
		same = same and m.placement == b.placement and is_equal_approx(m.damage_dealt, b.damage_dealt)
	_check(same, "net rejoin (%s): same result on phone and server" % label)
	if mode == NetProtocol.MODE_CAPTURE:
		_check(mirror.world.paint.owners == room.world.paint.owners, "net rejoin (capture): the floor paint is complete")


func _test_net_abandoned_room() -> void:
	var room := NetRoom.new("EMPTY", 8)
	room.add_member(1, "ANA", "rammer")
	room.start(1)
	room._bots.clear()  # so the match can't end by itself
	room.world.tuning.idle_limit = 0.0
	room.drop_member(1)
	room._bots.clear()
	for _i: int in int(NetProtocol.ABANDONED_AFTER * 60.0) - 60:
		room.step(1.0 / 60.0)
	_check(room.state == NetRoom.State.PLAYING, "net rejoin: an empty match waits a while")
	for _i: int in 120:
		room.step(1.0 / 60.0)
	_check(room.state == NetRoom.State.CLOSED, "net rejoin: then it closes")


# --- Steady power and idling (D-046) ---------------------------------------

func _lone_world() -> SimWorld:
	var w := SimWorld.new(ArenaLayout.arena_07(), SimTuning.new())
	w.add_body("rammer", false, "A", 0)
	w.add_body("rammer", false, "B", 1)
	w.running = true
	w.bodies[0].position = Vector2(300, 860)
	w.bodies[1].position = Vector2(1500, 860)
	return w


func _run_until_rest(w: SimWorld, body: SimBody) -> float:
	var t: float = 0.0
	while not body.at_rest and t < 10.0:
		w.step(1.0 / 60.0)
		t += 1.0 / 60.0
	return t


func _test_steady_power() -> void:
	var w: SimWorld = _lone_world()
	var a: SimBody = w.bodies[0]
	_check(is_equal_approx(w.steady_damage(a), 1.0), "steady: the first launch hits at full strength")
	w.launch(a.id, Vector2.LEFT, 0.2)
	_check(a.steady == 0.0, "steady: launching spends it")
	_run_until_rest(w, a)
	_check(w.steady_damage(a) < 0.3, "steady: launching the moment you stop hits weakly")
	for _i: int in 70:
		w.step(1.0 / 60.0)
	_check(a.steady == 1.0, "steady: a second at rest brings it back")
	var dealt: Array[float] = []
	for settled: float in [0.0, 1.0]:
		var w2: SimWorld = _lone_world()
		w2.bodies[0].steady = settled
		w2.launch(0, Vector2.RIGHT, 1.0)
		for _i: int in 180:
			w2.step(1.0 / 60.0)
		dealt.append(w2.bodies[0].damage_dealt)
	_check(dealt[0] > 0.0 and dealt[0] < dealt[1] * 0.5, "steady: a rushed launch does far less damage (%.1f vs %.1f)" % dealt)
	w = _lone_world()
	w.tuning.steady_power = false
	w.bodies[0].steady = 0.0
	_check(is_equal_approx(w.steady_damage(w.bodies[0]), 1.0), "steady: can be switched off")


func _test_knock_recovery() -> void:
	var times: Array[float] = []
	for grip: float in [1.0, 2.0]:
		var w: SimWorld = _lone_world()
		w.tuning.knock_grip = grip
		var b: SimBody = w.bodies[1]
		b.steady = 0.0
		b.position.x = 700.0
		w.launch(0, Vector2.RIGHT, 0.7)
		var knocked: bool = false
		for _i: int in 90:
			w.step(1.0 / 60.0)
			if b.knocked:
				knocked = true
				break
		_check(knocked and not w.bodies[0].knocked, "knock: only the one who was hit is knocked")
		times.append(_run_until_rest(w, b))
		_check(b.steady > 0.0 and not b.knocked, "knock: you settle while sliding, and it ends when you stop")
	_check(times[1] < times[0] * 0.75, "knock: you stop sooner and can answer (%.2f s vs %.2f s)" % [times[1], times[0]])


func _test_idling() -> void:
	var w: SimWorld = _lone_world()
	var a: SimBody = w.bodies[0]
	for _i: int in int(w.tuning.idle_limit * 60.0) - 30:
		w.step(1.0 / 60.0)
	_check(a.health == a.max_health and not w.is_idling(a), "idle: taking your time is free")
	w.launch(1, Vector2.LEFT, 0.1)
	for _i: int in 90:
		w.step(1.0 / 60.0)
	_check(w.is_idling(a) and a.health < a.max_health, "idle: sitting still too long costs health")
	_check(w.bodies[1].health == w.bodies[1].max_health, "idle: launching starts the clock again")


func _test_trophies_need_a_fight() -> void:
	_check(not SeasonCatalog.took_part(24, 0, 0) and SeasonCatalog.took_part(25, 0, 0) and SeasonCatalog.took_part(0, 1, 0)
		and SeasonCatalog.took_part(0, 0, 10), "Trophies: damage, a knockout or painted floor count as fighting")
	_check(SeasonCatalog.trophies_for(1, 4, 1, 200, false) == 0, "Trophies: no gain for hiding")


func _test_volt_duel() -> void:
	var w := SimWorld.new(ArenaLayout.arena_07(), SimTuning.new())
	w.add_body("volt", false, "V", 0)
	w.add_body("rammer", false, "R", 1)
	w.running = true
	w.bodies[0].position = Vector2(700, 860)
	w.bodies[1].position = Vector2(1100, 860)
	w.bodies[0].ability_wait = 0.0
	w.use_ability(0)
	w.launch(0, Vector2.RIGHT, 0.6)
	var stunned: bool = false
	for _i: int in 60:
		w.step(1.0 / 60.0)
		stunned = stunned or w.bodies[1].stun_time > 0.0
	_check(stunned, "Volt: in a duel the bolt stuns the one it hit")


func _test_twin_shrines() -> void:
	var l: ArenaLayout = ArenaLayout.by_id("twin_shrines")
	l.enable_traps()
	var w := SimWorld.new(l, SimTuning.new())
	w.add_body("rammer", false, "A", 0)
	w.add_body("rammer", false, "B", 1)
	w.running = true
	w.launch(0, Vector2.DOWN, 1.0)
	for _i: int in 60:
		w.step(1.0 / 60.0)
	_check(w.bodies[0].damage_dealt > 0.0, "Twin Shrines: the middle is open, top to bottom")


## The painted gears are floor: a token slides straight across one. The blocks at
## top and bottom centre are solid.
func _test_brassworks_floor() -> void:
	var w := SimWorld.new(ArenaLayout.by_id("brassworks"), SimTuning.new())
	var b: SimBody = w.add_body("rammer", false, "A", 0)
	w.running = true
	var hits: Array[int] = [0]
	w.wall_hit.connect(func(_b: SimBody, _p: Vector2, _n: Vector2, _s: float, _bump: bool) -> void: hits[0] += 1)
	b.position = Vector2(240, 480)
	b.velocity = Vector2.RIGHT * 2000.0
	b.at_rest = false
	while b.position.x < 1600.0 and not b.at_rest and hits[0] == 0:
		w.step(1.0 / 60.0)
	_check(hits[0] == 0 and b.position.x >= 1600.0, "Brassworks: tokens slide straight over the painted gears")
	for y: float in [200.0, 880.0]:
		hits[0] = 0
		b.position = Vector2(600, y)
		b.velocity = Vector2.RIGHT * 1500.0
		b.at_rest = false
		while b.velocity.x > 0.0 and not b.at_rest:
			w.step(1.0 / 60.0)
		_check(hits[0] == 1 and absf(b.position.x - 798.0) < 30.0, "Brassworks: the block at y %d is solid" % y)


## Rank and achievement badges, the Season 1 border and the icon layers (D-049).
func _test_round3_art_complete() -> void:
	for rank: Dictionary in SeasonCatalog.RANKS:
		_check(ResourceLoader.exists("res://assets/ui/ranks/rank_%s.png" % rank["id"]), "%s has a painted badge" % rank["name"])
	for a: Dictionary in EconomyCatalog.ACHIEVEMENTS:
		_check(ResourceLoader.exists("res://assets/ui/achievements/%s.png" % a["id"]), "achievement %s has a painted badge" % a["name"])
	for path: String in ["ui/borders/border_season_1.png", "ui/matchmaking.jpg", "icon/icon_foreground.png", "icon/icon_background.png", "icon/icon_monochrome.png"]:
		_check(ResourceLoader.exists("res://assets/" + path), "%s exists" % path)


func _test_net_starts() -> void:
	var room := NetRoom.new("START", 8)
	room.add_member(1, "ANA", "rammer")
	room.add_member(2, "BEN", "boom")
	room.start(0)
	var spots: Array[Vector2] = ArenaLayout.start_spots(2, room.world.layout.id)
	var seen: Array[Vector2] = [room.world.bodies[0].position, room.world.bodies[1].position]
	_check(spots.has(seen[0]) and spots.has(seen[1]) and seen[0] != seen[1], "net starts: two players start west and east")


func _test_start_spots(arena: String) -> void:
	for count: int in range(2, 9):
		var spots: Array[Vector2] = ArenaLayout.start_spots(count, arena)
		var ok: bool = spots.size() == count
		var shortest: float = INF
		var longest: float = 0.0
		for p: Vector2 in spots:
			var near: Array[float] = []
			for q: Vector2 in spots:
				if p != q:
					near.append(p.distance_to(q))
			near.sort()
			shortest = minf(shortest, near[0])
			longest = maxf(longest, near[0])
			ok = ok and spots.any(func(o: Vector2) -> bool: return o.distance_to(Vector2(1920.0 - p.x, p.y)) < 1.0)
		_check(ok and longest / shortest < 1.2, "%s, %d start zones: mirrored, with the nearest rival about equally far for all (%d to %d)" % [arena, count, shortest, longest])


# --- Crash reports and play counts (D-096) ------------------------------------------

func _insight_report(what: String, at: String, more: Dictionary = {}) -> Dictionary:
	return {"kind": "error", "what": what, "at": at, "where": "ShopScreen", "app": "0.1.1", "system": "Android 15", "phone": "Pixel 9"}.merged(more, true)


func _test_insight_rules() -> void:
	_check(InsightRules.scrub("Invalid access to property or key 'DANA' on a base object of type 'Dictionary'.")
		== "Invalid access to property or key '…' on a base object of type 'Dictionary'.", "insights: a name in an error message is taken out")
	_check(not "DANA" in InsightRules.scrub('Bad "DANA" in base \'Node (DANA)\'.'), "insights: also in double quotes and node names")
	var keys: Array[String] = InsightRules.keys()
	_check("tutorial_win" in keys and "tour_7" in keys and "battles_100" in keys and "back_30" in keys and "online_left" in keys, "insights: the counts we need exist")
	var clean: Dictionary = InsightRules.clean_counts({"2026-12-24": {"active": 1, "name": 1, "install": -3, "minutes": 1000000000, "solo_start": "x"}, 5: {"active": 1}, "x": 3})
	_check(clean == {"2026-12-24": {"active": 1, "minutes": InsightRules.MAX_COUNT}}, "insights: unknown and impossible counts are dropped")
	var reports: Array[Dictionary] = InsightRules.clean_reports([_insight_report("a".repeat(5000), "x", {"player": "DANA", "phone": 7}), {"kind": "hello"}, 3])
	_check(reports.size() == 1 and reports[0]["what"].length() == 200 and not reports[0].has("player") and reports[0]["phone"] == "", "insights: reports keep only known fields, cut to length")
	var one: String = InsightRules.signature(_insight_report("Oops", "res://a.gd:10 f\nres://b.gd:3 g"))
	_check(one == InsightRules.signature(_insight_report("Oops", "res://a.gd:12 f\nres://c.gd:9 h", {"app": "0.1.2", "phone": "Other"})), "insights: the same mistake in another version is the same problem")
	_check(one != InsightRules.signature(_insight_report("Oops", "res://b.gd:10 f")), "insights: another place is another problem")
	var ends: Dictionary = {"native 11": "crash", "java": "crash", "frozen": "freeze", "memory": "memory", "": "stopped"}
	for exit: String in ends:
		_check(_how_it_ended(exit, true)[0] == ends[exit], "insights: '%s' is reported as %s" % [exit, ends[exit]])
	_check(_how_it_ended("other", true).is_empty() and _how_it_ended("none", true).is_empty() and _how_it_ended("memory", false).is_empty() and _how_it_ended("", false).is_empty(),
		"insights: being closed, or cleared away in the background, is no crash")


func _how_it_ended(exit: String, front: bool) -> Array:
	return load("res://scripts/autoload/insights.gd").how_it_ended(exit, front)


func _test_insight_store() -> void:
	var store := InsightStore.new("user://test_insights_%d" % randi())
	_check(store.open(), "insights: the server can make its folders")
	var today: String = Time.get_date_string_from_unix_time(NOW)
	var message: Dictionary = {"batch": AccountProtocol.make_id(), "counts": {today: {"active": 1, "solo_start": 2}, "2031-01-01": {"active": 1}},
		"reports": [_insight_report("Signal 11", "", {"kind": "crash", "where": "battle solo ice_temple"})]}
	_check(store.add(message, NOW) and store.add(message, NOW), "insights: a message sent twice is accepted twice")
	_check(not store.add({"batch": "x", "counts": {}, "reports": []}, NOW) and not store.add({}, NOW), "insights: nonsense is refused")
	store.flush()
	var day: Dictionary = SafeFile.load_newest(store._day_path(today))
	_check(day == {"active": 1, "solo_start": 2, "crash_battle": 1}, "insights: but counted once")
	message["batch"] = AccountProtocol.make_id()
	store.add(message, NOW)
	store.flush()
	day = SafeFile.load_newest(store._day_path(today))
	_check(day["solo_start"] == 4 and day["crash_battle"] == 2, "insights: days add up")
	var problem: Dictionary = SafeFile.load_newest(store._problem_path(store._known.keys()[0]))
	_check(store._known.size() == 1 and problem["count"] == 2 and problem["phone"] == {"Pixel 9": 2}, "insights: the same crash is one problem")
	var text: String = store.report(NOW)
	_check("ended by a crash: 2 of 4 (50.0%)" in text and "2x crash: Signal 11" in text, "insights: the report says how often it crashes")
	# 10 new players yesterday, 4 of them back today, seen a day later
	store._add_up(store._day("2026-01-10"), {"install": 10})
	store._add_up(store._day("2026-01-11"), {"back_1": 4})
	store.flush()
	_check("1 day later: 4 of 10 (40.0%)" in store.report(int(Time.get_unix_time_from_datetime_string("2026-01-12T12:00:00"))), "insights: the report says who comes back")
	store.tick(NOW + 91 * 86400)
	_check(store._known.is_empty() and DirAccess.get_files_at(store.dir.path_join("problems")).is_empty(), "insights: old problems are deleted")
	for sub: String in ["days", "problems"]:
		for file: String in DirAccess.get_files_at(store.dir.path_join(sub)):
			DirAccess.remove_absolute(store.dir.path_join(sub).path_join(file))
		DirAccess.remove_absolute(store.dir.path_join(sub))
	DirAccess.remove_absolute(store.dir)


# --- Accounts (D-057) --------------------------------------------------------------

func _test_account_codes() -> void:
	var code: String = AccountProtocol.make_code()
	_check(AccountProtocol.is_code(code) and code != AccountProtocol.make_code(), "account: codes are valid and differ")
	_check(AccountProtocol.clean_code(" " + AccountProtocol.pretty_code(code).to_lower() + "\n") == code, "account: a typed code survives dashes, spaces and small letters")
	for bad: Variant in ["", "../../../../etc/passwd/xxxxxxxxxx", "A".repeat(32), 5, null, "a".repeat(31)]:
		_check(not AccountProtocol.is_hex(bad, 32), "account: %s is not an id" % str(bad))
	_check(AccountProtocol.decode_request(var_to_bytes([1, "sync"])).is_empty() and AccountProtocol.decode_reply(var_to_bytes(["saved", 3])).is_empty(), "account: malformed messages are refused")


const NOW: int = 1798027200  # 2026-12-23 12:00 UTC


func _account_ask(store: AccountStore, action: String, args: Dictionary, now: int = NOW) -> Array:
	var full: Dictionary = {"log": [], "more": false, "day": "2026-12-23", "choices": {}, "base": {}, "seal": ""}
	full.merge(args, true)
	return store.handle(action, bytes_to_var(var_to_bytes(full)), now)


## A store with one account: [store, who, first answer].
func _open_account(base: Dictionary = {}, day: String = "2026-12-23", now: int = NOW) -> Array:
	var store := AccountStore.new("user://test_rewards_%d" % randi())
	store.open()
	var who: Dictionary = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key()}
	var reply: Array = _account_ask(store, "create", who.merged({"code": AccountProtocol.make_code(), "base": base, "day": day}), now)
	return [store, who, reply[1]]


func _drop_store(store: AccountStore) -> void:
	for sub: String in ["accounts", "codes", "google"]:
		var root: String = store.dir.path_join(sub)
		for shard: String in DirAccess.get_directories_at(root):
			for file: String in DirAccess.get_files_at(root.path_join(shard)):
				DirAccess.remove_absolute(root.path_join(shard).path_join(file))
			DirAccess.remove_absolute(root.path_join(shard))
		DirAccess.remove_absolute(root)
	DirAccess.remove_absolute(store.dir.path_join("seal.key"))
	DirAccess.remove_absolute(store.dir)


func _battle(changes: Dictionary = {}) -> Dictionary:
	var s: Dictionary = {"character": "rammer", "matches": 1, "wins": 1, "placement": 1, "field": 4, "top_half": 1, "kos": 2, "damage": 180,
		"best_hit": 22, "bank_hits": 3, "bank_kos": 1, "multi_ko": 0, "triple_ko": 0, "health_ratio": 0.6, "paint_pct": 0,
		"capture": false, "difficulty": 1, "took_part": true, "ranked": false, "private": false, "real_share": 1.0}
	s.merge(changes, true)
	return s


func _test_account_google() -> void:
	var store := AccountStore.new("user://test_google_%d" % randi())
	store.open()
	var phones: Array[Dictionary] = []
	for i: int in 2:
		var a: Dictionary = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key()}
		phones.append(a)
		_account_ask(store, "create", a.merged({"code": AccountProtocol.make_code(), "choices": SaveData.choices(PlayerProgress.create(), "N%d" % i, "")}))
	var x: Dictionary = phones[0]
	var y: Dictionary = phones[1]
	var new_phone: Dictionary = {"id": "", "key": AccountProtocol.make_key()}
	_check(store.google(new_phone, "p1")[0] == "no_match", "google: an unknown player finds nothing")
	_check(store.google(x, "")[0] == "bad" and _account_ask(store, "google", x)[0] == "bad", "google: a player Google hasn't confirmed is refused")
	_check(store.google(x, "p1")[0] == "done" and store.google(x, "p1")[0] == "done", "google: linked, asked for twice")
	_check(store.google({"id": x["id"], "key": new_phone["key"]}, "p2")[0] == "signed_out", "google: linking needs the account's key")
	var found: Array = store.google(new_phone, "p1")
	_check(found[0] == "found" and found[1]["id"] == x["id"] and found[1]["save"]["name"] == "N0", "google: a new phone finds the account")
	_check(_account_ask(store, "sync", {"id": x["id"], "key": new_phone["key"]})[0] == "saved", "google: the new phone is signed in")
	_check(store.google(y, "p1")[1].get("id") == x["id"] and store._load(y["id"]).get("google", "") == "", "google: a player with another account isn't moved without asking")
	_check(store.google(x, "p2")[0] == "other_google", "google: a linked account isn't moved without asking")
	_check(store.google(y.merged({"move": true}), "p1")[0] == "done" and store.google(new_phone, "p1")[1]["id"] == y["id"], "google: moved when asked")
	_check(store.google(x, "p2")[0] == "done", "google: the account left behind can be linked again")
	_check(store.google(x.merged({"replace": true}), "p3")[0] == "done" and store.google(new_phone, "p2")[0] == "no_match", "google: the player let go of finds nothing")
	_check(not FileAccess.get_file_as_string(store._account_path(x["id"])).contains("p3"), "google: the player's id is not readable on the server")
	_account_ask(store, "new_code", x.merged({"code": AccountProtocol.make_code()}))
	_check(store.google(new_phone, "p3")[0] == "no_match", "google: a new code also lets go of Google Play")
	_account_ask(store, "delete", y)
	_check(store.google(new_phone, "p1")[0] == "no_match", "google: gone after deleting")
	var files: int = 0
	for shard: String in DirAccess.get_directories_at(store.dir.path_join("google")):
		files += DirAccess.get_files_at(store.dir.path_join("google").path_join(shard)).size()
	_check(files == 0, "google: no link is left behind")
	_account_ask(store, "delete", x)
	for shard: String in DirAccess.get_directories_at(store.dir.path_join("accounts")):
		_check(DirAccess.get_files_at(store.dir.path_join("accounts").path_join(shard)).is_empty(), "google: deleting both accounts leaves nothing")
	_drop_store(store)
	var fresh: PlayerProgress = PlayerProgress.create()
	_check(SaveData.is_untouched(SaveData.make(fresh, {}, "", "")), "google: a new phone is untouched")
	fresh.xp = 10
	_check(not SaveData.is_untouched(SaveData.make(fresh, {}, "", "")), "google: a phone that was played on isn't")


func _test_account_store() -> void:
	var dir: String = "user://test_accounts_%d" % randi()
	var store := AccountStore.new(dir)
	_check(store.open() and store.count == 0, "account: an empty store opens")
	var id: String = AccountProtocol.make_id()
	var key: String = AccountProtocol.make_key()
	var code: String = AccountProtocol.make_code()
	var first: Dictionary = {"id": id, "key": key, "code": code}
	var made: Array = _account_ask(store, "create", first)
	_check(made[0] == "saved" and made[1]["rev"] == 1, "account: created")
	_check(_account_ask(store, "create", first) == made and store.count == 1, "account: asking again after a lost reply changes nothing")
	var thief: Dictionary = first.duplicate()
	thief["key"] = AccountProtocol.make_key()
	_check(_account_ask(store, "create", thief)[0] == "taken", "account: nobody else can create the same id")
	thief["id"] = AccountProtocol.make_id()
	_check(_account_ask(store, "create", thief)[0] == "taken", "account: a code belongs to one account")

	var who: Dictionary = {"id": id, "key": key}
	var play: Array = ["2026-12-23", "match", [Ledger.pack(_battle())]]
	var a2: Array = _account_ask(store, "sync", who.merged({"log": [[1] + play]}))
	_check(a2[1]["rev"] == 2 and a2[1]["upto"] == 1 and a2[1]["save"]["progress"]["counters"]["wins"] == 1, "account: a battle is taken")
	_check(_account_ask(store, "sync", who.merged({"log": [[1] + play]})) == a2, "account: sent again after a lost reply, it counts once")
	var other: String = AccountProtocol.make_key()
	var found: Array = _account_ask(store, "recover", {"code": code, "key": other})
	_check(found[0] == "found" and found[1]["id"] == id and found[1]["save"] == a2[1]["save"], "account: the code finds the account on a new phone")
	_check(_account_ask(store, "recover", {"code": AccountProtocol.make_code(), "key": other})[0] == "no_match", "account: a wrong code finds nothing")
	var b: Dictionary = {"id": id, "key": other}
	_check(_account_ask(store, "sync", b.merged({"log": [[1] + play]}))[1]["save"]["progress"]["counters"]["wins"] == 2, "account: the new phone's battles add up with the old one's")
	_check(_account_ask(store, "sync", who.merged({"log": [[1] + play, [2] + play]}))[1]["save"]["progress"]["counters"]["wins"] == 3, "account: and the other way round")
	_check(_account_ask(store, "sync", b)[1]["rev"] == 4, "account: only asking changes nothing")
	_check(_account_ask(store, "sync", {"id": id, "key": AccountProtocol.make_key()})[0] == "signed_out", "account: a wrong key is refused")
	for bad: Dictionary in [{"id": 5, "key": key}, {"id": "../x", "key": key}, who.merged({"log": 7}), who.merged({"log": [[1, 2]]}), who.merged({"log": [[2] + play, [1] + play]}), who.merged({"choices": 7})]:
		_check(_account_ask(store, "sync", bad)[0] == "bad", "account: a malformed request is refused")

	var again := AccountStore.new(dir)
	again.open()
	_check(again.count == 1 and _account_ask(again, "sync", {"id": id, "key": key})[0] == "saved", "account: everything survives a server restart")
	var on_disk: String = FileAccess.get_file_as_string(store._account_path(id))
	_check(on_disk.contains(id) and not on_disk.contains(key) and not on_disk.contains(code), "account: keys and codes are not readable on the server")

	var fresh: String = AccountProtocol.make_code()
	_check(_account_ask(store, "new_code", who.merged({"code": fresh}))[0] == "done" and _account_ask(store, "new_code", who.merged({"code": fresh}))[0] == "done", "account: a new code, asked for twice")
	_check(_account_ask(store, "recover", {"code": code, "key": other})[0] == "no_match", "account: the old code stops working")
	_check(_account_ask(store, "sync", {"id": id, "key": other})[0] == "signed_out", "account: a new code signs out other phones")
	for i: int in AccountStore.MAX_PHONES:
		_account_ask(store, "recover", {"code": fresh, "key": AccountProtocol.make_key()})
	_check(_account_ask(store, "sync", who)[0] == "signed_out", "account: the oldest phone makes room for the sixth")
	var last: String = AccountProtocol.make_key()
	_account_ask(store, "recover", {"code": fresh, "key": last})
	_check(_account_ask(store, "delete", {"id": id, "key": last})[0] == "done" and store.count == 0, "account: deleted")
	_check(_account_ask(store, "sync", {"id": id, "key": last})[0] == "gone" and _account_ask(store, "recover", {"code": fresh, "key": last})[0] == "no_match", "account: gone after deleting")
	_check(DirAccess.get_files_at(store._account_path(id).get_base_dir()).is_empty() and DirAccess.get_files_at(store._code_path(fresh.sha256_text()).get_base_dir()).is_empty(), "account: deleting leaves no file or backup behind")
	store.max_accounts = 0
	_check(_account_ask(store, "create", first)[0] == "busy", "account: a full server says so")
	_drop_store(store)


func _test_account_save_data() -> void:
	var p := PlayerProgress.create()
	p.refresh("2026-12-22")
	p.coins = 777
	p.add_xp(5000)
	p.pass_claimed = {3: true}
	var stats: Dictionary = {"boom": {"matches": 4, "wins": 2}}
	var save: Dictionary = SaveData.make(p, stats, "ANA", "boom")
	var sent: Dictionary = bytes_to_var(var_to_bytes(save))
	var good: Dictionary = SaveData.clean(sent)
	var back := PlayerProgress.from_dict(good["progress"])
	_check(back.coins == p.coins and back.level == p.level and back.owned == p.owned and back.pass_claimed == {3: true} and back.daily == p.daily and good["stats"] == stats and good["fighter"] == "boom", "account: a save comes back the same")
	_check(SaveData.digest(sent) == SaveData.digest(save), "account: sending a save doesn't change its fingerprint")
	var path: String = "user://test_account_digest.cfg"
	SafeFile.save(path, save)
	_check(SaveData.digest(SafeFile.load_newest(path)) == SaveData.digest(save), "account: nor does saving it on the phone")
	for f: String in [path, path + ".bak"]:
		DirAccess.remove_absolute(f)
	sent["progress"].merge({"coins": "lots", "level": 99999, "trophies": -5, "owned": {"nobody": true, "boom": true}, "daily": [{"id": "gone", "progress": 0, "done": false}], "mastery": {"boom": "x"}}, true)
	sent["fighter"] = "nobody"
	good = SaveData.clean(sent)
	back = PlayerProgress.from_dict(good["progress"])
	back.refresh("2026-12-22")
	_check(back.coins == PlayerProgress.create().coins and back.level == EconomyCatalog.MAX_LEVEL and back.trophies == 0 and not back.owned.has("nobody") and back.owned.has("boom") and back.daily.size() == EconomyCatalog.DAILY_COUNT and good["fighter"] == "", "account: anything this app can't use is left out")
	_check(SaveData.clean({}).is_empty() and SaveData.clean({"format": 1, "progress": 4}).is_empty() and SaveData.is_newer_format({"format": SaveData.FORMAT + 1}), "account: a damaged or newer save is recognised")
	_check(AccountProtocol.encode([1, "sync", {"save": save}]).size() < AccountProtocol.MAX_REQUEST / 2, "account: a save fits in one message")


# --- Rewards on the server (D-091) ---------------------------------------------------

## Weeks of play on a phone without a connection: the server must end up with
## exactly the same, or players would see their numbers jump.
func _test_rewards_same_on_both() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var p: PlayerProgress = PlayerProgress.create()
	p.draw_luck(rng)
	p.set_avatar("robo")
	p.refresh("2026-12-10")
	p.coins = 9000
	p.gems = 800
	p.xp = 10
	var stats: Dictionary = {}
	var opened: Array = _open_account(SaveData.make(p, stats, "ANA", "rammer"), "2026-12-10", NOW - 13 * 86400)
	var store: AccountStore = opened[0]
	p.luck = opened[2]["save"]["progress"]["luck"]
	var ledger := Ledger.new()
	var kinds: Dictionary = {}
	for i: int in 400:
		var date: String = Time.get_date_string_from_unix_time(NOW - (13 - i / 30) * 86400)
		var todo: Array[Array] = [["match", [Ledger.pack(_battle({"placement": 1 + i % 3, "wins": int(i % 3 == 0), "kos": i % 4, "bank_kos": mini(1, i % 4), "health_ratio": 0.5 * (i % 3), "triple_ko": int(i % 4 == 3), "character": EconomyCatalog.STARTERS[i % 4], "event": i % 2 == 0, "crown": 20 * int(i % 2 == 0)}))]],
			["drop", []], ["tier", [i / 8 + 1]], ["gift", ["volt" if p.gifts_claimed == 6 else ""]], ["tumble", [i * 40, i % 2 == 0]], ["reroll", [i % 3]], ["event", [i % 5]],
			["achievement", [EconomyCatalog.ACHIEVEMENTS[i % EconomyCatalog.ACHIEVEMENTS.size()]["id"]]], ["unlock", [EconomyCatalog.PRICES.keys()[i % 20]]],
			["buy", ["title_pocket_change"]], ["pick", ["boom"]], ["skin", [SkinCatalog.available()[i % SkinCatalog.available().size()], true]], ["leave", [Ledger.pack(_battle({"placement": 4, "wins": 0}))]]]
		for t: Array in todo:
			if Ledger.apply(p, stats, t[0], t[1], date):
				kinds[t[0]] = true
				ledger.last += 1
				ledger.entries.append([ledger.last, p.day, t[0], t[1]])
	_check(kinds.size() == 13, "rewards: the test does every kind of thing (%s)" % ", ".join(kinds.keys()))
	var reply: Array = []
	while not ledger.entries.is_empty():
		var more: bool = ledger.entries.size() > RewardRules.MAX_BATCH
		reply = _account_ask(store, "sync", opened[1].merged({"log": ledger.entries.slice(0, RewardRules.MAX_BATCH), "more": more,
			"choices": {} if more else SaveData.choices(p, "ANA", "rammer")}))
		ledger.entries = ledger.entries.filter(func(e: Array) -> bool: return e[0] > reply[1]["upto"])
	p.refresh("2026-12-23")
	p.unseen = []
	p.season_report = {}
	var theirs: Dictionary = reply[1]["save"]["progress"]
	for key: String in PlayerProgress.SAVE_KEYS:
		if theirs[key] != p.get(key):
			_check(false, "rewards: %s is %s on the server and %s on the phone" % [key, theirs[key], p.get(key)])
	_check(SaveData.digest(theirs) == SaveData.digest(p.to_dict()) and reply[1]["save"]["stats"] == stats, "rewards: phone and server agree after %d things done" % ledger.last)
	_drop_store(store)
	# The odds are still the odds
	var gems: int = 0
	for n: int in 4000:
		p.drops_pending = 1
		gems += int(p.open_drop(p.drop_rng())["kind"] == "gems")
	_check(gems > 140 and gems < 265, "rewards: about 5%% of Drops give Gems (%d of 4000)" % gems)


func _test_rewards_cheats() -> void:
	var opened: Array = _open_account()
	var store: AccountStore = opened[0]
	var who: Dictionary = opened[1]
	var start: Dictionary = opened[2]["save"]["progress"]
	var log: Array = []
	for t: Array in [["debug", ["coins", 5000]], ["unlock", ["shark"]], ["buy", ["border_gold"]], ["skin", [SkinCatalog.available()[0], true]], ["skin", [SkinCatalog.available()[0], false]],
			["drop", []], ["tier", [50]], ["tier", [-1]], ["event", [0]], ["event", [99]], ["event", [-1]], ["achievement", ["a_wins"]], ["achievement", ["nothing"]], ["pick", ["boom"]], ["reroll", [99]], ["reroll", [-1]], ["online", ["x", Ledger.pack(_battle())]],
			["coins", [5]], ["match", []], ["match", [[1, 2]]], ["match", [Ledger.pack(_battle({"character": "shark"}))]], ["match", [Ledger.pack(_battle({"character": "../x"}))]], ["tumble", ["a", 1]], ["gift", [5]]]:
		log.append([log.size() + 1, "2026-12-23", t[0], t[1]])
	var fake: PlayerProgress = PlayerProgress.create()
	fake.coins = 999999
	fake.border = "border_gold"
	fake.title = "title_tycoon"
	fake.avatar = "shark"
	fake.skins = {"rammer": SkinCatalog.available()[0]}
	fake.new_looks = {"border_gold": true, 5: true}
	var choices: Dictionary = SaveData.choices(fake, "EVE", "shark")
	choices["progress"]["coins"] = 999999
	choices["progress"]["owned"] = {"shark": true}
	choices["stats"] = {"shark": {"wins": 9000}}
	var got: Dictionary = _account_ask(store, "sync", who.merged({"log": log, "choices": choices}))[1]["save"]
	var same: bool = true
	for key: String in PlayerProgress.SAVE_KEYS:
		if got["progress"][key] != start[key] and not key in ["player_name", "avatar"]:
			same = false
			print("  cheat changed ", key, " ", got["progress"][key])
	_check(same and got["stats"].is_empty() and got["progress"]["avatar"] != "shark" and got["name"] == "EVE", "cheats: asking for what isn't earned gives nothing")

	log = [[100, "2026-12-23", "match", [Ledger.pack(_battle({"field": 999, "kos": 9999, "damage": 1 << 60, "best_hit": 99999, "ranked": true, "paint_pct": 9999, "bank_kos": 500, "health_ratio": INF}))]],
		[101, "2026-12-23", "match", [Ledger.pack(_battle({"field": 999, "kos": 9999, "damage": 1 << 60, "best_hit": 99999, "ranked": true, "paint_pct": 9999, "bank_kos": 500}))]]]
	got = _account_ask(store, "sync", who.merged({"log": log}))[1]["save"]["progress"]
	_check(got["counters"]["matches"] == 1 and got["counters"]["kos"] == 7 and got["counters"]["damage"] == RewardRules.MAX_DAMAGE and got["counters"]["paint_total"] == 0, "cheats: an impossible battle is held to what is possible")
	_check(got["trophies"] == 0, "cheats: a battle on the phone never gives Trophies")
	for round_no: int in 5:
		log = []
		for i: int in 100:
			log.append([1000 + round_no * 100 + i, "2026-12-23", "match", [Ledger.pack(_battle())]])
		got = _account_ask(store, "sync", who.merged({"log": log}))[1]["save"]["progress"]
	_check(got["counters"]["matches"] == RewardRules.PHONE_BATTLES_A_DAY, "cheats: only so many battles on the phone count a day")
	log = []
	for i: int in 101:
		log.append([5000 + i, "2026-12-23", "drop", []])
	_check(_account_ask(store, "sync", who.merged({"log": log}))[0] == "bad", "cheats: too much at once is refused")
	_drop_store(store)


func _test_rewards_dates() -> void:
	_check(RewardRules.clamp_date("2026-12-23", NOW, 14) == "2026-12-23" and RewardRules.clamp_date("2026-12-24", NOW, 14) == "2026-12-24", "dates: today, and tomorrow where that has begun")
	_check(RewardRules.clamp_date("2027-06-01", NOW, 14) == "2026-12-24" and RewardRules.clamp_date("2020-01-01", NOW, 14) == "2026-12-09", "dates: not later and not long ago")
	for bad: String in ["", "9999-99-99", "2026-13-01", "2026-12-23x", "../../etc/", "2026-1-001"]:
		_check(RewardRules.clamp_date(bad, NOW, 0) == RewardRules.clamp_date("2000-01-01", NOW, 0), "dates: '%s' is not a date" % bad)
	var opened: Array = _open_account()
	var store: AccountStore = opened[0]
	var log: Array = []
	for i: int in 60:  # the phone's date is turned on and back again
		for t: Array in [["tumble", [20000, true]], ["gift", [""]]]:
			log.append([log.size() + 1, "2026-12-24" if i % 2 == 0 else ("2026-12-23" if i % 4 == 1 else "2027-03-%02d" % (i % 28 + 1)), t[0], t[1]])
	log = log.slice(0, 100)
	var got: Dictionary = _account_ask(store, "sync", opened[1].merged({"log": log}))[1]["save"]["progress"]
	_check(got["gifts_claimed"] == 1 and got["coins"] == PlayerProgress.create().coins + TumbleCatalog.max_coins() + 200, "dates: changing the phone's date earns nothing twice")
	got = _account_ask(store, "sync", opened[1].merged({"log": [[500, "2026-12-24", "gift", [""]]], "day": "2026-12-24"}), NOW + 86400)[1]["save"]["progress"]
	_check(got["gifts_claimed"] == 1, "dates: nor on the day that was used already")
	got = _account_ask(store, "sync", opened[1].merged({"log": [[501, "2026-12-25", "gift", [""]]], "day": "2026-12-25"}), NOW + 2 * 86400)[1]["save"]["progress"]
	_check(got["gifts_claimed"] == 2, "dates: the next real day pays again")
	_drop_store(store)


func _test_rewards_receipts() -> void:
	var opened: Array = _open_account()
	var store: AccountStore = opened[0]
	var who: Dictionary = opened[1]
	# A real room: ANA has an account, BEN doesn't
	var room := NetRoom.new("ABCDE", 5)
	room.quick = true
	room.receipt_id = "r1"
	room.add_member(1, "ANA", "rammer", {}, -1, who["id"], {})
	room.add_member(2, "BEN", "robo")
	room.start(2)
	var setup: Dictionary = {}
	for item: Array in room.take_outbox():
		if item[2] is Array and item[2][0] == NetProtocol.S_START:
			setup = item[2][1]
	_check(setup.get("receipt", "") == "r1", "receipts: the phones hear the number")
	var step: float = 1.0 / NetProtocol.TICK_RATE
	for m: Dictionary in room.members:
		room._hand_to_bot(int(m["body"]))
	for i: int in 60 * 300:
		room.step(step)
		if room.state == NetRoom.State.OVER:
			break
	var written: Array[Dictionary] = room.take_receipts()
	_check(room.state == NetRoom.State.OVER and written.size() == 1 and written[0]["account"] == who["id"] and not written[0]["left"], "receipts: one for the player with an account")
	var body: SimBody = room.world.get_body(int(room.members[0]["body"]))
	_check(written[0]["summary"]["placement"] == body.placement and written[0]["summary"]["ranked"] and is_equal_approx(written[0]["summary"]["real_share"], 1.0 / 3.0), "receipts: say how it really went")
	var win: Dictionary = _battle({"ranked": true, "kos": 1})
	store.add_receipt(who["id"], "r1", win, false, false, NOW)
	var claim: Array = ["2026-12-23", "online", ["r1", Ledger.pack(_battle({"kos": 7, "field": 8, "ranked": true}))]]
	var got: Dictionary = _account_ask(store, "sync", who.merged({"log": [[1] + claim, [2] + claim]}))[1]["save"]["progress"]
	_check(got["trophies"] == roundi(18 * SeasonCatalog.FIRST_SEASON_GAIN) and got["counters"]["kos"] == 1 and got["counters"]["matches"] == 1, "receipts: pay once, and what the server saw")
	# A lost battle that the phone keeps quiet about still ends the streak
	store.add_receipt(who["id"], "r2", win, false, false, NOW + 60)
	store.add_receipt(who["id"], "r3", _battle({"wins": 0, "placement": 3}), false, false, NOW + 120)
	store.add_receipt(who["id"], "r4", win, false, false, NOW + 180)
	claim[2][0] = "r2"
	var last: Array = claim.duplicate(true)
	last[2][0] = "r4"
	got = _account_ask(store, "sync", who.merged({"log": [[3] + claim, [4] + last]}), NOW + 200)[1]["save"]["progress"]
	_check(got["streak"] == 1 and got["counters"]["best_streak"] == 2 and got["counters"]["matches"] == 4, "receipts: a lost battle can't be hidden")
	store.add_receipt(who["id"], "r5", win, false, false, NOW + 300)
	store.add_receipt(who["id"], "r6", win, false, true, NOW + 300)
	got = _account_ask(store, "sync", who, NOW + 310)[1]["save"]["progress"]
	_check(got["counters"]["matches"] == 4, "receipts: wait a moment for the phone")
	got = _account_ask(store, "sync", who, NOW + 900)[1]["save"]["progress"]
	_check(got["counters"]["matches"] == 5, "receipts: paid even if the app closed before it could ask, unless a bot finished the battle")
	_check(store.progress_for(who["id"], who["key"]) != null and store.progress_for(who["id"], AccountProtocol.make_key()) == null and store.progress_for("../x", 5) == null, "receipts: only for a phone with the key")
	_drop_store(store)
	# Leaving
	room = NetRoom.new("ABCDE", 5)
	room.quick = true
	room.receipt_id = "r7"
	room.add_member(1, "ANA", "rammer", {}, -1, who["id"], {})
	room.add_member(2, "BEN", "robo", {}, -1, "b", {})
	room.start(2)
	room.remove_member(2)
	_check(room.take_receipts().is_empty(), "receipts: leaving before GO costs nothing")
	for i: int in 60 * 4:
		room.step(step)
	room.remove_member(1)
	written = room.take_receipts()
	_check(written.size() == 1 and written[0]["left"] and written[0]["summary"]["placement"] == 4 and not written[0]["summary"]["took_part"], "receipts: leaving is last place")


func _test_rewards_opening() -> void:
	var rich: PlayerProgress = PlayerProgress.create()
	rich.refresh("2026-12-22")
	rich.coins = 4321
	rich.counters = {"matches": 30, "wins": 12}
	rich.owned["shark"] = true
	var base: Dictionary = SaveData.make(rich, {"shark": {"matches": 30, "wins": 12, "kos": 9, "deaths": 3, "damage": 900, "best_hit": 20}}, "ANA", "shark")
	var opened: Array = _open_account(base)
	var save: Dictionary = opened[2]["save"]
	_check(save["progress"]["coins"] == 4321 and save["progress"]["owned"].has("shark") and save["stats"] == base["stats"], "opening: progress from before the server is kept")
	var store: AccountStore = opened[0]
	_check(store._load(opened[1]["id"])["imported"], "opening: and marked as unproven")
	_check(_account_ask(store, "delete", opened[1])[0] == "done", "opening: deleted")
	store.imports = false
	var again: Dictionary = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key(), "code": AccountProtocol.make_code(), "base": save, "seal": opened[2]["seal"]}
	var back: Dictionary = _account_ask(store, "create", again)[1]["save"]
	_check(back["progress"]["coins"] == 4321 and back["stats"] == save["stats"], "opening: a save the server signed is taken back after deleting")
	var forged: Dictionary = again.duplicate(true)
	forged.merge({"id": AccountProtocol.make_id(), "code": AccountProtocol.make_code()}, true)
	forged["base"]["progress"]["coins"] = 99999
	_check(_account_ask(store, "create", forged)[1]["save"]["progress"]["coins"] == PlayerProgress.create().coins, "opening: a changed one isn't, once old progress is no longer accepted")
	_drop_store(store)
	# New, but it looks untouched while holding something
	var sly: Dictionary = SaveData.make(PlayerProgress.create(), {}, "", "")
	sly["progress"].merge({"drops_pending": 5000, "gifts_claimed": 13, "fighter_picks": 40}, true)
	opened = _open_account(sly)
	save = opened[2]["save"]
	_check(save["progress"]["drops_pending"] == 0 and save["progress"]["fighter_picks"] == 0, "opening: a new phone starts like everyone")
	_drop_store(opened[0])


func _test_rewards_owned_online() -> void:
	var p: PlayerProgress = PlayerProgress.create()
	p.owned["boom"] = true
	p.items["border_gold"] = true
	var heroes: int = RewardRules.heroes_of(p, NOW)
	var free: Array[String] = PlayerProgress.trial_ids(PlayerProgress.week_of("2026-12-23"))
	_check(HeroDraft.has_hero(heroes, "boom") and HeroDraft.has_hero(heroes, "robo") and free.all(func(id: String) -> bool: return HeroDraft.has_hero(heroes, id)), "owned: your heroes and this week's free ones")
	var others: Array[String] = CharacterRoster.ids().filter(func(id: String) -> bool: return not p.is_owned(id) and not free.has(id))
	_check(others.all(func(id: String) -> bool: return not HeroDraft.has_hero(heroes, id)), "owned: no others")
	var claimed: Dictionary = PlayerLook.clean({"avatar": "shark", "border": "border_gold", "title": "title_tycoon", "skin": SkinCatalog.available()[0]})
	_check(RewardRules.look_of(p, claimed) == {"avatar": EconomyCatalog.STARTERS[0], "border": "border_gold", "title": "", "skin": ""}, "owned: others only see what you own")
	var skin: String = SkinCatalog.available()[0]
	var hero: String = SkinCatalog.entry(skin)["hero"]
	for items: Variant in [null, {}, {skin: true}]:
		var draft := HeroDraft.new(RandomNumberGenerator.new())
		draft.add_player(1, "ANA", claimed, "robo", -1, items)
		draft.pick(1, hero, true, skin)
		_check((draft.seat_of(1)["look"]["skin"] == skin) == (items == null or items.has(skin)), "owned: a skin has to be yours when the server checks (%s)" % str(items))


# --- Daily side game (D-063) --------------------------------------------------------

## A board with an empty wall and nothing still to come, to set up by hand.
func _bare_tumble() -> TumbleBoard:
	var b := TumbleBoard.create(1)
	b.cells = {}
	b.reserve = 0
	return b


func _test_tumble_wall() -> void:
	var a := TumbleBoard.create(TumbleCatalog.seed_of("2027-01-01"))
	var b := TumbleBoard.create(TumbleCatalog.seed_of("2027-01-01"))
	_check(a.cells == b.cells and a.current == b.current and a.kinds == b.kinds, "tumble: everyone gets the same wall on the same day")
	_check(a.cells != TumbleBoard.create(TumbleCatalog.seed_of("2027-01-02")).cells, "tumble: the next day has another wall")
	_check(a.cells.size() == TumbleCatalog.START_COLUMNS * TumbleBoard.ROWS and a.hanging().is_empty(), "tumble: the wall starts full")
	var even: bool = true
	for parity: int in 2:
		a.parity = parity
		for c: Vector2i in a.cells:
			for n: Vector2i in a.neighbours(c):
				even = even and is_equal_approx(a.at(c).distance_to(a.at(n)), TumbleBoard.SIZE) and a.neighbours(n).has(c)
			var p: Vector2 = a.at(c)
			even = even and p.y >= TumbleBoard.R - 0.01 and p.y <= TumbleBoard.FIELD.y - TumbleBoard.R + 0.01
	_check(even, "tumble: neighbours touch, whichever columns are lower")
	_check(a.at(Vector2i(TumbleCatalog.LIMIT - 1, 4)).x - TumbleBoard.R > TumbleBoard.line_x(), "tumble: the last safe column is behind the line")


func _test_tumble_shots() -> void:
	var b: TumbleBoard = _bare_tumble()
	b.cells = {Vector2i(0, 4): 0, Vector2i(1, 4): 0, Vector2i(0, 8): 1}
	b.current = 0
	b.next = 1
	var trail: Dictionary = b.trace(Vector2.RIGHT)
	var r: Dictionary = b.shoot(Vector2.RIGHT)
	_check(trail["cell"] == r["cell"] and trail["points"] == r["points"], "tumble: a shot goes exactly where the aim line shows")
	_check(r["smashed"].size() == 3 and r["score"] == 30 and b.cells == {Vector2i(0, 8): 1}, "tumble: three of a kind smash")
	_check(b.current == 1 and b.next == 1, "tumble: only fighters still in the wall are dealt")

	b = _bare_tumble()
	b.cells = {Vector2i(0, 4): 0, Vector2i(1, 4): 0, Vector2i(2, 4): 2, Vector2i(3, 4): 2, Vector2i(0, 0): 1}
	b.cells[Vector2i(1, 3)] = 2
	var hanging_before: int = b.hanging().size()
	b.cells.erase(Vector2i(0, 4))
	_check(hanging_before == 0 and b.hanging().size() == 4, "tumble: tokens cut off from the wall are left hanging")

	b = _bare_tumble()
	b.cells = {Vector2i(0, 4): 0}
	b.current = 1
	b.next = 2
	_check(b.swap() and b.current == 2 and b.next == 1, "tumble: the next token can be swapped in")
	var misses: int = b.misses_left
	r = b.shoot(Vector2.RIGHT)
	_check(r["smashed"].is_empty() and b.misses_left == misses - 1 and b.streak == 0, "tumble: a shot without a match is a miss")
	b.misses_left = 1
	var spots: Dictionary = {}
	for c: Vector2i in b.cells:
		spots[c] = b.at(c)
	r = b.shoot(Vector2.from_angle(-0.5))
	var straight: bool = r["moved"] == 1 and r["missed"]
	for c: Vector2i in spots:
		straight = straight and b.cells.has(c + Vector2i(1, 0)) and b.at(c + Vector2i(1, 0)).is_equal_approx(spots[c] - Vector2(TumbleBoard.COLUMN, 0))
	_check(straight, "tumble: too many misses move the wall one column in, straight ahead")

	# Bounces: the angle out is the angle in, and it stays on the field
	b = _bare_tumble()
	b.cells = {Vector2i(0, 0): 0}
	var path: PackedVector2Array = b.trace(Vector2.from_angle(1.1))["points"]
	var fair: bool = path.size() >= 3
	for i: int in range(1, path.size() - 1):
		var into: Vector2 = (path[i] - path[i - 1]).normalized()
		var out: Vector2 = (path[i + 1] - path[i]).normalized()
		fair = fair and absf(into.x - out.x) < 0.001 and absf(into.y + out.y) < 0.001
		fair = fair and (is_equal_approx(path[i].y, TumbleBoard.R) or is_equal_approx(path[i].y, TumbleBoard.FIELD.y - TumbleBoard.R))
	_check(fair, "tumble: shots bounce off the top and bottom like a mirror")


func _test_tumble_hero_and_end() -> void:
	var b: TumbleBoard = _bare_tumble()
	for c: int in 5:
		b.cells[Vector2i(c, 4)] = c % 3
	b.cells[Vector2i(0, 0)] = 1
	_check(not b.toggle_hero(), "tumble: your fighter needs charging first")
	b.charge = TumbleCatalog.HERO_CHARGE
	_check(b.toggle_hero() and b.hero_loaded and not b.swap(), "tumble: a charged fighter can be loaded")
	var waiting: int = b.current
	var r: Dictionary = b.shoot(Vector2.RIGHT)
	_check(r["smashed"].size() == 5 and b.cells.size() == 1 and b.charge == 0 and not b.hero_loaded, "tumble: your fighter goes through everything in the way")
	_check(b.current == waiting or not b.kinds_left().has(waiting), "tumble: and doesn't cost the waiting token")

	b = _bare_tumble()
	b.cells = {Vector2i(0, 4): 3, Vector2i(1, 4): 3}
	b.current = 3
	b.shoot(Vector2.RIGHT)
	_check(b.over and b.won and b.score == 30 + b.clear_points and b.clear_points >= TumbleCatalog.POINTS_CLEAR, "tumble: clearing the wall wins with a bonus")
	_check(b.shoot(Vector2.RIGHT).is_empty(), "tumble: no shots after the end")

	b = _bare_tumble()
	for c: int in TumbleCatalog.LIMIT:
		b.cells[Vector2i(c, 4)] = c % 2
	b.current = 5
	b.shoot(Vector2.RIGHT)
	_check(b.over and not b.won, "tumble: a token over the line ends the go")


## Four months of walls, played to the end with scattered shots.
func _test_tumble_every_day() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var sound: bool = true
	var ended: int = 0
	for d: int in 120:
		var b := TumbleBoard.create(TumbleCatalog.seed_of(Time.get_date_string_from_unix_time(1798761600 + d * 86400)))
		while not b.over and b.shots < 400:
			var before: int = b.cells.size() + b.reserve * TumbleBoard.ROWS
			var r: Dictionary = b.shoot(Vector2.from_angle(rng.randf_range(-1.6, 1.6)))
			sound = sound and b.hanging().is_empty() and (r["cell"] as Vector2i).x >= 0
			sound = sound and (b.over or (b.kinds_left().has(b.current) and b.kinds_left().has(b.next)))
			if b.reserve > 0 or not r["missed"]:
				sound = sound and b.cells.size() + b.reserve * TumbleBoard.ROWS == before + 1 - r["smashed"].size() - r["tumbled"].size()
		ended += 1 if b.over else 0
	_check(sound, "tumble: no token is ever lost, doubled or left floating")
	_check(ended == 120, "tumble: every wall can be played to an end (%d of 120)" % ended)


func _test_tumble_pay() -> void:
	var p := PlayerProgress.create()
	var r: Dictionary = p.record_tumble(TumbleCatalog.STARS[1], "2027-01-01")
	_check(r["stars"] == 2 and r["coins"] == TumbleCatalog.COINS_PLAY + 2 * TumbleCatalog.COINS_PER_STAR and p.coins == r["coins"], "tumble: the first go of the day pays by stars")
	r = p.record_tumble(TumbleCatalog.STARS[2] + 5, "2027-01-01")
	_check(r["coins"] == 0 and r["new_best"] and p.tumble_today == TumbleCatalog.STARS[2] + 5, "tumble: later goes only beat your best")
	var back := PlayerProgress.from_dict(SaveData.clean(SaveData.make(p, {}, "A", "robo"))["progress"])
	_check(back.tumble_paid and back.tumble_best == p.tumble_best, "tumble: it is saved with the account")
	r = p.record_tumble(0, "2027-01-02")
	_check(r["coins"] == TumbleCatalog.COINS_PLAY and p.tumble_today == 0 and p.tumble_best > 0, "tumble: the next day pays again")
	r = p.record_tumble(TumbleCatalog.POINTS_CLEAR, "2027-01-03", true)
	_check(r["stars"] == 3 and r["coins"] == TumbleCatalog.max_coins(), "tumble: clearing the wall gives every star, whatever the score")
	_check(TumbleCatalog.max_coins() == 125, "tumble: at most 125 Coins a day")
	var art: bool = true
	for group: Array in TumbleCatalog.KINDS:
		for id: String in group:
			art = art and ResourceLoader.exists("res://assets/token_faces/%s.webp" % id)
	for path: String in ["hall.jpg", "pad.png", "press.jpg"]:
		art = art and ResourceLoader.exists("res://assets/tumble/" + path)
	_check(art, "tumble: every fighter and the hall have their art")


func _test_menu_tour() -> void:
	var p := PlayerProgress.create()
	_check(not p.tour_done and TourSteps.first_of(p.tour) == 0, "menu tour: a new player starts at the beginning")
	p.tour = 4
	var back := PlayerProgress.from_dict(SaveData.clean(SaveData.make(p, {}, "A", "robo"))["progress"])
	_check(back.tour == 4 and int(TourSteps.STEPS[TourSteps.first_of(4)]["chapter"]) == 4, "menu tour: it carries on at the chapter that was open")
	p.tour = TourSteps.CHAPTERS.size()
	_check(p.tour_done and TourSteps.first_of(p.tour) == TourSteps.STEPS.size(), "menu tour: finished is finished")
	var old: Dictionary = PlayerProgress.create().to_dict()
	old.erase("tour")
	_check(not PlayerProgress.from_dict(old).tour_done, "menu tour: an old save without a battle still gets it")
	old["counters"] = {"matches": 3}
	_check(PlayerProgress.from_dict(old).tour_done, "menu tour: whoever played before it existed doesn't")
	var order: bool = true
	var words: bool = true
	for i: int in TourSteps.STEPS.size():
		var step: Dictionary = TourSteps.STEPS[i]
		order = order and (i == 0 or int(step["chapter"]) - int(TourSteps.STEPS[i - 1]["chapter"]) in [0, 1])
		words = words and (step["do"] == TourSteps.Do.PAGE or (step["title"] != "" and step["text"].length() < 120))
		words = words and (step["target"] != "" or not TourSteps.taps_target(step))
	_check(order, "menu tour: chapters come one after the other")
	_check(words, "menu tour: every step has short words and something to tap")
	_check(EconomyCatalog.ROAD.size() == 12 and EconomyCatalog.STARTERS.size() == 4 and CharacterRoster.ids().size() == 36
		and SeasonCatalog.PASS_TIERS == 50 and SeasonCatalog.pick_tier() == 25 and EconomyCatalog.DAILY_COUNT == 3
		and EconomyCatalog.HERO_OF_DAY_DISCOUNT == 10 and LoginGifts.DAYS == 14 and LoginGifts.GIFTS[-1]["kind"] == "skin"
		and LoginGifts.HERO_DAY == 7 and LoginGifts.GIFTS[LoginGifts.HERO_DAY - 1]["kind"] == "pick",
		"menu tour: the numbers the coach says are the real ones")
	_check(TourSteps.HERO_CARDS.map(func(id: String) -> String: return EconomyCatalog.rarity(id)) == EconomyCatalog.RARITIES, "menu tour: the hero cards show every rarity")
	# The bubble never lies over something to tap, wherever that is
	var clear: bool = true
	var inside: bool = true
	var bubble := Vector2(914, 330)
	for view: Vector2 in [Vector2(1920, 1080), Vector2(2340, 1080), Vector2(1440, 1080)]:
		for x: int in range(0, int(view.x) - 400, 80):
			for y: int in range(0, int(view.y) - 150, 60):
				var hole := Rect2(x, y, 400, 150)
				var at := Rect2(TourLayout.spot_for(hole, bubble, view)[0], bubble)
				clear = clear and not at.intersects(hole)
				inside = inside and Rect2(Vector2.ZERO, view).encloses(at)
	_check(clear and inside, "menu tour: the bubble stays on the screen and off what to tap")


func _test_results_numbers() -> void:
	_check(ResultsData.whole(186.7) == "187" and ResultsData.whole(186.4) == "186" and ResultsData.whole(5) == "5", "results: match numbers go to the nearest whole one")
	_check(ResultsData.floor_share(0.4567) == "45.7%", "results: the floor always has one decimal")
	_check(is_equal_approx(ResultsData.level_at(4, EconomyCatalog.xp_for_level(4) / 2), 4.5), "results: half way through level 4 is 4.5")
	_check(ResultsData.level_at(EconomyCatalog.MAX_LEVEL, 0) == EconomyCatalog.MAX_LEVEL and ResultsData.fill(30.0, 30) == 1.0, "results: the last level's bar stays full")
	_check(ResultsData.mastery_at(0) == 0.0 and is_equal_approx(ResultsData.mastery_at(55), 1.5) and ResultsData.mastery_at(5000) == 10.0, "results: mastery as one number")
	_check(ResultsData.tier_at(0) == 0.0 and is_equal_approx(ResultsData.tier_at(SeasonCatalog.total_xp(7)), 7.0) and ResultsData.tier_at(999999) == SeasonCatalog.PASS_TIERS, "results: season tier as one number")
	_check(ResultsData.rank_fill(100) == 0.0 and ResultsData.rank_fill(5000) == 1.0, "results: the rank bar")
	_check(ResultsData.paid_for(["LEVEL 3: TIDE UNLOCKED", "LEVEL 4  +200", "LEVEL 5  +225", "SEASON BONUS  +500"], "LEVEL") == "+425 COINS  •  TIDE UNLOCKED", "results: what several levels paid")
	_check(ResultsData.paid_for(["DASH MASTERY 5  +100  +TITLE", "TITLE EARNED: X"], "DASH MASTERY") == "+100 COINS  •  NEW TITLE", "results: what a mastery level paid")
	# The list behind ALL REWARDS adds up to the Coins shown
	var p := PlayerProgress.create()
	var adds_up: bool = true
	for i: int in 60:
		var coins: int = p.coins
		var r: Dictionary = p.record_match(_summary(i % 2 == 0, 5, {"bank_hits": 1, "top_half": 1, "best_hit": 30, "field": 8, "placement": 1 + i % 2}), "2026-12-%02d" % (1 + i / 5))
		var sum: int = 0
		for line: Array in r["coins"]:
			sum += int(line[1])
		for key: String in ["rank_rewards", "level_rewards", "challenges", "achievements"]:
			for text: String in r[key]:
				sum += int(PlayerProgress.split_line(text)[1])
		adds_up = adds_up and sum == int(r["coins_total"]) and p.coins - coins == sum
		adds_up = adds_up and int(r["pass_xp_before"]) + int(r["xp"]) == p.pass_xp
	_check(adds_up, "results: every reward in the list adds up to the total")

# --- Player safety (D-094) ----------------------------------------------------------

## In ROT13, like the lists in NameFilter.
const BAD_NAMES: Array[String] = ["SHPX", "shhhhpx", "S.H.P.X", "S H P X", "SH PX", "FU1G", "5UVG", "$u!g", "kKFU1GKk", "FUVG99", "OVT Q1PX", "N F F", "NFF", "88NFF", "GVG4", "O1GPU", "JU0ER", "süpx", "XVYY LBHEFRYS", "XLF", "A1TTRE", "A1663E", "UVGYRE 88", "NQZ1A", "FYNZ FGBARF", "ZBQRENGBE", "WBVA.TT", "JJJ.K.PB", "K@L.PBZ", "07700 900123", "QVFP0EQ ZR", "chgnva", "XHEJN"]
const BAD_CYRILLIC: Array[String] = ["сука", "fuсk", "ѕhіt", "блять"]
const GOOD_NAMES: Array[String] = ["CONOR", "PLAYER1234", "MASS HIT", "MASS HIT 8", "BIG MASS HIT 1", "SCUNTHORPE", "ESSEX LAD", "GRAPE", "PEACOCK", "SALTWATER", "SHIITAKE", "CUMBRIA", "TITAN", "TITANIC", "ANALYST", "CANAL", "ASSASSIN", "CLASS ACT", "BASS", "COCKTAIL", "DICKENS", "RACCOON", "SPICE", "MOBY 2012", "ANNA 2011", "MIDNIGHT MOOSE", "WWWWWWWWWWWWWW", "ÁNGEL", "ИВАН", "МАША", "アキラ", "NIGEL", "NIGERIA", "UNIQUE", "MONIQUE", "PAKISTAN", "SWANKY", "HOMER", "THERAPIST", "ST. JOHN", "K7", "A B", "MR T", "SEXTON", "DRAPES", "PUTNAM", "HUTCH", "DR WHO", "J.J.", "G G", "BUTT3RFLY", "SUSSEX"]


func _test_name_filter() -> void:
	for secret: String in BAD_NAMES:
		var plain: String = ""
		for ch: String in secret:
			var c: int = ch.unicode_at(0)
			var base: int = 65 if c >= 65 and c <= 90 else (97 if c >= 97 and c <= 122 else 0)
			plain += char((c - base + 13) % 26 + base) if base > 0 else ch
		_check(not NameFilter.is_ok(plain) and NameFilter.safe(plain) == NameFilter.INSTEAD, "names: %s (ROT13) is not allowed" % secret)
	for bad: String in BAD_CYRILLIC:
		_check(not NameFilter.is_ok(bad), "names: %s is not allowed" % bad)
	for good: String in GOOD_NAMES:
		_check(NameFilter.safe(good) == good, "names: %s is fine" % good)
	for id: String in CharacterRoster.ids():
		_check(NameFilter.is_ok(CharacterRoster.display_name(id)), "names: %s is fine" % id)
	_check(NetProtocol.clean_name("A" + char(0x200B) + "N" + char(0x202E) + "A" + char(0x301)) == "ANA", "names: invisible and text-turning characters are left out")
	_check(NetProtocol.clean_name(" A   B" + char(0xA0) + " ") == "A B" and NetProtocol.clean_name(char(0x3164)) == "PLAYER", "names: no blank names or long gaps")


## A store with `count` accounts: [store, [[who, tag], ...]].
func _open_players(count: int) -> Array:
	var store := AccountStore.new("user://test_safety_%d" % randi())
	store.open()
	var out: Array = []
	for i: int in count:
		var who: Dictionary = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key()}
		_account_ask(store, "create", who.merged({"code": AccountProtocol.make_code(), "choices": _named_save("P%d" % i)}))
		out.append([who, AccountProtocol.tag_of(who["id"])])
	return [store, out]


func _named_save(player_name: String, blocked: Dictionary = {}) -> Dictionary:
	var p := PlayerProgress.create()
	p.player_name = player_name
	p.blocked = blocked
	return SaveData.choices(p, "", "")


func _test_safety_names_and_blocks() -> void:
	var made: Array = _open_players(2)
	var store: AccountStore = made[0]
	var who: Dictionary = made[1][0][0]
	var tag: String = made[1][1][1]
	_check(AccountProtocol.is_tag(tag) and tag != made[1][0][1] and not AccountProtocol.is_tag("../../x") and not AccountProtocol.is_tag(5), "safety: every account has its own player id")
	var reply: Dictionary = _account_ask(store, "sync", who.merged({"choices": _named_save("SH1T")}))[1]
	_check(reply["save"]["progress"]["player_name"] == "P0", "safety: the server keeps the old name if a phone sends a rude one")
	reply = _account_ask(store, "sync", who.merged({"choices": _named_save("ANA", {tag: "KURWA", "x": "y", 5: 6})}))[1]
	_check(reply["save"]["progress"]["player_name"] == "ANA" and reply["save"]["progress"]["blocked"] == {tag: "PLAYER"}, "safety: blocked players are saved with the account, only real ids")
	var p := PlayerProgress.create()
	for i: int in PlayerProgress.MAX_BLOCKED + 3:
		p.block(AccountProtocol.tag_of(str(i)), "X")
	_check(p.blocked.size() == PlayerProgress.MAX_BLOCKED and not p.block(AccountProtocol.tag_of("50"), "X"), "safety: the block list has an end")
	var look: Dictionary = PlayerLook.clean({"avatar": "robo", "tag": tag})
	_check(PlayerLook.tag_of(look) == tag and PlayerLook.tag_of(PlayerLook.clean({"tag": "/etc"})) == "", "safety: a look carries the player id")
	_drop_store(store)


func _test_safety_reports() -> void:
	var made: Array = _open_players(5)
	var store: AccountStore = made[0]
	var desk: SafetyDesk = store.desk
	var all: Array = made[1]
	var bad: Dictionary = all[4][0]
	var tag: String = all[4][1]
	_check(not desk.report(tag, tag, "name", NOW) and not desk.report("AAAAAAAAAA", all[0][1], "name", NOW) and not desk.report(tag, all[0][1], "smells", NOW) and not desk.report(tag, all[0][1], 7, NOW), "safety: reports need a real player and reason")
	for i: int in 6:
		desk.report(tag, all[0][1], "name", NOW)
	desk.report(tag, all[1][1], "name", NOW)
	desk.report(tag, all[2][1], "cheat", NOW)
	_check(desk.standing(bad["id"], NOW)["name"] == "" and desk._reports(tag).size() == 3, "safety: one player reporting again and again counts once")
	desk.report(tag, all[2][1], "name", NOW)
	var given: String = desk.standing(bad["id"], NOW)["name"]
	_check(given.begins_with("PLAYER") and given.length() == 10, "safety: three players reporting a name get it changed")
	var reply: Dictionary = _account_ask(store, "sync", bad.merged({"choices": _named_save("P4")}))[1]
	_check(reply["save"]["progress"]["player_name"] == given and reply["name_locked"] == NOW + 86400 and reply["notices"].size() == 1, "safety: it stays for a day, and the player is told")
	_check(_account_ask(store, "sync", bad.merged({"notice": 1}))[1]["notices"].is_empty() and _account_ask(store, "sync", bad)[1]["notices"].is_empty(), "safety: and told once")
	reply = _account_ask(store, "sync", bad.merged({"choices": _named_save("NICE")}), NOW + 86401)[1]
	_check(reply["save"]["progress"]["player_name"] == "NICE", "safety: after that they choose a new one")

	# The desk
	var boss: Dictionary = all[3][0]
	_check(_desk(store, boss, "list")[0] == "refused", "safety: only admins can use the desk")
	var f := FileAccess.open(store.dir.path_join("admins.txt"), FileAccess.WRITE)
	f.store_string("# who\n%s  # Conor\n" % AccountProtocol.pretty_tag(all[3][1]))
	f.close()
	_check(_account_ask(store, "sync", boss)[1]["admin"] and not _account_ask(store, "sync", bad)[1]["admin"], "safety: the phone knows who is one")
	_check(_desk(store, {"id": boss["id"], "key": bad["key"]}, "list")[0] == "signed_out", "safety: and they need their own key")
	var cases: Array = _desk(store, boss, "list")[1]["cases"]
	_check(cases.size() == 1 and cases[0]["people"] == 3 and cases[0]["reasons"] == {"name": 3, "cheat": 1} and cases[0]["names"] == ["P4"], "safety: the desk shows who reported what")
	for wrong: Dictionary in [{"days": "x", "why": "cheat"}, {"days": -5, "why": "cheat"}, {"days": 3, "why": "x"}]:
		_check(_desk(store, boss, "ban", wrong.merged({"tag": tag}))[0] == "bad", "safety: a malformed ban is refused")
	_check(_desk(store, boss, "look", {"tag": "AAAAAAAAAA"})[0] == "no_match" and _desk(store, boss, "explode", {"tag": tag})[0] == "bad", "safety: so are unknown players and orders")
	var heard: Array = []
	store.played.connect(func(id: String, _p: PlayerProgress) -> void: heard.append(id))
	_desk(store, boss, "ban", {"tag": tag, "days": 7, "why": "cheat"})
	_check(heard == [bad["id"]], "safety: the game server hears of a ban at once")
	_check(not desk.standing(bad["id"], NOW + 6 * 86400)["ban"].is_empty() and desk.standing(bad["id"], NOW + 8 * 86400)["ban"].is_empty(), "safety: a ban ends by itself")
	_check(SafetyDesk.ban_text({"until": 1798934400, "why": "cheat"}).contains("until 3 January") and SafetyDesk.ban_text({"until": 0, "why": "name"}).contains("any more"), "safety: and says until when")
	_desk(store, boss, "ban", {"tag": tag, "days": 0, "why": "cheat"})
	_check(desk.standing(bad["id"], NOW)["ban"].is_empty(), "safety: or is lifted")
	reply = _desk(store, boss, "give", {"tag": tag, "coins": 500, "gems": 20})[1]["case"]
	var before: int = reply["coins"]
	reply = _desk(store, boss, "give", {"tag": tag, "coins": -99999, "gems": 0})[1]["case"]
	_check(before >= 500 and reply["coins"] == 0 and reply["gems"] >= 20, "safety: Coins and Gems can be given and taken back, never below 0")
	_desk(store, boss, "dismiss", {"tag": tag})
	_check(_desk(store, boss, "list")[1]["cases"].is_empty(), "safety: a case can be closed")
	_check(FileAccess.get_file_as_string(store.dir.path_join("admin_log.txt")).count("\n") == 6, "safety: everything done is written down")

	# A ban goes with the Google player, not just the account
	store.google({"id": bad["id"], "key": bad["key"]}, "g-player")
	_desk(store, boss, "ban", {"tag": tag, "days": SafetyDesk.FOR_GOOD, "why": "cheat"})
	desk.report(tag, all[0][1], "cheat", NOW)
	_account_ask(store, "delete", bad)
	_check(not FileAccess.file_exists(store.tag_path(tag)) and desk._reports(tag).is_empty(), "safety: deleting an account deletes its reports")
	var again: Dictionary = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key()}
	_account_ask(store, "create", again.merged({"code": AccountProtocol.make_code()}))
	_check(desk.standing(again["id"], NOW)["ban"].is_empty(), "safety: a new account starts clean")
	store.google({"id": again["id"], "key": again["key"]}, "g-player")
	_check(not desk.standing(again["id"], NOW)["ban"].is_empty(), "safety: until a banned Google player is linked to it")
	_drop_store(store)


func _desk(store: AccountStore, who: Dictionary, what: String, args: Dictionary = {}) -> Array:
	return _account_ask(store, "admin", who.merged({"do": what}).merged(args))


## Who may play, and with whom, on our own server.
func _test_safety_matching() -> void:
	var made: Array = _open_players(3)
	var server := NetServer.new()
	server.accounts = made[0]
	var infos: Array = []
	for i: int in 3:
		var p := PlayerProgress.create()
		var info: Dictionary = {"account": made[1][i][0]["id"], "tag": made[1][i][1], "progress": p, "ban": {}, "queue": -1, "room": "", "queued_at": float(i)}
		infos.append(info)
		server.peers[i + 1] = info
	var line: Array[int] = [1, 2, 3]
	_check(server._pick_group(line, 2) == [1, 2], "safety: players are matched in the order they came")
	infos[1]["progress"].block(infos[0]["tag"], "X")
	_check(server._pick_group(line, 3) == [1, 3] and server._keep_apart(1, 2) and not server._keep_apart(1, 3), "safety: but never with someone they blocked, whoever did it")
	_check(server._may_play(1, infos[0]), "safety: an account can play")
	infos[0]["ban"] = {"until": 0, "why": "cheat"}
	infos[2]["account"] = ""
	_check(not server._may_play(1, infos[0]) and not server._may_play(3, infos[2]), "safety: not while banned, or without one")
	_check(server._look_from({"tag": infos[0]["tag"]}).get("tag", "") == "", "safety: a phone can't say it is someone else")
	server.free()
	_drop_store(made[0])
