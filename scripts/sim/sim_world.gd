class_name SimWorld
extends RefCounted
## Authoritative gameplay simulation (D-004).
## Takes launch commands, advances physics, applies damage, decides the match.
## It never reads input and never touches nodes, so the same code can run on a
## headless server later. Presentation listens to the signals below.

signal launched(body: SimBody)
signal impact(a: SimBody, b: SimBody, point: Vector2, normal_speed: float, damage_a: float, damage_b: float)
signal wall_hit(body: SimBody, point: Vector2, normal: Vector2, speed: float, bumper: bool)
signal stopped(body: SimBody)
signal eliminated(body: SimBody, by: SimBody)
signal match_over(winner: SimBody)
## A signature ability was triggered (armed, or went off straight away).
signal ability_used(body: SimBody)
## Something an ability did, for effects: kind is e.g. "chain", "freeze",
## "slam", "boom", "quake", "repel", "attract", "blink", "nitro", "stampede".
signal ability_effect(kind: String, source: SimBody, target: SimBody, point: Vector2)

## A trap pad reacted to a token. `point` is where the token rolled onto it.
signal trap_used(kind: String, index: int, body: SimBody, point: Vector2)

const SUBSTEPS: int = 4
const CAST_STEP: float = 8.0

var tuning: SimTuning
var layout: ArenaLayout
var bodies: Array[SimBody] = []
var time: float = 0.0
## Launches are only accepted while running (false during the countdown).
var running: bool = false
var finished: bool = false
var winner: SimBody = null
## Floor paint (paint and capture modes, D-012). Null when paint is off.
var paint: SimPaint = null
## The crown (Crown Rush, D-097). Null in every other mode.
var crown: SimCrown = null
## Capture and Crown Rush: seconds of play before the match ends on points. 0 = no limit.
var time_limit: float = 0.0
## Multiplies all damage (Capture lowers it so KOs only come late; D-033).
var damage_mult: float = 1.0
## Seconds the match has been running (excludes the countdown).
var match_time: float = 0.0

## Signature abilities (D-022): live zones and per-character effects.
var abilities: SimAbilities
## Floor traps (D-044). Empty unless the layout has them switched on.
var traps: SimTraps
## Deterministic randomness for abilities (Disco's Groove).
var rng := RandomNumberGenerator.new()

## Box around each wall capsule and circle, grown by the token radius: a quick
## "can't be touching" test before the exact one. Server load depends on this.
var _capsule_boxes: Array[Rect2] = []
var _circle_boxes: Array[Rect2] = []
var _box_radius: float = -1.0
var _settled: PackedVector2Array = PackedVector2Array()  # where each resting body was last checked against walls

var _last_hitter: Dictionary = {}
var _last_hit_bank: Dictionary = {}  # victim id -> was the last hit a bank shot


func _init(p_layout: ArenaLayout, p_tuning: SimTuning) -> void:
	layout = p_layout
	tuning = p_tuning
	if tuning.abilities == null:
		tuning.abilities = AbilityTuning.new()
	abilities = SimAbilities.new(self)
	traps = SimTraps.new(self)


func add_body(character_id: String, is_bot: bool, display_name: String, spawn_index: int) -> SimBody:
	var body := SimBody.new()
	body.id = bodies.size()
	body.character_id = character_id
	body.is_bot = is_bot
	body.display_name = display_name
	body.position = layout.spawns[spawn_index % layout.spawns.size()]
	body.radius = tuning.token_radius
	_apply_character(body)
	bodies.append(body)
	_settled.append(Vector2.INF)
	return body


## Stats from the roster (1-5) turned into numbers by the tuning steps.
func _apply_character(body: SimBody) -> void:
	var cid: String = body.character_id
	body.power_mult = tuning.stat_mult(tuning.power_steps, CharacterRoster.stat(cid, "power"))
	body.launch_mult = tuning.stat_mult(tuning.speed_steps, CharacterRoster.stat(cid, "speed"))
	body.mass = tuning.stat_mult(tuning.weight_steps, CharacterRoster.stat(cid, "weight"))
	body.base_mass = body.mass
	body.max_health = tuning.max_health * tuning.stat_mult(tuning.toughness_steps, CharacterRoster.stat(cid, "toughness"))
	body.health = body.max_health
	body.ability_cooldown = tuning.abilities.cooldown(cid)
	body.ability_wait = body.ability_cooldown * (1.0 - tuning.abilities.start_charge)


