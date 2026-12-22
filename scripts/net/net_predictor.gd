class_name NetPredictor
extends RefCounted
## Makes your own launch feel instant online (D-043). The server still decides
## everything; this only fills the gap until its answer is on screen.
##
## The phone draws the match a little in the past, so a launch would show only
## after the round trip plus that delay. Instead the flight starts at once, using
## the same simulation as the server (walls, bumpers, floor grip), and plays
## slightly slow until the server's version of the flight has caught up. Then the
## body follows the server again. Every snapshot corrects the path on the way.
## Hits on other fighters are never guessed: the body waits at the point of
## contact until the server says what happened.
##
## Positions are indexed by ticks since the launch.

## Your own body hits a wall in the predicted flight (played at once).
signal wall_hit(point: Vector2, normal: Vector2, speed: float, bumper: bool)

## Your own body sets off a trap pad in the predicted flight (shown at once).
signal trap_used(kind: String, index: int, point: Vector2)

## Slowest the flight plays while it waits for the server (0.4 = 60% speed).
const CATCH_UP: float = 0.4
## The slow-down fades out over the last ticks of lead.
const EASE_TICKS: float = 7.0
## Differences from the server up to this many pixels are ignored.
const TOLERANCE: float = 3.0
const VELOCITY_TOLERANCE: float = 40.0
## A step in the path bigger than this is a teleport, so it isn't drawn as a slide.
const SNAP_DIST: float = 260.0
## A correction bigger than this snaps. Below it (you were knocked away just as
## you launched) the token slides quickly to where the server has it.
const MAX_SLIDE: float = 700.0
## How quickly a correction is blended away, per second.
const BLEND: float = 12.0
## Give up if the server has not confirmed the launch this long after it should have (ticks).
const PATIENCE: float = 120.0

var active: bool = false
## Counts launches, so a late refusal can't cancel the next one.
var seq: int = 0
## Server tick the launch happened on; -1 until the server confirms it.
var start_tick: int = -1
var velocity: Vector2 = Vector2.ZERO
## Shown position minus true position, blended to zero after a correction.
var error: Vector2 = Vector2.ZERO

var _you: int
var _world: SimWorld  # the match on screen
var _sim: SimWorld  # private copy: only your body is alive in it
var _path := PackedVector2Array()
var _speeds := PackedVector2Array()
var _known: int = 0  # path up to here is what the server sent
var _hits: Array[Array] = []  # [index, point, normal, speed, bumper] still to show
var _shown_hits: Array[int] = []
var _pads: Array[Array] = []  # [index, kind, trap, point] still to show
var _shown_pads: Array[int] = []
var _shown: float = 0.0  # ticks into the flight on screen
var _waited: float = 0.0
var _delay: float = 0.0


func _init(world: SimWorld, you: int) -> void:
	_you = you
	_world = world
	_sim = SimWorld.new(world.layout, world.tuning)
	for b: SimBody in world.bodies:
		_sim.add_body(b.character_id, b.is_bot, b.display_name, 0).alive = b.id == you
	_sim.wall_hit.connect(func(_b: SimBody, p: Vector2, n: Vector2, s: float, bumper: bool) -> void:
		_hits.append([_path.size(), p, n, s, bumper]))
	_sim.trap_used.connect(func(kind: String, index: int, _b: SimBody, p: Vector2) -> void:
		_pads.append([_path.size(), kind, index, p]))


## Starts showing a launch now. `delay` is the expected number of ticks until the
## server's version would be on screen. False if the launch isn't possible.
func begin(world: SimWorld, dir: Vector2, power: float, delay: float) -> bool:
	seq += 1
	active = false
	_hits.clear()
	_shown_hits.clear()
	_pads.clear()
	_shown_pads.clear()
	_path.clear()
	_speeds.clear()
	_load_state(NetProtocol.pack_body(world.get_body(_you), false), world.abilities.zones)
	_sim.running = true
	if not _sim.launch(_you, dir.normalized(), clampf(power, 0.0, 1.0)):
		return false
	var me: SimBody = _sim.get_body(_you)
	_path.append(me.position)
	_speeds.append(me.velocity)
	velocity = me.velocity
	error = Vector2.ZERO
	start_tick = -1
	_known = 0
	_shown = 0.0
	_waited = 0.0
	_delay = maxf(1.0, delay)
	active = true
	return true


func _load_state(data: PackedFloat32Array, zones: Array[Dictionary]) -> void:
	var me: SimBody = _sim.get_body(_you)
	NetProtocol.unpack_body(me, data)
	me.health = 1000000.0  # only the server deals damage
	# Still hurt as far as a healing spring is concerned, or not
	var real: SimBody = _world.get_body(_you)
	me.max_health = 2000000.0 if real.health < real.max_health else 1000000.0
	me.alive = true
	_sim.abilities.zones.assign(zones.duplicate(true))
	_sim.traps.copy_state(_world.traps, me)


## The private copy of your fighter, for what the token shows mid-flight.
func body() -> SimBody:
	return _sim.get_body(_you)


## The server accepted the launch at `tick`.
func confirm(tick: int) -> void:
	if active and start_tick < 0:
		start_tick = tick


## True for the server's copy of a launch that is already on screen.
func is_own_launch(tick: int) -> bool:
	return tick == start_tick


## True for the server's copy of a wall hit that was already shown.
func has_shown_wall(tick: int) -> bool:
	if start_tick < 0:
		return false
	for index: int in _shown_hits:
		if absi(index - (tick - start_tick + 1)) <= 2:
			return true
	return false


