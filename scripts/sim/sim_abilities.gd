class_name SimAbilities
extends RefCounted
## Signature abilities (docs/CHARACTERS.md, D-022). Part of the simulation:
## SimWorld calls the hooks below; nothing here reads input or touches nodes.
## Live area effects are kept in `zones` so presentation can draw them.

## Fire trail and current points are dropped this far apart.
const TRAIL_SPACING: float = 40.0

var world: SimWorld
## Each zone: {"kind": String, "pos": Vector2, "radius": float, "time": float,
## "life": float, "owner": int, "dir": Vector2}. kind is fire, acid, well, cloud or current.
var zones: Array[Dictionary] = []

var _trail_from: Dictionary = {}  # body id -> last trail drop position


func _init(p_world: SimWorld) -> void:
	world = p_world


func _t() -> AbilityTuning:
	return world.tuning.abilities


func enabled() -> bool:
	return world.tuning.abilities_enabled


# --- Triggering -------------------------------------------------------------------

func can_use(body: SimBody) -> bool:
	if not enabled() or body == null or not body.alive or not world.running or world.finished:
		return false
	if not body.ability_ready() or body.armed:
		return false
	match CharacterAbility.trigger(body.character_id):
		CharacterAbility.ARMED:
			return body.at_rest
		CharacterAbility.FLIGHT:
			return not body.at_rest
	return true


func use(body: SimBody) -> bool:
	if not can_use(body):
		return false
	body.ability_wait = body.ability_cooldown
	body.abilities_used += 1
	var t: AbilityTuning = _t()
	match body.character_id:
		"dash":
			var top: float = world.tuning.max_launch_speed * body.launch_mult * t.nitro_speed
			var dir: Vector2 = body.velocity.normalized()
			body.velocity = dir * maxf(body.velocity.length(), top)
			world.ability_effect.emit("nitro", body, null, body.position)
		"spike":
			body.shell_time = t.spike_time
		"toxic":
			_add_zone("acid", body.position, t.acid_radius, t.acid_time, body)
		"robo":
			body.repair_left = t.repair_amount
		"boom":
			_blast(body, t.boom_radius, t.boom_push, t.boom_damage, 0.0)
			var self_hit: float = minf(t.boom_self_damage, body.health - 1.0)
			if self_hit > 0.0:
				body.health -= self_hit
				body.damage_taken += self_hit
			world.ability_effect.emit("boom", body, null, body.position)
		"magnet":
			if body.at_rest:
				_blast(body, t.repel_radius, t.repel_push, 0.0, 0.0)
				world.ability_effect.emit("repel", body, null, body.position)
			else:
				var target: SimBody = _nearest_enemy(body, body.position, t.attract_range, null)
				if target != null:
					target.attract_time = t.attract_time
					target.attract_by = body.id
				world.ability_effect.emit("attract", body, target, body.position)
		"saw":
			body.buzz_time = t.buzz_time
		"quake":
			_blast(body, t.quake_radius, t.quake_push, 0.0, t.quake_stun)
			world.ability_effect.emit("quake", body, null, body.position)
		"spore":
			_add_zone("cloud", body.position, t.cloud_radius, t.cloud_time, body)
		"void":
			var from: Vector2 = body.position
			var cast: Dictionary = world.cast_circle(from, body.velocity, t.blink_distance, body.radius, body, false)
			body.position = cast["point"]
			world.ability_effect.emit("blink", body, null, from)
		_:
			# Armed abilities: the next launch carries the effect
			body.armed = true
	world.ability_used.emit(body)
	return true


# --- Hooks from SimWorld ------------------------------------------------------------

func on_launch(body: SimBody) -> void:
	body.flight_effect = body.armed
	body.armed = false
	if body.flight_effect:
		_trail_from[body.id] = body.position
		if body.character_id == "shadow":
			body.vanish_time = _t().vanish_time


func on_moved(body: SimBody) -> void:
	if not body.flight_effect or not (body.character_id == "blaze" or body.character_id == "tide"):
		return
	var last: Vector2 = _trail_from.get(body.id, body.position)
	if body.position.distance_to(last) < TRAIL_SPACING:
		return
	_trail_from[body.id] = body.position
	var t: AbilityTuning = _t()
	if body.character_id == "blaze":
		_add_zone("fire", body.position, t.fire_radius, t.fire_life, body)
	else:
		var z: Dictionary = _add_zone("current", body.position, t.current_radius, t.current_life, body)
		z["dir"] = (body.position - last).normalized()


func on_stopped(body: SimBody) -> void:
	if body.flight_effect and body.character_id == "gravity":
		var t: AbilityTuning = _t()
		_add_zone("well", body.position, t.well_radius, t.well_time, body)
		world.ability_effect.emit("well", body, null, body.position)
	body.flight_effect = false


