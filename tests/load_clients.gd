extends Node
## Many simulated phones in one process, for load testing a server (D-043).
## Each is a real encrypted connection that joins quick match again and again and
## launches at the nearest fighter whenever it can. See tools/net/load_test.sh.
##   godot --headless --path . -- --load-clients=50 [--addr=127.0.0.1] [--port=7777] [--seconds=60]

const RAMP_PER_SEC: float = 15.0

var _addr: String = "127.0.0.1"
var _port: int = NetProtocol.DEFAULT_PORT
var _count: int = 10
var _seconds: float = 60.0
var _clock: float = 0.0
var _bots: Array[Dictionary] = []
var _matches: int = 0
var _errors: int = 0
var _gaps: PackedFloat32Array = []  # ms between snapshots
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--addr="):
			_addr = arg.trim_prefix("--addr=")
		elif arg.begins_with("--port="):
			_port = int(arg.trim_prefix("--port="))
		elif arg.begins_with("--load-clients="):
			_count = int(arg.trim_prefix("--load-clients="))
		elif arg.begins_with("--seconds="):
			_seconds = float(arg.trim_prefix("--seconds="))


func _physics_process(delta: float) -> void:
	_clock += delta
	if _bots.size() < _count and _clock * RAMP_PER_SEC > _bots.size():
		_add_bot()
	if _clock < _seconds:
		return
	_gaps.sort()
	var alive: int = 0
	var rtt: float = 0.0
	for bot: Dictionary in _bots:
		var c: NetClient = bot["client"]
		if c.is_welcomed:
			alive += 1
			rtt += c.round_trip() * 1000.0
	var n: int = _gaps.size()
	print("[load] connected=%d/%d matches_finished=%d errors=%d snapshot_gap_ms p50=%.0f p95=%.0f p99=%.0f rtt_ms=%.0f" % [alive, _count, _matches, _errors,
		_gaps[n / 2] if n > 0 else 0.0, _gaps[int(n * 0.95)] if n > 0 else 0.0, _gaps[int(n * 0.99)] if n > 0 else 0.0, rtt / maxi(1, alive)])
	get_tree().quit(0)


func _add_bot() -> void:
	var client := NetClient.new()
	var bot: Dictionary = {"client": client, "you": -1, "last": 0}
	client.player_name = "BOT%d" % _bots.size()
	client.character = CharacterRoster.ids()[_rng.randi() % CharacterRoster.ids().size()]
	add_child(client)
	_bots.append(bot)
	var mode: int = NetProtocol.MODE_CAPTURE if _bots.size() % 3 == 0 else NetProtocol.MODE_ELIMINATION
	client.match_started.connect(func(setup: Dictionary) -> void:
		bot["you"] = int(setup["you"])
		bot["last"] = 0)
	client.lobby_changed.connect(func(info: Dictionary) -> void:
		if info["phase"] != "pick":
			return
		for p: Dictionary in info["players"]:
			if int(p["peer"]) == client.peer_id and not p["locked"] and p["character"] != "":
				client.send_pick(p["character"], true, ""))
	client.snapshot_received.connect(_on_snapshot.bind(bot))
	client.match_finished.connect(func(_msg: Array) -> void:
		_matches += 1
		client.quick_match(mode))
	client.server_error.connect(func(_t: String) -> void: _errors += 1)
	client.connection_failed.connect(func(_t: String) -> void: _errors += 1)
	client.disconnected.connect(func() -> void: _errors += 1)
	client.connect_to(_addr, _port)
	client.quick_match(mode)


func _on_snapshot(msg: Array, bot: Dictionary) -> void:
	var now: int = Time.get_ticks_usec()
	if int(bot["last"]) > 0:
		_gaps.append((now - int(bot["last"])) / 1000.0)
	bot["last"] = now
	if int(msg[2]) & 1 == 0 or _rng.randf() > 0.15:
		return
	var bodies: Array = msg[5]
	var me: PackedFloat32Array = bodies[bot["you"]]
	# Floats 8 and 9 are `alive` and `at_rest` (NetProtocol.STATE_FIELDS)
	if me[8] < 0.5 or me[9] < 0.5:
		return
	var from: Vector2 = NetProtocol.read_position(me)
	var best: Vector2 = Vector2.INF
	for i: int in bodies.size():
		var to: Vector2 = NetProtocol.read_position(bodies[i])
		if i != int(bot["you"]) and bodies[i][8] > 0.5 and from.distance_to(to) < from.distance_to(best):
			best = to
	var client: NetClient = bot["client"]
	if best != Vector2.INF:
		client.send_launch((best - from).normalized(), _rng.randf_range(0.6, 1.0))
	if _rng.randf() < 0.2:
		client.send_ability()
