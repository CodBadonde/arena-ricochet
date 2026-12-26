class_name BotBrain
extends RefCounted
## Simple AI opponent. It sits on the input side: it looks at the world and
## issues the same launch commands a player would (D-004).

const LEVELS: Array[Dictionary] = [
	{"name": "Easy", "aim_error_deg": 13.0, "react_min": 1.0, "react_max": 2.2, "banks": false, "steady": 0.6},
	{"name": "Normal", "aim_error_deg": 6.0, "react_min": 0.5, "react_max": 1.4, "banks": true, "steady": 0.75},
	{"name": "Hard", "aim_error_deg": 2.5, "react_min": 0.2, "react_max": 0.7, "banks": true, "steady": 0.9},
]

## A shot meant to break a crate is planned as if it were this long, so it is near full power.
const SMASH_LENGTH: float = 850.0
## Crown Rush: how often a bot plays for the crown and not just the nearest
## rival, by level, and how many ways out a holder looks at.
const CROWN_FOCUS: Array[float] = [0.55, 0.75, 0.9]
const ESCAPE_RUNS: int = 12

var body_id: int
var world: SimWorld
var rng := RandomNumberGenerator.new()
var _wait: float = -1.0
var _ability_think: float = 0.0
## Chance per check (every ~0.3 s) that a bot uses a ready ability when it makes sense.
const ABILITY_EAGERNESS: Array[float] = [0.25, 0.6, 0.9]


func _init(p_world: SimWorld, p_body_id: int, seed_value: int) -> void:
	world = p_world
	body_id = p_body_id
	rng.seed = seed_value


func level() -> Dictionary:
	return LEVELS[clampi(world.tuning.bot_difficulty, 0, LEVELS.size() - 1)]


func update(dt: float) -> void:
	var body: SimBody = world.get_body(body_id)
	_ability_think -= dt
	if _ability_think <= 0.0 and body != null and body.alive:
		_ability_think = rng.randf_range(0.2, 0.4)
		if world.can_use_ability(body) and rng.randf() < ABILITY_EAGERNESS[clampi(world.tuning.bot_difficulty, 0, 2)]:
			if _ability_makes_sense(body):
				world.use_ability(body_id)
	if not world.can_launch(body):
		_wait = -1.0
		return
	if _wait < 0.0:
		_wait = rng.randf_range(level()["react_min"], level()["react_max"])
		return
	_wait -= dt
	if _wait > 0.0:
		return
	# Settle for a stronger hit, unless someone is about to ram us (D-046)
	if world.tuning.steady_power and body.steady < float(level()["steady"]) and not _incoming(body, 450.0):
		return
	_wait = -1.0
	var shot: Dictionary = choose_shot(body)
	# Armed abilities go on attacking shots
	if shot.get("attack", false) and world.can_use_ability(body) \
			and CharacterAbility.trigger(body.character_id) == CharacterAbility.ARMED \
			and _arm_makes_sense(body, shot):
		world.use_ability(body_id)
	world.launch(body_id, shot["dir"], shot["power"])


func choose_shot(body: SimBody) -> Dictionary:
	# In paint modes bots sometimes go for floor instead of a hit (more often in capture)
	if world.paint != null:
		var paint_chance: float = 0.55 if world.is_capture() else 0.3
		if rng.randf() < paint_chance:
			var paint_shot: Dictionary = _plan_paint(body)
			if not paint_shot.is_empty():
				return paint_shot
	if world.crown != null:
		var crown_shot: Dictionary = _plan_crown(body)
		if not crown_shot.is_empty():
			return crown_shot
	var targets: Array[SimBody] = []
	for other: SimBody in world.alive_bodies():
		if other != body and not other.is_hidden():
			targets.append(other)
	# Prefer close and weakened targets
	var scores: Dictionary = {}
	for t: SimBody in targets:
		# A little random, or equally far rivals would always lose to the same one (D-047)
		scores[t.id] = _target_score(body, t) * rng.randf_range(0.9, 1.1)
	targets.sort_custom(func(x: SimBody, y: SimBody) -> bool: return scores[x.id] < scores[y.id])

	var best: Dictionary = {}
	for t: SimBody in targets.slice(0, 3):
		var shot: Dictionary = _plan_to(body, t)
		if not shot.is_empty() and (best.is_empty() or shot["length"] < best["length"]):
			best = shot
			best["target"] = t
		if not best.is_empty() and rng.randf() < 0.6:
			break

	var dir: Vector2
	var power: float
	if best.is_empty():
		# Nothing reachable: reposition with a medium shot somewhere random
		dir = Vector2.RIGHT.rotated(rng.randf() * TAU)
		power = rng.randf_range(0.45, 0.7)
	else:
		dir = best["dir"]
		power = clampf(0.5 + best["length"] / 1700.0, 0.55, 1.0)
	var err: float = deg_to_rad(level()["aim_error_deg"])
	if world.abilities.in_enemy_zone(body, "cloud"):
		err += deg_to_rad(8.0)  # Spore's cloud hides the aim line
	dir = dir.rotated(rng.randfn(0.0, err))
	return {"dir": dir, "power": power, "attack": not best.is_empty(), "target": best.get("target")}