## Full-power launch speed for this body.
func launch_speed(body: SimBody, power: float) -> float:
	var speed: float = tuning.launch_speed_for_power(power) * body.launch_mult
	return speed * abilities.launch_power_mult(body)


## Turns on floor painting. Call after adding bodies: each gets a starting splat.
func enable_paint() -> void:
	paint = SimPaint.new(layout, tuning.paint_cell_size)
	for body: SimBody in bodies:
		_paint_at(body)


## Capture mode (D-033): paint on, a match clock, and much lower damage so a
## pure knockout game only just finishes near the clock.
func start_capture() -> void:
	enable_paint()
	time_limit = tuning.capture_time
	damage_mult = tuning.capture_damage


## Crown Rush (D-097): one crown in the middle, a match clock, and lower damage.
func start_crown() -> void:
	crown = SimCrown.new(self)
	time_limit = tuning.crown_time
	damage_mult = tuning.crown_damage


## Whether this is a match for the floor, won on coverage when the clock runs out.
func is_capture() -> bool:
	return paint != null and time_limit > 0.0


func coverage(body: SimBody) -> float:
	return paint.coverage(body.id) if paint != null else 0.0


## Seconds left in a timed match, or -1 when there is no limit.
func time_left() -> float:
	return maxf(0.0, time_limit - match_time) if time_limit > 0.0 else -1.0


func get_body(id: int) -> SimBody:
	if id < 0 or id >= bodies.size():
		return null
	return bodies[id]


func alive_bodies() -> Array[SimBody]:
	var out: Array[SimBody] = []
	for b: SimBody in bodies:
		if b.alive:
			out.append(b)
	return out


func can_launch(body: SimBody) -> bool:
	return running and not finished and body != null and body.alive and body.at_rest and not body.is_stunned()


## Triggers the body's signature ability. Returns false if it is not allowed now.
## With `next_shot` it is saved for the launch being aimed (see SimAbilities.use).
func use_ability(body_id: int, next_shot: bool = false) -> bool:
	return abilities.use(get_body(body_id), next_shot)


func can_use_ability(body: SimBody) -> bool:
	return abilities.can_use(body)


## The only way anything moves on purpose. Returns false if the launch is not allowed.
func launch(body_id: int, direction: Vector2, power: float) -> bool:
	var body: SimBody = get_body(body_id)
	if not can_launch(body) or direction.length_squared() < 0.0001:
		return false
	var speed: float = launch_speed(body, power)
	if speed < tuning.stop_speed * 2.0:
		return false
	body.velocity = abilities.bend_launch(body, direction.normalized()) * speed
	body.at_rest = false
	body.flight_power = steady_damage(body)
	body.steady = 0.0
	body.knocked = false
	body.idle_time = 0.0
	body.launches += 1
	body.flight_bounces = 0
	body.flight_kos = 0
	abilities.on_launch(body)
	traps.on_launch(body)
	launched.emit(body)
	return true


## Damage share a launch fired right now would hit with (D-046).
func steady_damage(body: SimBody) -> float:
	return lerpf(tuning.steady_min, 1.0, body.steady) if tuning.steady_power else 1.0


## Someone else's hit or blast took over this token's movement.
func knock(body: SimBody) -> void:
	body.knocked = true


## True once a token is losing health for not launching.
func is_idling(body: SimBody) -> bool:
	return tuning.idle_limit > 0.0 and body.idle_time > tuning.idle_limit


## Settling and idling, once per step (D-046).
func _update_stance(dt: float) -> void:
	for body: SimBody in bodies:
		if not body.alive:
			continue
		if body.at_rest or body.knocked:
			var rate: float = abilities.steady_rate(body) * (1.0 if body.at_rest else tuning.knock_settle)
			body.steady = minf(1.0, body.steady + dt * rate / maxf(0.01, tuning.steady_time))
		if can_launch(body):
			body.idle_time += dt
			if is_idling(body):
				body.health -= tuning.idle_drain * dt
				body.damage_taken += tuning.idle_drain * dt


