class_name SimTraps
extends RefCounted
## Floor traps in the simulation (D-044, docs/TRAPS.md). ArenaLayout says where
## they are; this decides what they do to tokens. Solid ones (tablet, crystal)
## are ordinary obstacles in the layout with their own bounce, so aiming, bots
## and paint already know them. Pads react when a moving token rolls onto them:
##   vine    heals the token that rolls over it, then rests
##   gear    kicks a token on faster in the direction it is going
##   vortex  one of a pair: out of the other pad, same speed and direction
## A tablet makes the rest of the flight hit harder. Nothing here is random and
## nothing deals damage by itself.
## Breakables (D-050) are obstacles too, until a hard enough hit smashes them:
## one solid hit cracks a crate, the next breaks it, a full-power hit goes straight
## through. Whoever breaks it keeps rolling and gains ability charge.

const VINE: String = "vine"
const GEAR: String = "gear"
const VORTEX: String = "vortex"
const TABLET: String = "tablet"
const CRYSTAL: String = "crystal"
const EMBER: String = "ember"
## Kinds sent with trap_used when a breakable takes a hit or breaks.
const CRACK: String = "crack"
const SMASH: String = "smash"
## A bounce can touch two sides of a crate; only count hits this far apart.
const HIT_GAP: float = 0.15

var world: SimWorld
var list: Array[Dictionary]
## Match time at which each trap works again (pads rest after use).
var _ready_at: PackedFloat32Array = PackedFloat32Array()
## Solid hits each breakable has taken, and when the last one was.
var _hits: PackedInt32Array = PackedInt32Array()
var _hit_at: PackedFloat32Array = PackedFloat32Array()


func _init(p_world: SimWorld) -> void:
	world = p_world
	list = world.layout.traps
	_ready_at.resize(list.size())
	_hits.resize(list.size())
	_hit_at.resize(list.size())
	_hit_at.fill(-1.0)


func is_ready(index: int) -> bool:
	return world.match_time >= _ready_at[index]


## Seconds until the trap works again, 0 when ready (for drawing).
func rest_left(index: int) -> float:
	return maxf(0.0, _ready_at[index] - world.match_time)


## Starts a used trap's rest, or marks a breakable hit (`what` = CRACK or SMASH).
## Phones call this too, when the server says so.
func mark_used(index: int, what: String = "") -> void:
	if index < 0 or index >= list.size():
		return
	if list[index].has("hits"):
		_hits[index] = int(list[index]["hits"]) if what == SMASH else maxi(_hits[index], 1)
		return
	match String(list[index]["kind"]):
		VINE:
			_ready_at[index] = world.match_time + world.tuning.vine_rest
		GEAR:
			_ready_at[index] = world.match_time + world.tuning.gear_rest
		VORTEX:
			_ready_at[index] = world.match_time + world.tuning.vortex_rest
			_ready_at[int(list[index]["pair"])] = _ready_at[index]


## Takes over which traps are resting from another copy of the match, and
## counts pads under `body` as already entered (launch prediction, D-043).
func copy_state(other: SimTraps, body: SimBody) -> void:
	body.on_pads = 0
	on_launch(body)
	for i: int in list.size():
		_ready_at[i] = world.match_time + other.rest_left(i)
		_hits[i] = other._hits[i]
		_hit_at[i] = -1.0


## The fastest a trap may make this token: its own full-power launch, or the
## standard one if that is higher.
func speed_ceiling(body: SimBody) -> float:
	return world.tuning.max_launch_speed * maxf(1.0, body.launch_mult)


## Bounciness of a solid trap, or `fallback` for ordinary walls.
func solid_bounce(solid: Dictionary, fallback: float) -> float:
	match String(solid.get("trap", "")):
		TABLET:
			return world.tuning.tablet_bounce
		CRYSTAL:
			return world.tuning.crystal_bounce
	return fallback


## A token bounced off a solid trap at `speed`.
func on_solid_hit(body: SimBody, solid: Dictionary, speed: float) -> void:
	if String(solid.get("trap", "")) != TABLET or speed < world.tuning.tablet_min_speed or body.flight_power >= world.tuning.tablet_power:
		return
	body.flight_power = world.tuning.tablet_power
	world.trap_used.emit(TABLET, int(solid["index"]), body, body.position)


# --- Breakables (D-050) ----------------------------------------------------------------

## 0 = whole, 1 = cracked, 2 = broken.
func damage_state(index: int) -> int:
	if not list[index].has("hits") or _hits[index] <= 0:
		return 0
	return 2 if is_broken(index) else 1


func is_broken(index: int) -> bool:
	return _hits[index] >= int(list[index].get("hits", 999))


## Would a head-on hit at `speed` break this one right now?
func would_smash(index: int, speed: float) -> bool:
	return speed >= world.tuning.smash_speed or (speed >= world.tuning.crack_speed and _hits[index] + 1 >= int(list[index]["hits"]))