## Crown Rush: fetch a loose crown, ram whoever has it, and run once it is
## yours. Empty means an ordinary shot, so there is still a fight around it.
func _plan_crown(me: SimBody) -> Dictionary:
	var crown: SimCrown = world.crown
	if rng.randf() > float(CROWN_FOCUS[clampi(world.tuning.bot_difficulty, 0, CROWN_FOCUS.size() - 1)]):
		return {}
	var err: float = rng.randfn(0.0, deg_to_rad(level()["aim_error_deg"]))
	if crown.holder == me.id:
		return _plan_escape(me, err)
	var holder: SimBody = crown.holder_body()
	if holder != null:
		var ram: Dictionary = {} if holder.is_hidden() else _plan_to(me, holder)
		if ram.is_empty():
			return {}
		return {"dir": Vector2(ram["dir"]).rotated(err), "power": clampf(0.6 + float(ram["length"]) / 1700.0, 0.65, 1.0), "attack": true, "target": holder}
	var to: Vector2 = crown.position - me.position
	if world.cast_circle(me.position, to, to.length(), me.radius, me, false)["hit"]:
		return {}
	return {"dir": to.normalized().rotated(err), "power": clampf(0.45 + to.length() / 1500.0, 0.5, 1.0), "attack": false, "target": null}


## The straight run that ends farthest from every rival.
func _plan_escape(me: SimBody, err: float) -> Dictionary:
	var best: Dictionary = {}
	var best_room: float = -INF
	var offset: float = rng.randf() * TAU
	for i: int in ESCAPE_RUNS:
		var dir: Vector2 = Vector2.RIGHT.rotated(offset + TAU * i / ESCAPE_RUNS)
		var power: float = rng.randf_range(0.5, 0.9)
		var reach: float = world.tuning.travel_distance(world.launch_speed(me, power), world.layout.floor_grip)
		var cast: Dictionary = world.cast_circle(me.position, dir, reach, me.radius, me)
		var end: Vector2 = me.position + dir * float(cast["distance"])
		var room: float = INF
		for other: SimBody in world.alive_bodies():
			if other != me:
				room = minf(room, end.distance_to(other.position))
		if room > best_room:
			best_room = room
			best = {"dir": dir.rotated(err), "power": power, "attack": false, "target": null}
	return best


func _target_score(me: SimBody, t: SimBody) -> float:
	var score: float = me.position.distance_to(t.position)
	score *= lerpf(0.6, 1.0, t.health_ratio())
	if not t.is_bot:
		score *= 0.85  # slight preference for the human
	return score