func step(dt: float) -> void:
	time += dt
	if running:
		match_time += dt
	var h: float = dt / SUBSTEPS
	if running and not finished:
		abilities.step(dt)
		_update_stance(dt)
	for _i: int in SUBSTEPS:
		_integrate(h)
		_collide_bodies()
		for body: SimBody in bodies:
			if body.alive:
				_collide_static(body)
		if crown != null and running:
			crown.pick_up()
	_update_rest()
	_resolve_eliminations()
	if crown != null and running and not finished:
		crown.score(dt)
	_check_time_limit()


# --- Movement -----------------------------------------------------------------

func _integrate(h: float) -> void:
	for body: SimBody in bodies:
		if not body.alive:
			continue
		body.radius = tuning.token_radius
		var speed: float = body.velocity.length()
		if speed <= 0.0:
			continue
		speed = minf(speed, tuning.max_speed)
		var new_speed: float = tuning.apply_slowdown(speed, h, layout.floor_grip * abilities.grip_mult(body) * _stance_grip(body))
		body.velocity = body.velocity / speed * new_speed
		body.position += body.velocity * h
		abilities.on_moved(body)
		traps.on_moved(body)
		if paint != null:
			_paint_at(body)


## A knocked token digs in. Freezing and gliding still slide.
func _stance_grip(body: SimBody) -> float:
	if body.knocked and body.freeze_time <= 0.0 and body.glide_time <= 0.0:
		return tuning.knock_grip
	return 1.0


func _paint_at(body: SimBody) -> void:
	if paint != null and body.alive and not finished:
		paint.stamp(body.id, body.position, body.radius * tuning.paint_width)


func _update_rest() -> void:
	for body: SimBody in bodies:
		if not body.alive:
			continue
		var speed: float = body.velocity.length()
		var stop: float = tuning.stop_speed * abilities.stop_mult(body)
		if body.at_rest:
			if speed > stop:
				body.at_rest = false
			else:
				body.velocity = Vector2.ZERO
		elif speed <= stop:
			body.velocity = Vector2.ZERO
			body.at_rest = true
			body.knocked = false
			body.flight_power = 1.0
			abilities.on_stopped(body)
			stopped.emit(body)


# --- Collisions ---------------------------------------------------------------

func _collide_bodies() -> void:
	var count: int = bodies.size()
	for i: int in count:
		var a: SimBody = bodies[i]
		if not a.alive:
			continue
		for j: int in range(i + 1, count):
			var b: SimBody = bodies[j]
			if not b.alive:
				continue
			var delta: Vector2 = b.position - a.position
			var min_dist: float = a.radius + b.radius
			var dist_sq: float = delta.length_squared()
			if dist_sq >= min_dist * min_dist:
				continue
			var dist: float = sqrt(dist_sq)
			var n: Vector2 = delta / dist if dist > 0.0001 else Vector2.RIGHT
			# Push apart, weighted by mass
			var overlap: float = min_dist - dist
			var total_mass: float = a.mass + b.mass
			a.position -= n * overlap * (b.mass / total_mass)
			b.position += n * overlap * (a.mass / total_mass)
			# Approach speed along the normal (positive = moving into each other)
			var approach: float = (a.velocity - b.velocity).dot(n)
			if approach <= 0.0:
				continue
			var s_a: float = maxf(0.0, a.velocity.dot(n))
			var s_b: float = maxf(0.0, -b.velocity.dot(n))
			var damage_speed: float = approach
			# Saw's Buzzsaw: glancing hits count as head-on
			if a.buzz_time > 0.0 or b.buzz_time > 0.0:
				damage_speed = maxf(approach, (a.velocity - b.velocity).length())
				if a.buzz_time > 0.0:
					s_a = maxf(s_a, a.velocity.length())
				if b.buzz_time > 0.0:
					s_b = maxf(s_b, b.velocity.length())
			var va: Vector2 = a.velocity
			var vb: Vector2 = b.velocity
			var bounce: float = tuning.token_bounce + 0.5 * (abilities.bounce_bonus(a) + abilities.bounce_bonus(b))
			var impulse: float = (1.0 + bounce) * approach / (1.0 / a.mass + 1.0 / b.mass)
			a.velocity -= n * (impulse / a.mass)
			b.velocity += n * (impulse / b.mass)
			_apply_impact_damage(a, b, s_a, s_b, damage_speed, a.position + n * a.radius)
			# The slower side of a real hit is the one that got knocked
			if approach > tuning.knock_speed:
				var fast: SimBody = a if s_a >= s_b else b
				var slow: SimBody = b if s_a >= s_b else a
				knock(slow)
				if crown != null:
					crown.on_hit(fast, slow)
			abilities.on_contact(a, b, va, vb, n)
			abilities.on_contact(b, a, vb, va, -n)