## A token meets breakable `index`, whose nearest point is `point`. True when
## nothing is in its way: already broken, or this hit went straight through.
func smash_through(index: int, body: SimBody, point: Vector2, min_dist: float) -> bool:
	if is_broken(index):
		return true
	var delta: Vector2 = body.position - point
	if delta.length_squared() >= min_dist * min_dist or not world.running or world.finished:
		return false
	var speed: float = -body.velocity.dot(delta.normalized())
	if speed < world.tuning.crack_speed or world.match_time - _hit_at[index] < HIT_GAP:
		return false
	_hit_at[index] = world.match_time
	if not would_smash(index, speed):
		_hits[index] += 1
		world.trap_used.emit(CRACK, index, body, point)
		return false
	mark_used(index, SMASH)
	body.velocity *= world.tuning.smash_keep
	body.ability_wait = maxf(0.0, body.ability_wait - body.ability_cooldown * world.tuning.smash_charge)
	var centre: Vector2 = list[index]["c"]
	if world.paint != null:
		world.paint.stamp(body.id, centre, world.tuning.smash_paint)
	world.trap_used.emit(SMASH, index, body, centre)
	if list[index]["kind"] == EMBER:
		world.abilities.push_away(centre, body, world.tuning.ember_radius, world.tuning.ember_push)
	return true


## Damage states as two bits each, for snapshots.
func pack_damage() -> int:
	var bits: int = 0
	var shift: int = 0
	for i: int in list.size():
		if list[i].has("hits"):
			bits |= damage_state(i) << shift
			shift += 2
	return bits


## Takes over the server's damage states. With `keep_newer`, something this phone
## already shows as more broken stays that way.
func unpack_damage(bits: int, keep_newer: bool = false) -> void:
	for i: int in list.size():
		if not list[i].has("hits"):
			continue
		var state: int = bits & 3
		bits >>= 2
		if state >= damage_state(i) or not keep_newer:
			_hits[i] = [0, 1, int(list[i]["hits"])][mini(state, 2)]


## Called after every small move. A pad only reacts at the moment a token rolls
## onto it, so nobody is thrown around while resting on one.
func on_moved(body: SimBody) -> void:
	for i: int in list.size():
		if not list[i].has("r"):
			continue
		var bit: int = 1 << i
		if not _covers(i, body.position):
			body.on_pads &= ~bit
		elif (body.on_pads & bit) == 0:
			body.on_pads |= bit
			if world.running and not world.finished and _enter(i, body):
				return


## Launching from a pad does not set it off, however the token got there.
func on_launch(body: SimBody) -> void:
	for i: int in list.size():
		if _covers(i, body.position):
			body.on_pads |= 1 << i


## Returns true if the token was moved somewhere else.
func _enter(index: int, body: SimBody) -> bool:
	if body.speed() <= world.tuning.stop_speed or not is_ready(index):
		return false
	match String(list[index]["kind"]):
		VINE:
			if body.health >= body.max_health:
				return false  # leave it for someone who needs it
			body.health = minf(body.max_health, body.health + world.tuning.vine_heal)
			mark_used(index)
			world.trap_used.emit(VINE, index, body, body.position)
		GEAR:
			var speed: float = body.speed()
			var boosted: float = maxf(speed, minf(speed * world.tuning.gear_boost, speed_ceiling(body)))
			body.velocity *= boosted / speed
			mark_used(index)
			world.trap_used.emit(GEAR, index, body, body.position)
		VORTEX:
			var pair: int = int(list[index]["pair"])
			var from: Vector2 = body.position
			body.position = exit_point(index, from)
			body.on_pads = 1 << pair
			mark_used(index)
			world.abilities.on_teleported(body)
			world.trap_used.emit(VORTEX, index, body, from)
			return true
	return false


## Where a token entering vortex `index` at `p` comes out.
func exit_point(index: int, p: Vector2) -> Vector2:
	return p - Vector2(list[index]["c"]) + Vector2(list[int(list[index]["pair"])]["c"])


## The open vortex covering `p`, or -1.
func open_vortex_at(p: Vector2) -> int:
	for i: int in list.size():
		if list[i]["kind"] == VORTEX and is_ready(i) and _covers(i, p):
			return i
	return -1


## Could a sweep from `a` to `b` cross an open vortex?
func vortex_near(a: Vector2, b: Vector2) -> bool:
	for i: int in list.size():
		if list[i]["kind"] == VORTEX and is_ready(i):
			var c: Vector2 = list[i]["c"]
			if c.distance_to(Geometry2D.get_closest_point_to_segment(c, a, b)) < float(list[i]["r"]) + 1.0:
				return true
	return false


func _covers(index: int, p: Vector2) -> bool:
	var t: Dictionary = list[index]
	return t.has("r") and p.distance_squared_to(t["c"]) < float(t["r"]) * float(t["r"])
