class_name SimAbilities
extends RefCounted
## Signature abilities (docs/CHARACTERS.md, D-022). Part of the simulation:
## SimWorld calls the hooks below; nothing here reads input or touches nodes.
## Live area effects are kept in `zones` so presentation can draw them.

## Fire trail and current points are dropped this far apart.
const TRAIL_SPACING: float = 40.0

var world: SimWorld
## Each zone: {"kind": String, "pos": Vector2, "radius": float, "time": float,
## "life": float, "owner": int, "dir": Vector2, "target": int}. kind is fire, acid,
## leak (Toxic's waste puddles), well, cloud, current, bramble, swarm (chases "target") or strike (explodes when time runs out).
var zones: Array[Dictionary] = []

var _trail_from: Dictionary = {}  # body id -> last trail drop position
var _trail_clock: float = 0.0
## Wizard keeps this many positions, one every TRAIL_STEP seconds.
const TRAIL_STEP: float = 0.1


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
	# Every ability can be tapped at any time (D-031): armed ones tapped mid-flight
	# power up the current flight, flight ones tapped while stopped fire on launch.
	return body.ability_ready() and not body.armed


## `next_shot`: the player is lining up a launch, so a launch or flight ability
## waits for that one instead of being spent on the roll before it (D-100).
func use(body: SimBody, next_shot: bool = false) -> bool:
	if not can_use(body):
		return false
	body.ability_wait = body.ability_cooldown
	body.abilities_used += 1
	var t: AbilityTuning = _t()
	var trigger: int = CharacterAbility.trigger(body.character_id)
	if trigger == CharacterAbility.FLIGHT:
		if body.at_rest or next_shot:
			body.armed = true  # goes off the moment you launch
		else:
			_fire_flight(body)
		world.ability_used.emit(body)
		return true
	if trigger == CharacterAbility.ARMED and not body.at_rest and not next_shot:
		# Already flying: this flight carries the effect straight away
		_start_flight_effect(body)
		world.ability_used.emit(body)
		return true
	match body.character_id:
		"spike":
			body.shell_time = t.spike_time
		"toxic":
			_add_zone("acid", body.position, t.acid_radius, t.acid_time, body)
			body.leak_time = t.leak_time
			_trail_from[body.id] = body.position
		"robo":
			body.repair_left = t.repair_amount
		"boom":
			# Every rival caught after the first gives health back (D-060)
			var extra: int = _enemies_in_reach(body, t.boom_radius) - 1
			_blast(body, t.boom_radius, t.boom_push, t.boom_damage, 0.0)
			if extra > 0:
				body.health = minf(body.max_health, body.health + t.boom_crowd_heal * extra)
			var self_hit: float = minf(t.boom_self_damage, body.health - 1.0)
			if self_hit > 0.0:
				body.health -= self_hit
				body.damage_taken += self_hit
			world.ability_effect.emit("boom", body, null, body.position)
		"magnet":
			if body.at_rest:
				_blast(body, t.repel_radius, t.repel_push, t.repel_damage, 0.0)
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
			_blast(body, t.quake_radius, t.quake_push, t.quake_damage, t.quake_stun)
			world.ability_effect.emit("quake", body, null, body.position)
		"spore":
			_add_zone("cloud", body.position, t.cloud_radius, t.cloud_time, body)
		"storm":
			body.glide_time = t.tailwind_time
		"thorn":
			_add_zone("bramble", body.position, t.bramble_radius, t.bramble_time, body)
		"disco":
			body.groove_time = t.groove_time
		"draco":
			body.scales_time = t.scales_time
		"jester":
			var other: SimBody = _nearest_enemy(body, body.position, t.swap_range, null)
			if other != null:
				var here: Vector2 = body.position
				body.position = other.position
				other.position = here
				body.steady = 1.0  # lands ready to hit (D-046)
				other.stun_time = maxf(other.stun_time, t.swap_stun)
				world.ability_effect.emit("swap", body, other, here)
		"candy":
			body.gum_time = t.gum_time
		"alien":
			var held: SimBody = _nearest_enemy(body, body.position, t.beam_range, null)
			if held != null:
				held.velocity = Vector2.ZERO
				held.stun_time = maxf(held.stun_time, t.beam_time)
				world.deal_ability_damage(held, body, t.beam_damage)
			world.ability_effect.emit("beam", body, held, body.position)
		"knight":
			if body.bulwark_time <= 0.0:
				body.base_mass = body.mass
				body.mass = body.base_mass * t.bulwark_mass
			body.bulwark_time = t.bulwark_time
		"hive":
			var prey: SimBody = _nearest_enemy(body, body.position, 99999.0, null)
			var swarm: Dictionary = _add_zone("swarm", body.position, t.swarm_radius, t.swarm_time, body)
			swarm["target"] = prey.id if prey != null else -1
		"chilli":
			body.hot_time = t.hot_time
		"wizard":
			var from2: Vector2 = body.position
			if not body.trail.is_empty():
				body.position = body.trail[0]
			body.velocity = Vector2.ZERO
			body.at_rest = true
			body.steady = 1.0  # back in time, back in balance (D-046)
			body.health = minf(body.max_health, body.health + t.rewind_heal)
			body.flight_effect = false
			body.trail.clear()
			world.ability_effect.emit("rewind", body, null, from2)
		"target":
			var aim: SimBody = _nearest_enemy(body, body.position, t.strike_range, null, true)
			if aim != null:
				_add_zone("strike", aim.position, t.strike_radius, t.strike_fuse, body)
		"shark":
			body.frenzy_time = t.frenzy_time
		_:
			# Armed abilities: the next launch carries the effect
			body.armed = true
	world.ability_used.emit(body)
	return true