func _collide_static(body: SimBody) -> void:
	# A body that hasn't moved since its last check can't have hit anything new
	if body.velocity == Vector2.ZERO:
		if _settled[body.id] == body.position:
			return
		_settled[body.id] = body.position
	var r: float = body.radius
	if r != _box_radius:
		_make_boxes(r)
	var wall_bounce: float = _wall_bounce()
	for i: int in _capsule_boxes.size():
		if not _capsule_boxes[i].has_point(body.position):
			continue
		var cap: Dictionary = layout.capsules[i]
		var closest: Vector2 = Geometry2D.get_closest_point_to_segment(body.position, cap["a"], cap["b"])
		if cap.has("break") and traps.smash_through(int(cap["break"]), body, closest, r + float(cap["r"])):
			continue
		var before: Vector2 = body.velocity
		_resolve_against_point(body, closest, r + float(cap["r"]), traps.solid_bounce(cap, wall_bounce), false)
		if cap.has("trap") and body.velocity != before:
			traps.on_solid_hit(body, cap, before.length())
	for i: int in _circle_boxes.size():
		if not _circle_boxes[i].has_point(body.position):
			continue
		var circ: Dictionary = layout.circles[i]
		if circ.has("break") and traps.smash_through(int(circ["break"]), body, circ["c"], r + float(circ["r"])):
			continue
		var bounce: float = tuning.bumper_bounce if circ["bumper"] else wall_bounce
		_resolve_against_point(body, circ["c"], r + float(circ["r"]), traps.solid_bounce(circ, bounce),
			bool(circ["bumper"]), circ.has("trap"))
	var rect: Rect2 = layout.bounds
	if body.position.x < rect.position.x + r:
		_bounce_bounds(body, Vector2.RIGHT, Vector2(rect.position.x + r, body.position.y))
	elif body.position.x > rect.end.x - r:
		_bounce_bounds(body, Vector2.LEFT, Vector2(rect.end.x - r, body.position.y))
	if body.position.y < rect.position.y + r:
		_bounce_bounds(body, Vector2.DOWN, Vector2(body.position.x, rect.position.y + r))
	elif body.position.y > rect.end.y - r:
		_bounce_bounds(body, Vector2.UP, Vector2(body.position.x, rect.end.y - r))


func _make_boxes(radius: float) -> void:
	_box_radius = radius
	_capsule_boxes.clear()
	_circle_boxes.clear()
	for cap: Dictionary in layout.capsules:
		var a: Vector2 = cap["a"]
		_capsule_boxes.append(Rect2(a, Vector2.ZERO).expand(cap["b"]).grow(float(cap["r"]) + radius + 1.0))
	for circ: Dictionary in layout.circles:
		_circle_boxes.append(Rect2(circ["c"], Vector2.ZERO).grow(float(circ["r"]) + radius + 1.0))


func _resolve_against_point(body: SimBody, point: Vector2, min_dist: float, bounce: float, bumper: bool, limited: bool = false) -> void:
	var delta: Vector2 = body.position - point
	var dist_sq: float = delta.length_squared()
	if dist_sq >= min_dist * min_dist:
		return
	var dist: float = sqrt(dist_sq)
	var n: Vector2 = delta / dist if dist > 0.0001 else Vector2.UP
	body.position = point + n * min_dist
	var vn: float = body.velocity.dot(n)
	if vn < 0.0:
		var before: float = body.velocity.length()
		body.velocity -= (1.0 + bounce + abilities.bounce_bonus(body)) * vn * n
		if limited:  # a crystal never pushes a token past a full-power launch
			body.velocity = body.velocity.limit_length(maxf(before, traps.speed_ceiling(body)))
		_on_static_hit(body, point + n * (min_dist - body.radius), n, -vn, bumper)


