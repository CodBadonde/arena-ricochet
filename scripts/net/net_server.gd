class_name NetServer
extends Node
## The game server (D-037). Runs headless on a hosting box (`--server`) or
## inside the app for "host on this phone". Accepts phones over ENet (UDP),
## runs the quick match queue and private rooms, and steps every room's
## SimWorld at TICK_RATE. Phones can only send commands; results are decided here.

signal log_line(text: String)

var port: int = NetProtocol.DEFAULT_PORT
var rooms: Dictionary = {}  # code -> NetRoom
## peer id -> {"name", "character", "hello": bool, "room": String, "queue": int (mode or -1),
## "queued_at": float, "budget": float}
var peers: Dictionary = {}

var _enet: ENetMultiplayerPeer
var _rng := RandomNumberGenerator.new()
var _clock: float = 0.0
var _lobby_clock: float = 0.0
var _kick: Array[int] = []


func start(p_port: int = NetProtocol.DEFAULT_PORT, bind_address: String = "*") -> Error:
	_rng.randomize()
	port = p_port
	_enet = ENetMultiplayerPeer.new()
	_enet.set_bind_ip(bind_address)
	var err: Error = _enet.create_server(port, NetProtocol.MAX_PEERS, NetProtocol.CHANNEL_COUNT)
	if err != OK:
		_log("could not listen on port %d (error %d)" % [port, err])
		_enet = null
		return err
	_enet.peer_connected.connect(_on_peer_connected)
	_enet.peer_disconnected.connect(_on_peer_disconnected)
	_log("listening on UDP port %d, protocol v%d" % [port, NetProtocol.VERSION])
	return OK


func is_running() -> bool:
	return _enet != null


func stop() -> void:
	if _enet != null:
		_enet.close()
		_enet = null
	rooms.clear()
	peers.clear()


func _exit_tree() -> void:
	stop()


func _physics_process(delta: float) -> void:
	if _enet == null:
		return
	_clock += delta
	_enet.poll()
	while _enet != null and _enet.get_available_packet_count() > 0:
		var sender: int = _enet.get_packet_peer()
		var bytes: PackedByteArray = _enet.get_packet()
		_handle(sender, bytes)
	for peer: int in peers:
		var info: Dictionary = peers[peer]
		info["budget"] = minf(float(NetProtocol.MAX_COMMANDS_PER_SEC), float(info["budget"]) + delta * NetProtocol.MAX_COMMANDS_PER_SEC)
	_update_queues(delta)
	var step: float = 1.0 / NetProtocol.TICK_RATE
	for code: String in rooms.keys():
		var room: NetRoom = rooms[code]
		room.step(step)
		_send_outbox(room)
		if room.state == NetRoom.State.CLOSED:
			rooms.erase(code)
			_log("room %s closed" % code)
	for peer: int in _kick:
		if _enet != null and peers.has(peer):
			_enet.disconnect_peer(peer)
	_kick.clear()


# --- Connections ---------------------------------------------------------------------

func _on_peer_connected(peer: int) -> void:
	peers[peer] = {"name": "PLAYER", "character": "rammer", "hello": false, "room": "", "queue": -1,
		"queued_at": 0.0, "budget": float(NetProtocol.MAX_COMMANDS_PER_SEC)}
	_log("peer %d connected (%d online)" % [peer, peers.size()])


func _on_peer_disconnected(peer: int) -> void:
	_leave_room(peer)
	peers.erase(peer)
	_log("peer %d left (%d online)" % [peer, peers.size()])


func _send(peer: int, channel: int, message: Array) -> void:
	_send_bytes(PackedInt32Array([peer]), channel, NetProtocol.encode(message))


func _send_bytes(targets: PackedInt32Array, channel: int, bytes: PackedByteArray) -> void:
	if _enet == null:
		return
	_enet.transfer_channel = channel
	_enet.transfer_mode = (MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED
		if channel == NetProtocol.CHANNEL_SNAPSHOT else MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	for peer: int in targets:
		if peers.has(peer):
			_enet.set_target_peer(peer)
			_enet.put_packet(bytes)


func _send_outbox(room: NetRoom) -> void:
	for item: Array in room.take_outbox():
		var targets: PackedInt32Array = item[0]
		if targets.is_empty():
			targets = room.peers()
		_send_bytes(targets, int(item[1]), NetProtocol.encode(item[2]))


func _error(peer: int, text: String) -> void:
	_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_ERROR, text])


# --- Commands ---------------------------------------------------------------------------