# --- Hooks from SimWorld ------------------------------------------------------------

func on_launch(body: SimBody) -> void:
	var was_armed: bool = body.armed
	body.armed = false
	body.flight_effect = false
	if not was_armed:
		return
	if CharacterAbility.trigger(body.character_id) == CharacterAbility.FLIGHT:
		_fire_flight(body)
	else:
		_start_flight_effect(body)


## Armed abilities: this flight carries the effect.
func _start_flight_effect(body: SimBody) -> void:
	body.flight_effect = true
	_trail_from[body.id] = body.position
	if body.character_id == "shadow":
		body.vanish_time = _t().vanish_time
	elif body.character_id == "steam":
		body.velocity *= _t().overpressure_boost
		world.ability_effect.emit("overpressure", body, null, body.position)


## Nitro, Blink and Swerve: act on the current flight.
func _fire_flight(body: SimBody) -> void:
	var t: AbilityTuning = _t()
	body.flight_power = 1.0  # a rushed launch still hits at full strength (D-046)
	match body.character_id:
		"dash":
			var top: float = world.tuning.max_launch_speed * body.launch_mult * t.nitro_speed
			var dir: Vector2 = body.velocity.normalized()
			body.velocity = dir * maxf(body.velocity.length(), top)
			body.flight_power = t.nitro_power
			world.ability_effect.emit("nitro", body, null, body.position)
		"void":
			var from: Vector2 = body.position
			var cast: Dictionary = world.cast_circle(from, body.velocity, t.blink_distance, body.radius, body, false, false)
			body.position = cast["point"]
			body.flight_power = t.blink_power
			world.ability_effect.emit("blink", body, null, from)
		"biker":
			var mark: SimBody = _nearest_enemy(body, body.position, t.swerve_range, null, true)
			if mark != null:
				body.velocity = (mark.position - body.position).normalized() * body.velocity.length()
				body.flight_power = t.swerve_power
			world.ability_effect.emit("swerve", body, mark, body.position)


func on_moved(body: SimBody) -> void:
	if body.leak_time > 0.0:
		var from: Vector2 = _trail_from.get(body.id, body.position)
		if body.position.distance_to(from) >= TRAIL_SPACING * 1.6:
			_trail_from[body.id] = body.position
			_add_zone("leak", body.position, _t().leak_radius, _t().leak_life, body)
		return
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