func _plan_to(me: SimBody, t: SimBody) -> Dictionary:
	var r: float = me.radius
	# Direct shot
	var to_t: Vector2 = t.position - me.position
	var direct: Dictionary = world.cast_circle(me.position, to_t, to_t.length(), r, me)
	if direct["hit"] and direct["body"] == t:
		return {"dir": to_t.normalized(), "length": to_t.length()}
	# Only a crate in the way: a hard shot breaks it, or at least opens the line
	var smash: Dictionary = {}
	if direct.has("break"):
		smash = {"dir": to_t.normalized(), "length": maxf(to_t.length(), SMASH_LENGTH)}
	if not level()["banks"]:
		return smash
	var through: Dictionary = _plan_vortex(me, t)
	if not through.is_empty():
		return through
	# Single bank shot off one of the four boundary walls (mirror the target)
	var rect: Rect2 = world.layout.bounds
	var mirrors: Array[Vector2] = [
		Vector2(2.0 * (rect.position.x + r) - t.position.x, t.position.y),
		Vector2(2.0 * (rect.end.x - r) - t.position.x, t.position.y),
		Vector2(t.position.x, 2.0 * (rect.position.y + r) - t.position.y),
		Vector2(t.position.x, 2.0 * (rect.end.y - r) - t.position.y),
	]
	var normals: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]
	var best: Dictionary = {}
	var best_score: float = INF
	for i: int in mirrors.size():
		var m: Vector2 = mirrors[i]
		var to_m: Vector2 = m - me.position
		var first: Dictionary = world.cast_circle(me.position, to_m, to_m.length(), r, me)
		# The first thing hit must be that boundary wall, not an obstacle or a character
		if not first["hit"] or first["body"] != null or first.has("via") or Vector2(first["normal"]).dot(normals[i]) < 0.99:
			continue
		var bounce_pt: Vector2 = first["point"]
		var leg2: Vector2 = t.position - bounce_pt
		var second: Dictionary = world.cast_circle(bounce_pt + leg2.normalized() * 10.0, leg2, leg2.length(), r, me)
		if second["hit"] and second["body"] == t:
			var total: float = to_m.length()
			var score: float = total * rng.randf_range(0.9, 1.1)  # no favourite wall
			if score < best_score:
				best_score = score
				best = {"dir": to_m.normalized(), "length": total}
	return best if not best.is_empty() else smash


## A shot into an open vortex that comes out in line with the target.
func _plan_vortex(me: SimBody, t: SimBody) -> Dictionary:
	var traps: SimTraps = world.traps
	for i: int in traps.list.size():
		if traps.list[i]["kind"] != SimTraps.VORTEX or not traps.is_ready(i):
			continue
		# Aim at where the target would be if the exit sat on top of the entry
		var shift: Vector2 = traps.exit_point(i, Vector2.ZERO)
		var to_v: Vector2 = t.position - shift - me.position
		var cast: Dictionary = world.cast_circle(me.position, to_v, to_v.length(), me.radius, me)
		if cast["hit"] and cast["body"] == t and cast.has("via"):
			return {"dir": to_v.normalized(), "length": to_v.length()}
	return {}


## Picks the straight shot that would cross the most floor this bot does not own.
func _plan_paint(me: SimBody) -> Dictionary:
	var paint: SimPaint = world.paint
	var best: Dictionary = {}
	var best_gain: int = 0
	var offset: float = rng.randf() * TAU
	for i: int in 12:
		var dir: Vector2 = Vector2.RIGHT.rotated(offset + TAU * i / 12.0)
		var power: float = rng.randf_range(0.55, 0.9)
		var reach: float = world.tuning.travel_distance(world.launch_speed(me, power), world.layout.floor_grip)
		var cast: Dictionary = world.cast_circle(me.position, dir, reach, me.radius, me)
		var length: float = cast["distance"]
		var gain: int = 0
		var d: float = paint.cell_size
		while d < length:
			var p: Vector2 = me.position + dir * d
			var col: int = clampi(int(p.x / paint.cell_size), 0, paint.columns - 1)
			var row: int = clampi(int(p.y / paint.cell_size), 0, paint.rows - 1)
			var owner_id: int = paint.owners[row * paint.columns + col]
			if owner_id != me.id and owner_id != SimPaint.BLOCKED:
				gain += 2 if owner_id >= 0 else 1  # stealing counts double
			d += paint.cell_size * 2.0
		if gain > best_gain:
			best_gain = gain
			best = {"dir": dir.rotated(rng.randfn(0.0, deg_to_rad(level()["aim_error_deg"]))), "power": power}
	return best


# --- Abilities ------------------------------------------------------------------------

func _enemies_within(me: SimBody, from: Vector2, radius: float) -> int:
	var n: int = 0
	for other: SimBody in world.alive_bodies():
		if other != me and from.distance_to(other.position) < radius + other.radius:
			n += 1
	return n


## Someone moving fast toward `me` and close.
func _incoming(me: SimBody, radius: float) -> bool:
	for other: SimBody in world.alive_bodies():
		if other == me or other.at_rest:
			continue
		var to_me: Vector2 = me.position - other.position
		var d: float = to_me.length()
		if d < radius and other.velocity.dot(to_me / maxf(d, 1.0)) > 600.0:
			return true
	return false