## True for the server's copy of a trap that was already shown going off.
func has_shown_pad(tick: int) -> bool:
	if start_tick < 0:
		return false
	for index: int in _shown_pads:
		if absi(index - (tick - start_tick + 1)) <= 2:
			return true
	return false


## The server refused the launch (you were hit just before it arrived).
func refuse(refused_seq: int, true_position: Vector2) -> void:
	if active and refused_seq == seq:
		stop(true_position)


## Hands the body back to the server's version, sliding over any difference.
func stop(true_position: Vector2) -> void:
	if not active:
		return
	error = _at(_shown) + error - true_position
	if error.length() > MAX_SLIDE:
		error = Vector2.ZERO
	active = false


# --- Path ------------------------------------------------------------------------------

func _extend(index: int) -> void:
	while _path.size() <= index:
		_sim.step(1.0 / NetProtocol.TICK_RATE)
		var me: SimBody = _sim.get_body(_you)
		_path.append(me.position)
		_speeds.append(me.velocity)


func _at(ticks: float) -> Vector2:
	var i: int = floori(ticks)
	_extend(i + 1)
	var a: Vector2 = _path[i]
	var b: Vector2 = _path[i + 1]
	return b if a.distance_to(b) > SNAP_DIST else a.lerp(b, ticks - i)


## Checks the path against the server's state at `tick`; on a difference (an
## opponent hit you, an ability pulled you) the rest is worked out again from there.
func correct(tick: int, data: PackedFloat32Array, zones: Array[Dictionary], damage: int) -> void:
	if not active or start_tick < 0:
		return
	var k: int = tick - start_tick
	if k <= _known:
		return
	_extend(k)
	var pos: Vector2 = NetProtocol.read_position(data)
	var vel: Vector2 = NetProtocol.read_velocity(data)
	if _path[k].distance_to(pos) <= TOLERANCE and _speeds[k].distance_to(vel) <= VELOCITY_TOLERANCE:
		_known = k
		return
	var before: Vector2 = _at(_shown)
	var from: Vector2 = _path[_known]
	for j: int in range(_known + 1, k):
		if from.distance_to(pos) < SNAP_DIST:
			_path[j] = from.lerp(pos, float(j - _known) / float(k - _known))
	_path.resize(k)
	_speeds.resize(k)
	_path.append(pos)
	_speeds.append(vel)
	_hits = _hits.filter(func(h: Array) -> bool: return int(h[0]) <= k)
	_pads = _pads.filter(func(h: Array) -> bool: return int(h[0]) <= k)
	_load_state(data, zones)
	_sim.traps.unpack_damage(damage)
	_known = k
	error += before - _at(_shown)
	if error.length() > MAX_SLIDE:
		error = Vector2.ZERO


# --- Drawing -----------------------------------------------------------------------------

## Moves the shown flight on by `dt`. `render_tick` is the tick the rest of the
## match is drawn at, `hit_tick` the next hit involving you that the server has
## sent but that isn't on screen yet (-1 if none). Returns where to draw the body,
## given where the server's version of it is on screen.
func update(dt: float, render_tick: float, true_position: Vector2, hit_tick: int, others: Array[SimBody]) -> Vector2:
	error *= exp(-BLEND * dt)
	if not active:
		return true_position + error
	var ticks: float = dt * NetProtocol.TICK_RATE
	_waited += ticks
	if start_tick < 0 and _waited > _delay + PATIENCE:
		stop(true_position)
		return true_position + error
	# How far into the flight the rest of the screen is (negative: not launched yet)
	var server: float = render_tick - start_tick if start_tick >= 0 else minf(0.0, _waited - _delay)
	var lead: float = _shown + ticks - server
	var next: float = _shown + ticks * (1.0 - CATCH_UP * clampf(lead / EASE_TICKS, 0.0, 1.0))
	if start_tick >= 0 and hit_tick >= 0 and next > hit_tick - start_tick:
		# A hit is coming: wait for it (stepping back smoothly if already past)
		next = maxf(0.0, float(hit_tick - start_tick))
		if next < _shown:
			error += _at(_shown) - _at(next)
	elif next > _known and _touches(next, others):
		next = _shown
	if start_tick >= 0:
		next = maxf(next, server)
	_shown = next
	velocity = _speeds[floori(_shown)]
	var pos: Vector2 = _at(_shown)
	while not _hits.is_empty() and float(_hits[0][0]) - 1.0 <= _shown:  # same moment as the server's event
		var h: Array = _hits.pop_front()
		_shown_hits.append(int(h[0]))
		wall_hit.emit(h[1], h[2], h[3], h[4])
	while not _pads.is_empty() and float(_pads[0][0]) - 1.0 <= _shown:
		var h: Array = _pads.pop_front()
		_shown_pads.append(int(h[0]))
		trap_used.emit(h[1], h[2], h[3])
	if start_tick >= 0 and _shown - server < 0.2:
		stop(true_position)
		return true_position + error
	return pos + error


## Would the body be running into another fighter at `ticks`?
func _touches(ticks: float, others: Array[SimBody]) -> bool:
	var pos: Vector2 = _at(ticks)
	var vel: Vector2 = _speeds[floori(ticks)]
	var radius: float = _sim.get_body(_you).radius
	for b: SimBody in others:
		if b.id == _you or not b.alive or b.is_hidden():
			continue  # never give a vanished fighter away
		var to: Vector2 = b.position - pos
		if to.length() < radius + b.radius and vel.dot(to) > 0.0:
			return true
	return false