## A vortex moved the body: start its trail afresh so it does not span the arena.
func on_teleported(body: SimBody) -> void:
	_trail_from[body.id] = body.position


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
			# Nobody else in range (always so in a duel): the bolt stays in the one it hit
			var target: SimBody = _nearest_enemy(x, y.position, t.chain_range, y)
			var struck: SimBody = target if target != null else y
			var share: float = 1.0 if target != null else t.chain_solo
			world.deal_ability_damage(struck, x, t.chain_damage * share)
			struck.stun_time = maxf(struck.stun_time, t.chain_stun * share)
			world.ability_effect.emit("chain", y, target, y.position)
		"frost":
			y.freeze_time = t.freeze_time
			world.ability_effect.emit("freeze", x, y, y.position)
		"champ":
			y.velocity += (y.velocity - vy) * (t.slam_knockback - 1.0)
			y.slam_time = t.slam_window
			y.slam_by = x.id
			world.ability_effect.emit("slam", x, y, y.position)
		"pharaoh":
			y.curse_time = t.curse_time
			world.ability_effect.emit("curse", x, y, y.position)
		"shadow", "shogun":
			# Bonus damage is in hit_bonus; the signal is only for presentation
			if x.character_id == "shogun" or x.vanish_time > 0.0:
				world.ability_effect.emit("iaido" if x.character_id == "shogun" else "ambush", x, y, x.position + n * x.radius)
		"fang":
			pass  # heal in on_damage_exchanged; the hit spends it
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


## Damage multiplier for a hit `attacker` lands on `victim`.
func hit_bonus(attacker: SimBody, victim: SimBody) -> float:
	var t: AbilityTuning = _t()
	var m: float = 1.0
	if attacker.flight_effect and not attacker.at_rest:
		if attacker.character_id == "shadow" and attacker.vanish_time > 0.0:
			m *= 1.0 + t.vanish_bonus
		elif attacker.character_id == "shogun":
			m *= 1.0 + t.iaido_bonus
		elif attacker.character_id == "rammer":
			m *= 1.0 + t.stampede_bonus
	if attacker.glide_time > 0.0:
		m *= 1.0 + t.tailwind_bonus
	if attacker.frenzy_time > 0.0 and victim.health_ratio() < t.frenzy_threshold:
		m *= 1.0 + t.frenzy_bonus
	if attacker.curse_time > 0.0:
		m *= t.curse_mult
	return m


## Damage multiplier for anything `victim` takes (Dragon Scales, Bubblegum, Buzzsaw, Overpressure).
func taken_mult(victim: SimBody) -> float:
	var m: float = 1.0
	if victim.scales_time > 0.0:
		m *= _t().scales_mult
	if victim.gum_time > 0.0:
		m *= _t().gum_mult
	if victim.buzz_time > 0.0:
		m *= _t().buzz_mult
	if victim.character_id == "steam" and victim.flight_effect:
		m *= _t().overpressure_mult
	return m


## Extra bounciness (Bubblegum).
func bounce_bonus(body: SimBody) -> float:
	return _t().gum_bounce if body.gum_time > 0.0 else 0.0


## Stop threshold multiplier (Hot Feet stops sooner).
func stop_mult(body: SimBody) -> float:
	return _t().hot_stop if body.hot_time > 0.0 else 1.0


## How fast a token settles for steady power (Hot Feet settles faster).
func steady_rate(body: SimBody) -> float:
	return _t().hot_steady if body.hot_time > 0.0 else 1.0


## Disco's Groove bends launches made near a grooving Disco.
func bend_launch(body: SimBody, dir: Vector2) -> Vector2:
	if not enabled():
		return dir
	var t: AbilityTuning = _t()
	for other: SimBody in world.bodies:
		if other != body and other.alive and other.groove_time > 0.0 \
				and other.position.distance_to(body.position) < t.groove_radius + body.radius:
			return dir.rotated(deg_to_rad(world.rng.randf_range(-t.groove_bend, t.groove_bend)))
	return dir


func on_damage_exchanged(a: SimBody, b: SimBody, dmg_a: float, dmg_b: float, point: Vector2) -> void:
	_reflect(a, b, dmg_a, point)
	_reflect(b, a, dmg_b, point)
	_bloodbite(a, dmg_b)
	_bloodbite(b, dmg_a)


## Fang heals from the first hit of an armed launch.
func _bloodbite(fang: SimBody, dealt: float) -> void:
	if fang.character_id == "fang" and fang.flight_effect and not fang.at_rest and dealt > 0.0:
		fang.health = minf(fang.max_health, fang.health + dealt * _t().bloodbite_heal)
		world.ability_effect.emit("bloodbite", fang, null, fang.position)