func _bounce_bounds(body: SimBody, n: Vector2, corrected: Vector2) -> void:
	body.position = corrected
	var vn: float = body.velocity.dot(n)
	if vn < 0.0:
		body.velocity -= (1.0 + _wall_bounce() + abilities.bounce_bonus(body)) * vn * n
		_on_static_hit(body, body.position - n * body.radius, n, -vn, false)


## Wall bounciness for this arena: the tuning value scaled by the arena, never above 0.98.
func _wall_bounce() -> float:
	return minf(tuning.wall_bounce * layout.wall_bounce_scale, 0.98)


func _on_static_hit(body: SimBody, point: Vector2, n: Vector2, speed: float, bumper: bool) -> void:
	body.flight_bounces += 1
	wall_hit.emit(body, point, n, speed, bumper)
	abilities.on_static_hit(body, point)
	if tuning.wall_damage > 0.0 and not finished:
		var dmg: float = impact_damage(speed) * tuning.wall_damage * 0.5 * damage_mult
		if dmg > 0.0:
			body.health -= dmg
			body.damage_taken += dmg


# --- Damage -------------------------------------------------------------------

## Total damage produced by a collision with this head-on speed (GAME_DESIGN §4).
func impact_damage(normal_speed: float) -> float:
	if normal_speed <= tuning.min_damage_speed:
		return 0.0
	return tuning.damage_scale * pow((normal_speed - tuning.min_damage_speed) / 100.0, tuning.damage_exponent)


func _apply_impact_damage(a: SimBody, b: SimBody, s_a: float, s_b: float, approach: float, point: Vector2) -> void:
	var base: float = impact_damage(approach) if not finished else 0.0
	var dmg_a: float = 0.0
	var dmg_b: float = 0.0
	if base > 0.0:
		var attack_total: float = s_a + s_b
		var frac_a: float = 0.5 if attack_total < 1.0 else s_a / attack_total
		var adv: float = tuning.attacker_advantage
		var total_mass: float = a.mass + b.mass
		dmg_b = base * lerpf(0.5, frac_a, adv) * (2.0 * a.mass / total_mass) * a.power_mult * a.flight_power * abilities.hit_bonus(a, b)
		dmg_a = base * lerpf(0.5, 1.0 - frac_a, adv) * (2.0 * b.mass / total_mass) * b.power_mult * b.flight_power * abilities.hit_bonus(b, a)
		_deal(b, a, dmg_b)
		_deal(a, b, dmg_a)
		abilities.on_damage_exchanged(a, b, dmg_a, dmg_b, point)
	impact.emit(a, b, point, approach, dmg_a, dmg_b)


## Damage from an ability (not a collision). Counts toward stats and KOs.
func deal_ability_damage(victim: SimBody, attacker: SimBody, amount: float) -> void:
	if victim == null or attacker == null or not victim.alive or finished:
		return
	_deal(victim, attacker, amount)


func _deal(victim: SimBody, attacker: SimBody, amount: float) -> void:
	amount *= abilities.taken_mult(victim) * damage_mult
	if amount <= 0.0:
		return
	victim.health -= amount
	victim.damage_taken += amount
	attacker.damage_dealt += amount
	abilities.on_damage(victim, attacker, amount)
	attacker.biggest_hit = maxf(attacker.biggest_hit, amount)
	var bank: bool = attacker.flight_bounces > 0 and not attacker.at_rest
	if amount >= 1.0:
		attacker.hits_landed += 1
		if bank:
			attacker.bank_hits += 1
	_last_hitter[victim.id] = attacker.id
	_last_hit_bank[victim.id] = bank


