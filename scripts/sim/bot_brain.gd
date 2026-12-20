class_name BotBrain
extends RefCounted
## Simple AI opponent. It sits on the input side: it looks at the world and
## issues the same launch commands a player would (D-004).

const LEVELS: Array[Dictionary] = [
	{"name": "Easy", "aim_error_deg": 13.0, "react_min": 1.0, "react_max": 2.2, "banks": false},
	{"name": "Normal", "aim_error_deg": 6.0, "react_min": 0.5, "react_max": 1.4, "banks": true},
	{"name": "Hard", "aim_error_deg": 2.5, "react_min": 0.2, "react_max": 0.7, "banks": true},
]

var body_id: int
var world: SimWorld
var rng := RandomNumberGenerator.new()
var _wait: float = -1.0


func _init(p_world: SimWorld, p_body_id: int, seed_value: int) -> void:
	world = p_world
	body_id = p_body_id
	rng.seed = seed_value


func level() -> Dictionary:
	return LEVELS[clampi(world.tuning.bot_difficulty, 0, LEVELS.size() - 1)]


func update(dt: float) -> void:
	var body: SimBody = world.get_body(body_id)
	if not world.can_launch(body):
		_wait = -1.0
		return
	if _wait < 0.0:
		_wait = rng.randf_range(level()["react_min"], level()["react_max"])
		return
	_wait -= dt
	if _wait > 0.0:
		return
	_wait = -1.0
	var shot: Dictionary = choose_shot(body)
	world.launch(body_id, shot["dir"], shot["power"])


func choose_shot(body: SimBody) -> Dictionary:
	var targets: Array[SimBody] = []
	for other: SimBody in world.alive_bodies():
		if other != body:
			targets.append(other)
	# Prefer close and weakened targets
	targets.sort_custom(func(x: SimBody, y: SimBody) -> bool:
		return _target_score(body, x) < _target_score(body, y))

	var best: Dictionary = {}
	for t: SimBody in targets.slice(0, 3):
		var shot: Dictionary = _plan_to(body, t)
		if not shot.is_empty() and (best.is_empty() or shot["length"] < best["length"]):
			best = shot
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
	dir = dir.rotated(rng.randfn(0.0, err))
	return {"dir": dir, "power": power}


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
	if not level()["banks"]:
		return {}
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
	for i: int in mirrors.size():
		var m: Vector2 = mirrors[i]
		var to_m: Vector2 = m - me.position
		var first: Dictionary = world.cast_circle(me.position, to_m, to_m.length(), r, me)
		# The first thing hit must be that boundary wall, not an obstacle or a character
		if not first["hit"] or first["body"] != null or Vector2(first["normal"]).dot(normals[i]) < 0.99:
			continue
		var bounce_pt: Vector2 = first["point"]
		var leg2: Vector2 = t.position - bounce_pt
		var second: Dictionary = world.cast_circle(bounce_pt + leg2.normalized() * 10.0, leg2, leg2.length(), r, me)
		if second["hit"] and second["body"] == t:
			var total: float = to_m.length()
			if best.is_empty() or total < best["length"]:
				best = {"dir": to_m.normalized(), "length": total}
	return best