## Spike Shell: `spiky` took `amount` from `hitter`; part of it goes back.
func _reflect(spiky: SimBody, hitter: SimBody, amount: float, point: Vector2) -> void:
	if spiky.shell_time <= 0.0 or amount <= 0.0:
		return
	var t: AbilityTuning = _t()
	world.deal_ability_damage(hitter, spiky, amount * t.spike_reflect)
	var away: Vector2 = (hitter.position - spiky.position).normalized()
	hitter.velocity += away * t.spike_push
	world.ability_effect.emit("spikes", spiky, hitter, point)


## Biker and Rammer: a knockout heals and readies the ability again, so they can go from
## one rival to the next. A duel ends with the knockout, so this only counts in bigger
## matches (D-059, D-060).
func on_knockout(by: SimBody) -> void:
	if not enabled() or by.health <= 0.0:
		return
	var heal: float = 0.0
	match by.character_id:
		"biker":
			heal = _t().swerve_ko_heal
		"rammer":
			heal = _t().stampede_ko_heal
		_:
			return
	by.health = minf(by.max_health, by.health + heal)
	by.ability_wait = 0.0
	world.ability_effect.emit("refuel", by, null, by.position)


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
	if body.glide_time > 0.0:
		g *= _t().tailwind_grip
	var acid: bool = false
	var bramble: bool = false
	for z: Dictionary in zones:
		if z["owner"] == body.id or not _inside(body, z):
			continue
		if (z["kind"] == "acid" or z["kind"] == "leak") and not acid:
			g *= _t().acid_grip
			acid = true
		elif z["kind"] == "bramble" and not bramble:
			g *= _t().bramble_grip
			bramble = true
	return g


## Launch power multiplier (Spore's cloud weakens enemies inside it; Hot Feet and Frenzy boost).
func launch_power_mult(body: SimBody) -> float:
	var t: AbilityTuning = _t()
	var m: float = t.cloud_power if in_enemy_zone(body, "cloud") else 1.0
	if body.hot_time > 0.0:
		m *= t.hot_launch
	if body.frenzy_time > 0.0:
		m *= t.frenzy_launch
	return m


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
	_trail_clock += dt
	var record: bool = _trail_clock >= TRAIL_STEP
	if record:
		_trail_clock = 0.0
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
		body.curse_time = maxf(0.0, body.curse_time - dt)
		body.glide_time = maxf(0.0, body.glide_time - dt)
		body.groove_time = maxf(0.0, body.groove_time - dt)
		body.scales_time = maxf(0.0, body.scales_time - dt)
		body.gum_time = maxf(0.0, body.gum_time - dt)
		body.hot_time = maxf(0.0, body.hot_time - dt)
		body.frenzy_time = maxf(0.0, body.frenzy_time - dt)
		body.leak_time = maxf(0.0, body.leak_time - dt)
		if body.bulwark_time > 0.0:
			body.bulwark_time -= dt
			if body.bulwark_time <= 0.0:
				body.bulwark_time = 0.0
				body.mass = body.base_mass
		if record and body.character_id == "wizard":
			body.trail.append(body.position)
			while body.trail.size() > int(t.rewind_seconds / TRAIL_STEP):
				body.trail.remove_at(0)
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
		if body.groove_time > 0.0:
			for near: SimBody in world.bodies:
				if near != body and near.alive and near.position.distance_to(body.position) < t.groove_radius:
					world.deal_ability_damage(near, body, t.groove_dps * dt)
		if body.attract_time > 0.0:
			body.attract_time = maxf(0.0, body.attract_time - dt)
			var magnet: SimBody = world.get_body(body.attract_by)
			if magnet != null and magnet.alive:
				_pull(body, magnet.position, t.attract_pull, t.attract_drift, dt)
	_step_zones(dt)


