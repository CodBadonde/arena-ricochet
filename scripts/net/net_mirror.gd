class_name NetMirror
extends RefCounted
## The phone's copy of an online match (D-037). It holds a SimWorld that is
## never stepped: its bodies are set from server snapshots, drawn a little in
## the past (INTERP_TICKS) so movement can be smoothed between two snapshots,
## and server events are replayed on the world's own signals at the right
## moment. That way Match and every view work the same online and offline.

## How far behind the newest snapshot the phone draws (6 ticks = 100 ms).
const INTERP_TICKS: float = 6.0
## Moves longer than this between two snapshots (teleports) snap instead of sliding.
const TELEPORT_DIST: float = 260.0
## Further behind than this and the clock jumps instead of catching up.
const MAX_LAG_TICKS: float = 45.0

## A fighter emoted (D-040); not part of the simulation, so not a world signal.
signal emoted(body: SimBody, index: int)

var world: SimWorld
var layout: ArenaLayout
var setup: Dictionary
var you: int = -1
var code: String = ""
## Seconds until GO, as the server counts it.
var countdown: float = NetProtocol.COUNTDOWN
var render_tick: float = -1.0
var latest_tick: int = -1
var over: bool = false

var _snaps: Array[Dictionary] = []
var _events: Array = []
var _over_msg: Array = []


func _init(p_setup: Dictionary) -> void:
	setup = p_setup
	layout = ArenaLayout.by_id(str(setup.get("arena", "stone_ruins")))
	var base: SimTuning = load(NetRoom.DEFAULT_TUNING_PATH) as SimTuning
	var tuning: SimTuning = base.duplicate() as SimTuning if base != null else SimTuning.new()
	if bool(setup.get("traps", false)):
		layout.enable_traps()
	world = SimWorld.new(layout, tuning)
	var list: Array = setup.get("bodies", [])
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["id"]) < int(b["id"]))
	for entry: Dictionary in list:
		world.add_body(str(entry["character"]), bool(entry["bot"]), str(entry["name"]), int(entry["spawn"]))
	if int(setup.get("mode", 0)) == NetProtocol.MODE_CAPTURE:
		world.start_capture()
	you = int(setup.get("you", -1))
	code = str(setup.get("code", ""))
	countdown = float(setup.get("countdown", NetProtocol.COUNTDOWN))


func player() -> SimBody:
	return world.get_body(you)


# --- Packets in ------------------------------------------------------------------------

func on_snapshot(msg: Array) -> void:
	if msg.size() < 7 or over:
		return
	var tick: int = int(msg[1])
	if tick <= latest_tick:
		return  # late or duplicate
	latest_tick = tick
	_snaps.append({"tick": tick, "flags": int(msg[2]), "time": float(msg[3]), "countdown": float(msg[4]),
		"bodies": msg[5], "zones": msg[6]})


func on_events(msg: Array) -> void:
	if msg.size() < 2:
		return
	for e: Variant in msg[1]:
		if typeof(e) == TYPE_ARRAY and (e as Array).size() >= 2:
			_events.append(e)


func on_over(msg: Array) -> void:
	if msg.size() < 4 or not _over_msg.is_empty():
		return
	_over_msg = msg
	var tick: int = int(msg[1])
	# Snapshots stop at the end: add the final state as one so drawing reaches it
	_snaps.append({"tick": tick, "flags": 2, "time": world.match_time, "countdown": 0.0, "bodies": msg[3], "zones": []})
	latest_tick = maxi(latest_tick, tick) + int(INTERP_TICKS)


# --- Drawing clock -----------------------------------------------------------------------

## Advances the drawing clock by `dt` seconds (0 during hit-stop) and applies
## state and events up to it.
func update(dt: float) -> void:
	if _snaps.is_empty() or over:
		return
	var target: float = float(latest_tick) - INTERP_TICKS
	if render_tick < 0.0 or absf(target - render_tick) > MAX_LAG_TICKS:
		render_tick = target
	else:
		# Drift gently toward the target so the clock follows the network
		var rate: float = clampf(1.0 + (target - render_tick) * 0.04, 0.6, 1.8)
		render_tick += dt * NetProtocol.TICK_RATE * rate
	render_tick = minf(render_tick, float(latest_tick))
	_apply_state()
	_dispatch_events()
	if not _over_msg.is_empty() and render_tick >= float(_over_msg[1]):
		_finish()