func _handle(peer: int, bytes: PackedByteArray) -> void:
	if not peers.has(peer) or bytes.size() > NetProtocol.MAX_CLIENT_PACKET:
		return
	var msg: Array = NetProtocol.decode(bytes)
	if msg.is_empty():
		return
	var info: Dictionary = peers[peer]
	var kind: int = msg[0]
	if kind == NetProtocol.C_HELLO:
		_hello(peer, info, msg)
		return
	if not info["hello"]:
		return
	match kind:
		NetProtocol.C_LAUNCH, NetProtocol.C_ABILITY, NetProtocol.C_EMOTE:
			if float(info["budget"]) < 1.0:
				return
			info["budget"] = float(info["budget"]) - 1.0
			var room: NetRoom = rooms.get(info["room"], null)
			if room == null:
				return
			if kind == NetProtocol.C_LAUNCH and msg.size() >= 3:
				room.launch(peer, msg[1], msg[2])
			elif kind == NetProtocol.C_ABILITY:
				room.use_ability(peer)
			elif kind == NetProtocol.C_EMOTE and msg.size() >= 2:
				room.emote(peer, msg[1])
		NetProtocol.C_QUICK:
			_leave_room(peer)
			info["queue"] = NetProtocol.valid_mode(msg[1] if msg.size() > 1 else 0)
			info["queued_at"] = _clock
			_send_queue_state()
		NetProtocol.C_CREATE:
			_leave_room(peer)
			var room := NetRoom.new(_new_code(), _rng.randi())
			room.mode = NetProtocol.valid_mode(msg[1] if msg.size() > 1 else 0)
			var arena: String = str(msg[2]) if msg.size() > 2 else "random"
			room.arena_id = arena if _arena_ok(arena) else "random"
			rooms[room.code] = room
			_join(peer, room)
			_log("room %s created by %s" % [room.code, info["name"]])
		NetProtocol.C_JOIN:
			var code: String = NetProtocol.clean_code(str(msg[1]) if msg.size() > 1 else "")
			var room: NetRoom = rooms.get(code, null)
			if room == null or room.quick:
				_error(peer, "No room with code %s" % code if code != "" else "Type a room code")
			elif room.state != NetRoom.State.LOBBY:
				_error(peer, "That match has already started")
			elif room.is_full():
				_error(peer, "That room is full")
			else:
				_leave_room(peer)
				_join(peer, room)
		NetProtocol.C_START:
			var room: NetRoom = rooms.get(info["room"], null)
			if room != null and room.host_peer == peer:
				var bots: int = int(msg[1]) if msg.size() > 1 and typeof(msg[1]) == TYPE_INT else 0
				if room.start(bots):
					_log("room %s started: %d players" % [room.code, room.world.bodies.size()])
		NetProtocol.C_LEAVE:
			_leave_room(peer)
		NetProtocol.C_CHARACTER:
			var cid: String = str(msg[1]) if msg.size() > 1 else ""
			if CharacterRoster.ids().has(cid):
				info["character"] = cid
				var room: NetRoom = rooms.get(info["room"], null)
				if room != null:
					room.set_character(peer, cid)


func _hello(peer: int, info: Dictionary, msg: Array) -> void:
	var version: int = int(msg[1]) if msg.size() > 1 and typeof(msg[1]) == TYPE_INT else -1
	if version != NetProtocol.VERSION:
		_error(peer, "This server runs a different version of the game. Update the app.")
		_kick.append(peer)
		return
	info["hello"] = true
	info["name"] = NetProtocol.clean_name(msg[2] if msg.size() > 2 else "")
	var cid: String = str(msg[3]) if msg.size() > 3 else ""
	info["character"] = cid if CharacterRoster.ids().has(cid) else "rammer"
	_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_WELCOME, peer])


func _arena_ok(arena: String) -> bool:
	if arena == "random":
		return true
	for entry: Dictionary in ArenaLayout.ARENAS:
		if String(entry["id"]) == arena:
			return true
	return false


func _new_code() -> String:
	var code: String = NetProtocol.make_code(_rng)
	while rooms.has(code):
		code = NetProtocol.make_code(_rng)
	return code


func _join(peer: int, room: NetRoom) -> void:
	var info: Dictionary = peers[peer]
	if room.add_member(peer, info["name"], info["character"]):
		info["room"] = room.code
		info["queue"] = -1
	_send_outbox(room)


func _leave_room(peer: int) -> void:
	if not peers.has(peer):
		return
	var info: Dictionary = peers[peer]
	var was_queued: bool = int(info["queue"]) >= 0
	info["queue"] = -1
	var room: NetRoom = rooms.get(info["room"], null)
	info["room"] = ""
	if room != null:
		room.remove_member(peer)
		_send_outbox(room)
	if was_queued:
		_send_queue_state()


# --- Quick match -------------------------------------------------------------------------

func _queued(mode: int) -> Array[int]:
	var out: Array[int] = []
	for peer: int in peers:
		if int(peers[peer]["queue"]) == mode:
			out.append(peer)
	out.sort_custom(func(a: int, b: int) -> bool: return float(peers[a]["queued_at"]) < float(peers[b]["queued_at"]))
	return out


func _update_queues(delta: float) -> void:
	_lobby_clock += delta
	for mode: int in [NetProtocol.MODE_ELIMINATION, NetProtocol.MODE_CAPTURE]:
		var waiting: Array[int] = _queued(mode)
		if waiting.is_empty():
			continue
		var waited: float = _clock - float(peers[waiting[0]]["queued_at"])
		if waiting.size() >= NetProtocol.QUICK_FULL or waited >= NetProtocol.QUICK_WAIT:
			var room := NetRoom.new(_new_code(), _rng.randi())
			room.quick = true
			room.mode = mode
			rooms[room.code] = room
			for peer: int in waiting.slice(0, NetProtocol.MAX_PLAYERS):
				_join(peer, room)
			room.start(NetProtocol.QUICK_SEATS - room.members.size())
			_send_outbox(room)
			_log("quick match %s: %d players + bots" % [room.code, room.members.size()])
	if _lobby_clock >= 1.0:
		_lobby_clock = 0.0
		_send_queue_state()


func _send_queue_state() -> void:
	for mode: int in [NetProtocol.MODE_ELIMINATION, NetProtocol.MODE_CAPTURE]:
		var waiting: Array[int] = _queued(mode)
		if waiting.is_empty():
			continue
		var left: float = maxf(0.0, NetProtocol.QUICK_WAIT - (_clock - float(peers[waiting[0]]["queued_at"])))
		var players: Array = []
		for peer: int in waiting:
			players.append({"peer": peer, "name": peers[peer]["name"], "character": peers[peer]["character"], "host": false})
		var info: Dictionary = {"code": "", "quick": true, "queue": true, "mode": mode, "players": players,
			"wait": left, "max": NetProtocol.MAX_PLAYERS}
		for peer: int in waiting:
			_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_LOBBY, info])


func _log(text: String) -> void:
	var line: String = "[server] " + text
	print(line)
	log_line.emit(line)