func _step_zones(dt: float) -> void:
	var t: AbilityTuning = _t()
	var leaked: Dictionary = {}  # body id -> true once a leak puddle hurt it this step
	var washed: Dictionary = {}  # the same for currents
	for i: int in range(zones.size() - 1, -1, -1):
		var z: Dictionary = zones[i]
		z["time"] = float(z["time"]) - dt
		var owner: SimBody = world.get_body(z["owner"])
		if z["time"] <= 0.0:
			zones.remove_at(i)
			if z["kind"] == "strike" and owner != null:
				_blast_at(z["pos"], owner, t.strike_radius, t.strike_push, t.strike_damage, 0.0)
				world.ability_effect.emit("strike", owner, null, z["pos"])
			continue
		if z["kind"] == "swarm":
			_move_swarm(z, owner, dt)
			continue
		if z["kind"] == "strike":
			continue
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
				"leak":
					if not mine and not leaked.has(body.id):
						leaked[body.id] = true
						world.deal_ability_damage(body, owner, t.leak_dps * dt)
				"cloud":
					if mine:
						body.health = minf(body.max_health, body.health + t.cloud_heal * dt)
				"well":
					if not mine:
						_pull(body, z["pos"], t.well_pull, t.well_drift, dt)
						world.deal_ability_damage(body, owner, t.well_dps * dt)
				"current":
					if not mine:
						_push_along(body, z["dir"], t.current_push, t.current_drift, dt)
						if not washed.has(body.id):  # overlapping currents don't stack
							washed[body.id] = true
							world.deal_ability_damage(body, owner, t.current_dps * dt)
				"bramble":
					if not mine:
						world.deal_ability_damage(body, owner, t.bramble_dps * dt)


# --- Helpers ----------------------------------------------------------------------------

func _add_zone(kind: String, pos: Vector2, radius: float, life: float, owner: SimBody) -> Dictionary:
	var z: Dictionary = {"kind": kind, "pos": pos, "radius": radius, "time": life, "life": life,
		"owner": owner.id, "dir": Vector2.ZERO, "target": -1}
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


## Hive's swarm chases its target (or the next nearest enemy) and stings on contact.
func _move_swarm(z: Dictionary, owner: SimBody, dt: float) -> void:
	var t: AbilityTuning = _t()
	var prey: SimBody = world.get_body(z["target"])
	if prey == null or not prey.alive:
		prey = _nearest_enemy(owner, z["pos"], 99999.0, null) if owner != null else null
		z["target"] = prey.id if prey != null else -1
	if prey == null:
		return
	var to: Vector2 = prey.position - Vector2(z["pos"])
	var step_len: float = minf(to.length(), t.swarm_speed * dt)
	if to.length() > 0.01:
		z["pos"] = Vector2(z["pos"]) + to.normalized() * step_len
	if prey.position.distance_to(z["pos"]) < t.swarm_radius + prey.radius * 0.5 and owner != null:
		world.deal_ability_damage(prey, owner, t.swarm_dps * dt)


func _enemies_in_reach(me: SimBody, radius: float) -> int:
	var count: int = 0
	for other: SimBody in world.bodies:
		if other != me and other.alive and me.position.distance_to(other.position) < radius + other.radius:
			count += 1
	return count


## Pushes (and optionally damages and stuns) everyone around `source`.
func _blast(source: SimBody, radius: float, push: float, damage: float, stun: float) -> void:
	_blast_at(source.position, source, radius, push, damage, stun)


## A push with no damage, for things that go off by themselves (ember crates).
func push_away(center: Vector2, source: SimBody, radius: float, push: float) -> void:
	_blast_at(center, source, radius, push, 0.0, 0.0)


func _blast_at(center: Vector2, source: SimBody, radius: float, push: float, damage: float, stun: float) -> void:
	for other: SimBody in world.bodies:
		if other == source or not other.alive:
			continue
		var delta: Vector2 = other.position - center
		var reach: float = radius + other.radius
		var dist: float = delta.length()
		if dist >= reach:
			continue
		var away: Vector2 = delta / dist if dist > 0.01 else Vector2.RIGHT
		var falloff: float = lerpf(1.0, 0.5, dist / reach)
		other.velocity += away * push * falloff / other.mass
		other.at_rest = false
		world.knock(other)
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


func _nearest_enemy(me: SimBody, from: Vector2, max_range: float, exclude: SimBody, visible_only: bool = false) -> SimBody:
	var best: SimBody = null
	var best_d: float = max_range
	for other: SimBody in world.bodies:
		if other == me or other == exclude or not other.alive:
			continue
		if visible_only and other.is_hidden():
			continue
		var d: float = from.distance_to(other.position)
		if d < best_d:
			best_d = d
			best = other
	return best