## `x` touched `y`; vx and vy are their velocities just before the bounce.
func on_contact(x: SimBody, y: SimBody, vx: Vector2, vy: Vector2, n: Vector2) -> void:
	if not x.flight_effect or x.at_rest:
		return
	var t: AbilityTuning = _t()
	match x.character_id:
		"rammer":
			x.velocity = vx * t.stampede_keep
			world.ability_effect.emit("stampede", x, y, x.position + n * x.radius)
		"volt":
			var target: SimBody = _nearest_enemy(x, y.position, t.chain_range, y)
			if target != null:
				world.deal_ability_damage(target, x, t.chain_damage)
				target.stun_time = maxf(target.stun_time, t.chain_stun)
			world.ability_effect.emit("chain", y, target, y.position)
		"frost":
			y.freeze_time = t.freeze_time
			world.ability_effect.emit("freeze", x, y, y.position)
		"champ":
			y.velocity += (y.velocity - vy) * (t.slam_knockback - 1.0)
			y.slam_time = t.slam_window
			y.slam_by = x.id
			world.ability_effect.emit("slam", x, y, y.position)
		"shadow":
			pass  # the bonus is applied in hit_bonus; the hit reveals Shadow
		_:
			return  # trails and wells are not spent by a hit
	x.flight_effect = false
	x.vanish_time = 0.0


func on_static_hit(body: SimBody, point: Vector2) -> void:
	if body.slam_time > 0.0 and body.slam_by >= 0:
		var champ: SimBody = world.get_body(body.slam_by)
		body.slam_time = 0.0
		body.slam_by = -1
		if champ != null:
			world.deal_ability_damage(body, champ, _t().slam_wall_damage)
			world.ability_effect.emit("slam_wall", champ, body, point)


## Extra damage multiplier for hits landed by `attacker` (Shadow's first hit from Vanish).
func hit_bonus(attacker: SimBody) -> float:
	if attacker.character_id == "shadow" and attacker.flight_effect and attacker.vanish_time > 0.0:
		return 1.0 + _t().vanish_bonus
	return 1.0


func on_damage_exchanged(a: SimBody, b: SimBody, dmg_a: float, dmg_b: float, point: Vector2) -> void:
	_reflect(a, b, dmg_a, point)
	_reflect(b, a, dmg_b, point)


## Spike Shell: `spiky` took `amount` from `hitter`; part of it goes back.
func _reflect(spiky: SimBody, hitter: SimBody, amount: float, point: Vector2) -> void:
	if spiky.shell_time <= 0.0 or amount <= 0.0:
		return
	var t: AbilityTuning = _t()
	world.deal_ability_damage(hitter, spiky, amount * t.spike_reflect)
	var away: Vector2 = (hitter.position - spiky.position).normalized()
	hitter.velocity += away * t.spike_push
	world.ability_effect.emit("spikes", spiky, hitter, point)


func on_damage(victim: SimBody, attacker: SimBody, amount: float) -> void:
	if amount >= 1.0:
		victim.repair_left = 0.0  # Robo's repair stops when hit
	if attacker != victim and not attacker.armed:
		attacker.ability_wait = maxf(0.0, attacker.ability_wait - amount * _t().charge_per_damage)


## Floor grip multiplier: frozen bodies slide, acid slows.
func grip_mult(body: SimBody) -> float:
	var g: float = 1.0
	if body.freeze_time > 0.0:
		g *= _t().freeze_grip
	for z: Dictionary in zones:
		if z["kind"] == "acid" and z["owner"] != body.id and _inside(body, z):
			g *= _t().acid_grip
			break
	return g


## Launch power multiplier (Spore's cloud weakens enemies inside it).
func launch_power_mult(body: SimBody) -> float:
	return _t().cloud_power if in_enemy_zone(body, "cloud") else 1.0


func in_enemy_zone(body: SimBody, kind: String) -> bool:
	if not enabled():
		return false
	for z: Dictionary in zones:
		if z["kind"] == kind and z["owner"] != body.id and _inside(body, z):
			return true
	return false


# --- Per-step update ------------------------------------------------------------------

