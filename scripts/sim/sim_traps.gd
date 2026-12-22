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

const VINE: String = "vine"
const GEAR: String = "gear"
const VORTEX: String = "vortex"
const TABLET: String = "tablet"
const CRYSTAL: String = "crystal"

var world: SimWorld
var list: Array[Dictionary]
## Match time at which each trap works again (pads rest after use).
var _ready_at: PackedFloat32Array = PackedFloat32Array()


func _init(p_world: SimWorld) -> void:
	world = p_world
	list = world.layout.traps
	_ready_at.resize(list.size())


func is_ready(index: int) -> bool:
	return world.match_time >= _ready_at[index]


## Seconds until the trap works again, 0 when ready (for drawing).
func rest_left(index: int) -> float:
	return maxf(0.0, _ready_at[index] - world.match_time)


## Starts a used trap's rest. Phones call this too, when the server says so.
func mark_used(index: int) -> void:
	if index < 0 or index >= list.size():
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


func _covers(index: int, p: Vector2) -> bool:
	var t: Dictionary = list[index]
	return t.has("r") and p.distance_squared_to(t["c"]) < float(t["r"]) * float(t["r"])