func _apply_state() -> void:
	var i0: int = 0
	for i: int in _snaps.size():
		if float(_snaps[i]["tick"]) <= render_tick:
			i0 = i
	# Forget snapshots that are fully in the past
	if i0 > 0:
		_snaps = _snaps.slice(i0)
		i0 = 0
	var s0: Dictionary = _snaps[0]
	var s1: Dictionary = _snaps[1] if _snaps.size() > 1 else {}
	var f: float = 0.0
	if not s1.is_empty():
		f = clampf((render_tick - float(s0["tick"])) / maxf(1.0, float(s1["tick"]) - float(s0["tick"])), 0.0, 1.0)
	var bodies0: Array = s0["bodies"]
	var bodies1: Array = s1.get("bodies", [])
	for b: SimBody in world.bodies:
		if b.id >= bodies0.size():
			continue
		var d0: PackedFloat32Array = bodies0[b.id]
		NetProtocol.unpack_body(b, d0)
		if b.id < bodies1.size():
			var d1: PackedFloat32Array = bodies1[b.id]
			var p0: Vector2 = NetProtocol.read_position(d0)
			var p1: Vector2 = NetProtocol.read_position(d1)
			if p0.distance_to(p1) < TELEPORT_DIST:
				b.position = p0.lerp(p1, f)
				b.velocity = NetProtocol.read_velocity(d0).lerp(NetProtocol.read_velocity(d1), f)
	var flags: int = int(s0["flags"])
	world.running = (flags & 1) != 0
	world.match_time = lerpf(float(s0["time"]), float(s1.get("time", s0["time"])), f)
	countdown = maxf(0.0, float(s0["countdown"]) - (render_tick - float(s0["tick"])) / NetProtocol.TICK_RATE)
	var zones: Array = s0["zones"]
	world.abilities.zones.assign(zones)


func _dispatch_events() -> void:
	var n: int = 0
	while n < _events.size() and float(_events[n][0]) <= render_tick:
		_play(_events[n])
		n += 1
	if n > 0:
		_events = _events.slice(n)


func _body(id: Variant) -> SimBody:
	return world.get_body(int(id)) if typeof(id) == TYPE_INT else null


func _play(e: Array) -> void:
	var kind: String = str(e[1])
	match kind:
		"launched":
			var b: SimBody = _body(e[2])
			if b != null:
				b.velocity = e[3]
				b.at_rest = false
				world.launched.emit(b)
		"impact":
			var a: SimBody = _body(e[2])
			var b: SimBody = _body(e[3])
			if a != null and b != null:
				world.impact.emit(a, b, e[4], float(e[5]), float(e[6]), float(e[7]))
		"wall":
			var b: SimBody = _body(e[2])
			if b != null:
				world.wall_hit.emit(b, e[3], e[4], float(e[5]), bool(e[6]))
		"stopped":
			var b: SimBody = _body(e[2])
			if b != null:
				world.stopped.emit(b)
		"out":
			var b: SimBody = _body(e[2])
			if b != null:
				b.alive = false
				b.health = 0.0
				b.velocity = Vector2.ZERO
				b.placement = int(e[4])
				world.eliminated.emit(b, _body(e[3]))
		"ability":
			var b: SimBody = _body(e[2])
			if b != null:
				b.armed = bool(e[3])
				world.ability_used.emit(b)
		"effect":
			var s: SimBody = _body(e[3])
			if s != null:
				world.ability_effect.emit(str(e[2]), s, _body(e[4]), e[5])
		"trap":
			var b: SimBody = _body(e[4])
			if b != null and int(e[3]) < layout.traps.size():
				world.traps.mark_used(int(e[3]))
				world.trap_used.emit(str(e[2]), int(e[3]), b, e[5])
		"emote":
			var b: SimBody = _body(e[2])
			if b != null and Emotes.is_valid(e[3]):
				emoted.emit(b, int(e[3]))
		"paint":
			if world.paint != null:
				var cells: PackedInt32Array = e[2]
				for i: int in range(0, cells.size() - 1, 2):
					world.paint.set_owner(cells[i], cells[i + 1])


func _finish() -> void:
	over = true
	_dispatch_events()
	var bodies: Array = _over_msg[3]
	for b: SimBody in world.bodies:
		if b.id < bodies.size():
			NetProtocol.unpack_body(b, bodies[b.id])
	world.running = false
	world.finished = true
	world.winner = world.get_body(int(_over_msg[2]))
	world.match_over.emit(world.winner)