func step(dt: float) -> void:
	var t: AbilityTuning = _t()
	for body: SimBody in world.bodies:
		if not body.alive:
			continue
		if not body.armed:
			body.ability_wait = maxf(0.0, body.ability_wait - dt)
		body.shell_time = maxf(0.0, body.shell_time - dt)
		body.vanish_time = maxf(0.0, body.vanish_time - dt)
		body.stun_time = maxf(0.0, body.stun_time - dt)
		body.freeze_time = maxf(0.0, body.freeze_time - dt)
		body.slam_time = maxf(0.0, body.slam_time - dt)
		if body.repair_left > 0.0:
			var heal: float = minf(body.repair_left, t.repair_amount / t.repair_time * dt)
			body.repair_left -= heal
			body.health = minf(body.max_health, body.health + heal)
		if body.burn_time > 0.0:
			body.burn_time = maxf(0.0, body.burn_time - dt)
			world.deal_ability_damage(body, world.get_body(body.burn_by), t.burn_dps * dt)
		if body.buzz_time > 0.0:
			body.buzz_time = maxf(0.0, body.buzz_time - dt)
			_grind(body, t.grind_dps * dt * body.power_mult)
		if body.attract_time > 0.0:
			body.attract_time = maxf(0.0, body.attract_time - dt)
			var magnet: SimBody = world.get_body(body.attract_by)
			if magnet != null and magnet.alive:
				_pull(body, magnet.position, t.attract_pull, t.attract_drift, dt)
	_step_zones(dt)


func _step_zones(dt: float) -> void:
	var t: AbilityTuning = _t()
	for i: int in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["time"] = float(z["time"]) - dt
		if z["time"] <= 0.0:
			zones.remove_at(i)
			continue
		var owner: SimBody = world.get_body(z["owner"])
		for body: SimBody in world.bodies:
			if not body.alive or not _inside(body, z):
				continue
			var mine: bool = body.id == z["owner"]
			match z["kind"]:
				"fire":
					if not mine:
						body.burn_time = t.burn_time
						body.burn_by = z["owner"]
				"acid":
					if not mine:
						world.deal_ability_damage(body, owner, t.acid_dps * dt)
				"cloud":
					if mine:
						body.health = minf(body.max_health, body.health + t.cloud_heal * dt)
				"well":
					if not mine:
						_pull(body, z["pos"], t.well_pull, t.well_drift, dt)
				"current":
					if not mine:
						_push_along(body, z["dir"], t.current_push, t.current_drift, dt)


# --- Helpers ----------------------------------------------------------------------------

func _add_zone(kind: String, pos: Vector2, radius: float, life: float, owner: SimBody) -> Dictionary:
	var z: Dictionary = {"kind": kind, "pos": pos, "radius": radius, "time": life, "life": life,
		"owner": owner.id, "dir": Vector2.ZERO}
	zones.append(z)
	return z


func _inside(body: SimBody, z: Dictionary) -> bool:
	var reach: float = float(z["radius"])
	if z["kind"] == "fire" or z["kind"] == "current":
		reach += body.radius * 0.5
	return body.position.distance_squared_to(z["pos"]) < reach * reach


## Moving bodies are accelerated toward `target`; stopped ones drift and can still launch.
func _pull(body: SimBody, target: Vector2, accel: float, drift: float, dt: float) -> void:
	var to: Vector2 = target - body.position
	if to.length() < body.radius * 0.5:
		return
	_push_along(body, to.normalized(), accel, drift, dt)


func _push_along(body: SimBody, dir: Vector2, accel: float, drift: float, dt: float) -> void:
	if body.at_rest:
		body.position += dir * drift * dt
	else:
		body.velocity += dir * accel * dt


## Pushes (and optionally damages and stuns) everyone around `source`.
func _blast(source: SimBody, radius: float, push: float, damage: float, stun: float) -> void:
	for other: SimBody in world.bodies:
		if other == source or not other.alive:
			continue
		var delta: Vector2 = other.position - source.position
		var reach: float = radius + other.radius
		var dist: float = delta.length()
		if dist >= reach:
			continue
		var away: Vector2 = delta / dist if dist > 0.01 else Vector2.RIGHT
		var falloff: float = lerpf(1.0, 0.5, dist / reach)
		other.velocity += away * push * falloff / other.mass
		other.at_rest = false
		if damage > 0.0:
			world.deal_ability_damage(other, source, damage)
		if stun > 0.0:
			other.stun_time = maxf(other.stun_time, stun)


func _grind(saw: SimBody, amount: float) -> void:
	for other: SimBody in world.bodies:
		if other == saw or not other.alive:
			continue
		if saw.position.distance_to(other.position) < saw.radius + other.radius + 6.0:
			world.deal_ability_damage(other, saw, amount)


func _nearest_enemy(me: SimBody, from: Vector2, max_range: float, exclude: SimBody) -> SimBody:
	var best: SimBody = null
	var best_d: float = max_range
	for other: SimBody in world.bodies:
		if other == me or other == exclude or not other.alive:
			continue
		var d: float = from.distance_to(other.position)
		if d < best_d:
			best_d = d
			best = other
	return best