func _resolve_eliminations() -> void:
	if finished:
		return
	var newly_out: Array[SimBody] = []
	for body: SimBody in bodies:
		if body.alive and body.health <= 0.0:
			newly_out.append(body)
	if newly_out.is_empty():
		return
	var remaining: int = alive_bodies().size() - newly_out.size()
	if remaining == 0:
		# Everyone left went down in the same instant (usually a mutual KO in a
		# head-on hit). No draws (D-021): the one with the most health left
		# before going under, i.e. who took the smaller overkill, survives on 1 HP.
		var saved: SimBody = _tiebreak(newly_out)
		if saved != null:
			saved.health = 1.0
			newly_out.erase(saved)
			remaining = 1
	for body: SimBody in newly_out:
		body.health = 0.0
		body.alive = false
		body.velocity = Vector2.ZERO
		body.eliminated_at = time
		body.placement = remaining + 1
		var by: SimBody = get_body(_last_hitter.get(body.id, -1))
		if by != null and by != body:
			by.eliminations += 1
			abilities.on_knockout(by)
			by.flight_kos += 1
			by.best_flight_kos = maxi(by.best_flight_kos, by.flight_kos)
			if _last_hit_bank.get(body.id, false):
				by.bank_kos += 1
		eliminated.emit(body, by)
		if crown != null:
			crown.on_out(body, by)
	if remaining <= 1:
		finished = true
		running = false
		var survivors: Array[SimBody] = alive_bodies()
		winner = survivors[0] if survivors.size() == 1 else null
		if winner != null:
			winner.placement = 1
		match_over.emit(winner)


## Picks who survives a simultaneous final KO: highest health (smallest
## overkill), then most damage dealt, then most eliminations. Null only if
## the leaders are equal on all three, which is the one remaining draw.
func _tiebreak(candidates: Array[SimBody]) -> SimBody:
	var ranked: Array[SimBody] = candidates.duplicate()
	ranked.sort_custom(_ranks_above)
	if ranked.size() > 1 and not _ranks_above(ranked[0], ranked[1]):
		return null
	return ranked[0]


func _ranks_above(x: SimBody, y: SimBody) -> bool:
	if not is_equal_approx(x.health, y.health):
		return x.health > y.health
	if not is_equal_approx(x.damage_dealt, y.damage_dealt):
		return x.damage_dealt > y.damage_dealt
	return x.eliminations > y.eliminations


## When time runs out, survivors are ranked by floor coverage (Capture) or time
## with the crown (Crown Rush), then health. Only an exact tie on both is a draw.
## Crown Rush also ends as soon as somebody has held the crown long enough.
func _check_time_limit() -> void:
	if finished or not running or time_limit <= 0.0:
		return
	var crowned: bool = crown != null and crown.holder_body() != null and crown.time_to_goal(crown.holder_body()) <= 0.0
	if match_time < time_limit and not crowned:
		return
	finished = true
	running = false
	var survivors: Array[SimBody] = alive_bodies()
	survivors.sort_custom(_points_rank_above)
	for i: int in survivors.size():
		survivors[i].placement = i + 1
	winner = null
	if survivors.size() == 1 or (survivors.size() > 1 and _points_rank_above(survivors[0], survivors[1])):
		winner = survivors[0]
	match_over.emit(winner)


func _points_rank_above(x: SimBody, y: SimBody) -> bool:
	if crown != null and not is_equal_approx(x.crown_time, y.crown_time):
		return x.crown_time > y.crown_time
	var cx: int = paint.cells_owned(x.id) if paint != null else 0
	var cy: int = paint.cells_owned(y.id) if paint != null else 0
	if cx != cy:
		return cx > cy
	return x.health > y.health and not is_equal_approx(x.health, y.health)


# --- Queries (used by aim preview and bots) ------------------------------------