## An enemy roughly ahead of a moving body, between `near` and `far`.
func _enemy_ahead(me: SimBody, near: float, far: float) -> bool:
	if me.velocity.length() < 1.0:
		return false
	var heading: Vector2 = me.velocity.normalized()
	for other: SimBody in world.alive_bodies():
		if other == me or other.is_hidden():
			continue
		var to: Vector2 = other.position - me.position
		var d: float = to.length()
		if d > near and d < far and heading.dot(to / d) > 0.9:
			return true
	return false


func _ability_makes_sense(me: SimBody) -> bool:
	var t: AbilityTuning = world.tuning.abilities
	var speed: float = me.velocity.length()
	var top: float = world.tuning.max_launch_speed * me.launch_mult
	match me.character_id:
		"dash":
			return speed < top * 0.4 and _enemy_ahead(me, 150.0, 700.0)
		"void":
			return _enemy_ahead(me, t.blink_distance * 0.8, t.blink_distance + 300.0) or _incoming(me, 300.0)
		"spike":
			return me.at_rest and _incoming(me, 600.0)
		"toxic":
			# Pool where it stands, then leaks waste on the way in
			return _enemies_within(me, me.position, 450.0) > 0 or (not me.at_rest and _enemy_ahead(me, 100.0, 800.0))
		"robo":
			return me.health_ratio() < 0.7 and _enemies_within(me, me.position, 450.0) == 0
		"boom":
			var n: int = _enemies_within(me, me.position, t.boom_radius * 0.9)
			return n >= 2 or (n == 1 and (speed < 200.0 or rng.randf() < 0.5))
		"magnet":
			if me.at_rest:
				return _incoming(me, 400.0) or _enemies_within(me, me.position, t.repel_radius * 0.7) > 0
			return speed > 500.0 and _enemies_within(me, me.position, t.attract_range) > 0
		"saw":
			return (speed > 700.0 and _enemy_ahead(me, 0.0, 600.0)) or _enemies_within(me, me.position, 10.0) > 0
		"quake":
			return _enemies_within(me, me.position, t.quake_radius * 0.9) > 0 or (me.at_rest and _incoming(me, 450.0))
		"spore":
			return _enemies_within(me, me.position, t.cloud_radius + 150.0) > 0
		"storm":
			return speed > 1200.0
		"thorn":
			return _enemies_within(me, me.position, 400.0) > 0 or _incoming(me, 600.0)
		"disco":
			return _enemies_within(me, me.position, t.groove_radius) > 0
		"draco":
			return _incoming(me, 500.0) or (speed > 600.0 and _enemy_ahead(me, 0.0, 500.0))
		"jester":
			return _incoming(me, 450.0) or (me.health_ratio() < 0.35 and _enemies_within(me, me.position, 300.0) > 0)
		"candy":
			return _incoming(me, 500.0) or (speed > 1000.0 and _enemies_within(me, me.position, 600.0) > 0)
		"alien":
			return _enemies_within(me, me.position, t.beam_range) > 0 and (_incoming(me, t.beam_range) or me.at_rest)
		"knight":
			return me.at_rest and _incoming(me, 500.0)
		"hive":
			return _enemies_within(me, me.position, 900.0) > 0
		"chilli":
			return me.at_rest and _enemies_within(me, me.position, 1000.0) > 0
		"wizard":
			return me.health_ratio() < 0.5 and (_incoming(me, 400.0) or _enemies_within(me, me.position, 250.0) > 0)
		"biker":
			return speed > 800.0 and not _enemy_ahead(me, 0.0, 900.0) and _enemies_within(me, me.position, t.swerve_range) > 0
		"target":
			for other: SimBody in world.alive_bodies():
				if other != me and other.at_rest and me.position.distance_to(other.position) < t.strike_range:
					return true
			return false
		"shark":
			for other: SimBody in world.alive_bodies():
				if other != me and other.health_ratio() < t.frenzy_threshold and me.position.distance_to(other.position) < 900.0:
					return me.at_rest
			return false
	return false


func _arm_makes_sense(me: SimBody, shot: Dictionary) -> bool:
	var target: SimBody = shot.get("target")
	if me.character_id == "gravity":
		return target != null and _enemies_within(me, target.position, 450.0) >= 2
	if me.character_id == "volt":
		return target != null and (world.alive_bodies().size() == 2 or _enemies_within(me, target.position, world.tuning.abilities.chain_range) >= 2)
	return true