## Sweeps a circle of `radius` from `from` along `dir`. Returns
## {"hit": bool, "point": Vector2 (circle centre at contact), "normal": Vector2, "distance": float, "body": SimBody}.
## With `use_traps`, a sweep that rolls onto an open vortex carries on from its
## partner, and the result also has "via": [entry point, exit point].
func cast_circle(from: Vector2, dir: Vector2, max_dist: float, radius: float, ignore: SimBody = null, hit_bodies: bool = true, use_traps: bool = true) -> Dictionary:
	var d: Vector2 = dir.normalized()
	var travelled: float = 0.0
	var prev: Vector2 = from
	var origin: Vector2 = from
	var via: Array[Vector2] = []
	# Starting on a pad does not trigger it, and one trip closes the pair
	var vortexes: bool = use_traps and not traps.list.is_empty() and traps.open_vortex_at(from) < 0
	var near: Array = _near_sweep(from, from + d * max_dist, radius, ignore, hit_bodies)
	vortexes = vortexes and traps.vortex_near(from, from + d * max_dist)
	var low: Vector2 = layout.bounds.position + Vector2(radius, radius)
	var high: Vector2 = layout.bounds.end - Vector2(radius, radius)
	while travelled < max_dist:
		travelled = minf(travelled + CAST_STEP, max_dist)
		var p: Vector2 = origin + d * travelled
		if not near.is_empty() or p.x < low.x or p.x > high.x or p.y < low.y or p.y > high.y:
			var hit: Dictionary = _overlap_at(p, radius, near)
			if not hit.is_empty():
				hit["point"] = prev
				hit["distance"] = maxf(0.0, travelled - CAST_STEP)
				hit["hit"] = true
				if not via.is_empty():
					hit["via"] = via
				return hit
		prev = p
		if vortexes:
			var index: int = traps.open_vortex_at(p)
			if index >= 0:
				vortexes = false
				var out: Vector2 = traps.exit_point(index, p)
				via = [p, out]
				origin += out - p
				prev = out
				near = _near_sweep(origin, origin + d * max_dist, radius, ignore, hit_bodies)
	var miss: Dictionary = {"hit": false, "point": origin + d * max_dist, "normal": Vector2.ZERO, "distance": max_dist, "body": null}
	if not via.is_empty():
		miss["via"] = via
	return miss


## Everything a sweep from `a` to `b` could touch, in the order it is checked: the
## solids (dictionaries), then the bodies. Leaves the steps along it little to do.
func _near_sweep(a: Vector2, b: Vector2, radius: float, ignore: SimBody, hit_bodies: bool) -> Array:
	var out: Array = []
	for cap: Dictionary in layout.capsules:
		var ends: PackedVector2Array = Geometry2D.get_closest_points_between_segments(a, b, cap["a"], cap["b"])
		if ends[0].distance_to(ends[1]) < radius + float(cap["r"]) + 1.0:
			out.append(cap)
	for circ: Dictionary in layout.circles:
		var c: Vector2 = circ["c"]
		if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) < radius + float(circ["r"]) + 1.0:
			out.append(circ)
	if hit_bodies:
		for body: SimBody in bodies:
			if body == ignore or not body.alive:
				continue
			if body.position.distance_to(Geometry2D.get_closest_point_to_segment(body.position, a, b)) < radius + body.radius + 1.0:
				out.append(body)
	return out


## What a sweep reports for a solid; empty if it has been smashed. "break" is
## there for breakables: their index in the traps list.
func _solid_hit(solid: Dictionary, away: Vector2) -> Dictionary:
	if not solid.has("break"):
		return {"normal": away.normalized(), "body": null}
	if traps.is_broken(int(solid["break"])):
		return {}
	return {"normal": away.normalized(), "body": null, "break": int(solid["break"])}


func _overlap_at(p: Vector2, radius: float, near: Array) -> Dictionary:
	var rect: Rect2 = layout.bounds
	if p.x < rect.position.x + radius:
		return {"normal": Vector2.RIGHT, "body": null}
	if p.x > rect.end.x - radius:
		return {"normal": Vector2.LEFT, "body": null}
	if p.y < rect.position.y + radius:
		return {"normal": Vector2.DOWN, "body": null}
	if p.y > rect.end.y - radius:
		return {"normal": Vector2.UP, "body": null}
	for thing: Variant in near:
		if thing is SimBody:
			var b: SimBody = thing
			if p.distance_to(b.position) < radius + b.radius:
				return {"normal": (p - b.position).normalized(), "body": b}
			continue
		var solid: Dictionary = thing
		var c: Vector2 = solid["c"] if solid.has("c") else Geometry2D.get_closest_point_to_segment(p, solid["a"], solid["b"])
		if p.distance_to(c) < radius + float(solid["r"]):
			var found: Dictionary = _solid_hit(solid, p - c)
			if not found.is_empty():
				return found
	return {}
