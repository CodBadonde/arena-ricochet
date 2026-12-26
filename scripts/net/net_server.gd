class_name NetServer
extends Node
## The game server (D-037). Runs headless on a hosting box (`--server`) or
## inside the app for "host on this phone". Accepts phones over ENet (UDP),
## runs the quick match queue and private rooms, and steps every room's
## SimWorld at TICK_RATE. Phones can only send commands; results are decided here.

signal log_line(text: String)

var port: int = NetProtocol.DEFAULT_PORT
var rooms: Dictionary = {}  # code -> NetRoom
## peer id -> {"name", "character", "look", "heroes": int (HeroDraft.mask), "hello": bool, "room": String, "queue": int (mode or -1), "seats": int,
## "queued_at": float, "budget": float (commands), "packets": float (any packet),
## "since": float, "token": String, "sent_look": as the phone claims it, "account": String ("" = none), "progress": PlayerProgress of that account,
## "tag": the player id of that account ("" = none), "ban": SafetyDesk.ban_of}
var peers: Dictionary = {}
## Tickets for getting back into a match: token -> {"peer": int, "room": String}.
var sessions: Dictionary = {}
var max_players: int = NetProtocol.MAX_PEERS
## Folder with the server's key and certificate, made on first start.
var tls_dir: String = "user://tls"
## Print a line of load figures every this many seconds (0 = never).
var stats_every: float = 0.0

## The accounts, on a server that pays rewards (D-091): it writes down results,
## and lets players use only the heroes and looks they own. null in Wi-Fi play.
var accounts: AccountStore:
	set(value):
		accounts = value
		accounts.played.connect(_on_account_played)

## Looking up an account reads the disk, so it counts as this many commands.
const ACCOUNT_COST: float = 6.0
## Who met whom, so only they can be reported: player id -> {player id: when (_clock)}.
var _met: Dictionary = {}
var _met_sweep: float = 0.0
const MET_FOR: float = 86400.0
## Results waiting to be written down, one a tick so the disk never holds up matches.
var _receipts: Array[Dictionary] = []
var _enet: ENetMultiplayerPeer
var _rng := RandomNumberGenerator.new()
var _clock: float = 0.0
var _lobby_clock: float = 0.0
var _kick: Array[int] = []
var _stats := NetStats.new()


func start(p_port: int = NetProtocol.DEFAULT_PORT, bind_address: String = "*") -> Error:
	_rng.randomize()
	port = p_port
	_enet = ENetMultiplayerPeer.new()
	_enet.set_bind_ip(bind_address)
	var err: Error = _enet.create_server(port, max_players + NetProtocol.FULL_HEADROOM, NetProtocol.CHANNEL_COUNT)
	if err != OK:
		_log("could not listen on port %d (error %d)" % [port, err])
		_enet = null
		return err
	var tls: TLSOptions = NetSecurity.server_options(tls_dir)
	err = _enet.host.dtls_server_setup(tls) if tls != null else ERR_CANT_OPEN
	if err != OK:
		_log("encryption could not start with the key in %s (error %d)" % [tls_dir, err])
		_enet.close()
		_enet = null
		return err
	_enet.peer_connected.connect(_on_peer_connected)
	_enet.peer_disconnected.connect(_on_peer_disconnected)
	_log("listening on UDP port %d, encrypted, protocol v%d, up to %d players" % [port, NetProtocol.VERSION, max_players])
	return OK


func is_running() -> bool:
	return _enet != null


func stop() -> void:
	if _enet != null:
		_enet.close()
		_enet = null
	rooms.clear()
	peers.clear()
	sessions.clear()


func _exit_tree() -> void:
	for r: Dictionary in _receipts:
		_write_receipt(r)
	_receipts.clear()
	stop()


func _physics_process(delta: float) -> void:
	if _enet == null:
		return
	_clock += delta
	_stats.begin_tick()
	_enet.poll()
	while _enet != null and _enet.get_available_packet_count() > 0:
		var sender: int = _enet.get_packet_peer()
		var bytes: PackedByteArray = _enet.get_packet()
		_handle(sender, bytes)
	for peer: int in peers:
		var info: Dictionary = peers[peer]
		info["budget"] = minf(float(NetProtocol.MAX_COMMANDS_PER_SEC), float(info["budget"]) + delta * NetProtocol.MAX_COMMANDS_PER_SEC)
		info["packets"] = minf(float(NetProtocol.MAX_PACKETS_PER_SEC), float(info["packets"]) + delta * NetProtocol.MAX_PACKETS_PER_SEC)
		if not info["hello"] and _clock - float(info["since"]) > NetProtocol.HELLO_TIMEOUT and not peer in _kick:
			_kick.append(peer)
	_update_queues(delta)
	var step: float = 1.0 / NetProtocol.TICK_RATE
	var codes: Array = rooms.keys()
	var running: Array = rooms.values()
	# Rooms share nothing, so a busy server steps them on all its processor cores
	if running.size() > 1:
		var work: Callable = func(i: int) -> void: _step_room(running[i], step)
		var task: int = WorkerThreadPool.add_group_task(work, running.size(), -1, true, "rooms")
		WorkerThreadPool.wait_for_group_task_completion(task)
	elif running.size() == 1:
		_step_room(running[0], step)
	for code: String in codes:
		var room: NetRoom = rooms[code]
		_send_outbox(room)
		_collect_receipts(room)
		if room.state == NetRoom.State.CLOSED:
			_close_room(code)
	for peer: int in _kick:
		if _enet != null and peers.has(peer):
			_enet.disconnect_peer(peer)
	_kick.clear()
	if not _receipts.is_empty():
		_write_receipt(_receipts.pop_front())
	_stats.end_tick()
	if stats_every > 0.0 and _stats.elapsed() >= stats_every and _enet != null:
		print("[stats] ", _stats.report(peers.size(), rooms.size(), _enet.host))


## Runs on a worker thread: touches only this room.
func _step_room(room: NetRoom, step: float) -> void:
	room.step(step)
	room.encode_outbox()


func _close_room(code: String) -> void:
	rooms.erase(code)
	for token: String in sessions.keys():
		var s: Dictionary = sessions[token]
		if s["room"] == code:
			s["room"] = ""
			if int(s["peer"]) == 0:
				sessions.erase(token)
	for peer: int in peers:
		if peers[peer]["room"] == code:
			peers[peer]["room"] = ""
	_log("room %s closed" % code)


# --- Connections ---------------------------------------------------------------------

func _on_peer_connected(peer: int) -> void:
	peers[peer] = {"name": "PLAYER", "character": "rammer", "look": {}, "heroes": 0, "hello": false, "room": "", "queue": -1, "seats": NetProtocol.QUICK_DEFAULT,
		"queued_at": 0.0, "budget": float(NetProtocol.MAX_COMMANDS_PER_SEC),
		"packets": float(NetProtocol.MAX_PACKETS_PER_SEC), "since": _clock, "token": "", "sent_look": {}, "account": "", "progress": null, "tag": "", "ban": {}}
	_enet.get_peer(peer).set_timeout(32, NetProtocol.DROP_MIN_MS, NetProtocol.DROP_MAX_MS)
	_log("peer %d connected (%d online)" % [peer, peers.size()])


func _on_peer_disconnected(peer: int) -> void:
	if not peers.has(peer):
		return
	var info: Dictionary = peers[peer]
	var token: String = info["token"]
	var room: NetRoom = rooms.get(info["room"], null)
	if room != null and room.drop_member(peer) and sessions.has(token):
		# Lost mid-match: keep the seat, a bot plays until the phone is back
		sessions[token] = {"peer": 0, "was": peer, "room": room.code}
		_log("peer %d dropped out of room %s, seat kept" % [peer, room.code])
	else:
		_leave_room(peer)
		sessions.erase(token)
	if room != null:
		_send_outbox(room)
	peers.erase(peer)
	if int(info["queue"]) >= 0:
		_send_queue_state()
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
		if peers.has(peer) and _enet.get_peer(peer).is_active():
			_enet.set_target_peer(peer)
			_enet.put_packet(bytes)


func _send_outbox(room: NetRoom) -> void:
	for item: Array in room.take_outbox():
		var targets: PackedInt32Array = item[0]
		if targets.is_empty():
			targets = room.peers()
		_send_bytes(targets, int(item[1]), item[2] if item[2] is PackedByteArray else NetProtocol.encode(item[2]))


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
	if float(info["packets"]) < 1.0:
		return
	info["packets"] = float(info["packets"]) - 1.0
	var kind: int = msg[0]
	if kind == NetProtocol.C_HELLO:
		_hello(peer, info, msg)
		return
	if not info["hello"]:
		return
	match kind:
		NetProtocol.C_LAUNCH, NetProtocol.C_ABILITY, NetProtocol.C_EMOTE, NetProtocol.C_PICK:
			if float(info["budget"]) < 1.0:
				return
			info["budget"] = float(info["budget"]) - 1.0
			var room: NetRoom = rooms.get(info["room"], null)
			if room == null:
				return
			if kind == NetProtocol.C_LAUNCH and msg.size() >= 3:
				if not room.launch(peer, msg[1], msg[2]) and msg.size() >= 4 and typeof(msg[3]) == TYPE_INT:
					_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_REFUSED, msg[3]])
			elif kind == NetProtocol.C_ABILITY:
				room.use_ability(peer, msg[1] if msg.size() >= 2 else false)
			elif kind == NetProtocol.C_EMOTE and msg.size() >= 2:
				room.emote(peer, msg[1])
			elif kind == NetProtocol.C_PICK and msg.size() >= 4:
				room.pick(peer, msg[1], msg[2], msg[3])
		NetProtocol.C_QUICK:
			_leave_room(peer)
			if not _may_play(peer, info):
				return
			info["queue"] = NetProtocol.valid_mode(msg[1] if msg.size() > 1 else 0)
			info["arena"] = _arena_from(msg)
			info["seats"] = NetProtocol.valid_seats(msg[3] if msg.size() > 3 else 0)
			info["queued_at"] = _clock
			_send_queue_state()
		NetProtocol.C_CREATE:
			_leave_room(peer)
			if not _may_play(peer, info):
				return
			var room: NetRoom = _new_room()
			room.mode = NetProtocol.valid_mode(msg[1] if msg.size() > 1 else 0)
			room.arena_id = _arena_from(msg)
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
			elif room.members.any(func(m: Dictionary) -> bool: return _keep_apart(peer, int(m["peer"]))):
				_error(peer, "You can't join that room")
			elif not _may_play(peer, info):
				return
			else:
				_leave_room(peer)
				_join(peer, room)
		NetProtocol.C_START:
			var room: NetRoom = rooms.get(info["room"], null)
			if room != null and room.host_peer == peer:
				var bots: int = int(msg[1]) if msg.size() > 1 and typeof(msg[1]) == TYPE_INT else 0
				if room.begin_pick(bots):
					_log("room %s picks heroes: %d players" % [room.code, room.draft.seats.size()])
		NetProtocol.C_LEAVE:
			_leave_room(peer)
		NetProtocol.C_PROFILE:
			info["name"] = NameFilter.safe(msg[1] if msg.size() > 1 else "")
			info["look"] = _look_from(msg[2] if msg.size() > 2 else {})
			info["sent_look"] = info["look"]
			info["heroes"] = HeroDraft.clean_mask(msg[3] if msg.size() > 3 else 0)
			_check_owned(peer, info)
		NetProtocol.C_ACCOUNT:
			if accounts != null and msg.size() >= 3 and (info["account"] in ["", msg[1]] or info["room"] == "") and float(info["budget"]) >= ACCOUNT_COST:
				info["budget"] = float(info["budget"]) - ACCOUNT_COST
				var progress: PlayerProgress = accounts.progress_for(msg[1], msg[2])
				if progress != null:
					info["account"] = msg[1]
					info["progress"] = progress
					info["tag"] = AccountProtocol.tag_of(msg[1])
					_check_owned(peer, info)
		NetProtocol.C_CHARACTER:
			var cid: String = str(msg[1]) if msg.size() > 1 else ""
			if CharacterRoster.ids().has(cid):
				info["character"] = cid
				var room: NetRoom = rooms.get(info["room"], null)
				if room != null:
					room.set_character(peer, cid)
		NetProtocol.C_REPORT:
			if accounts != null and msg.size() >= 3 and float(info["budget"]) >= ACCOUNT_COST:
				info["budget"] = float(info["budget"]) - ACCOUNT_COST
				var known: bool = info["tag"] != "" and AccountProtocol.is_tag(msg[1]) and _met.get(info["tag"], {}).has(msg[1])
				var taken: bool = known and accounts.desk.report(msg[1], info["tag"], msg[2], int(Time.get_unix_time_from_system()))
				_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_REPORTED, str(msg[1]), taken])
				_log("report %s" % ("taken" if taken else "refused"))


func _hello(peer: int, info: Dictionary, msg: Array) -> void:
	var version: int = int(msg[1]) if msg.size() > 1 and typeof(msg[1]) == TYPE_INT else -1
	if version != NetProtocol.VERSION:
		_error(peer, "This server runs a different version of the game. Update the app.")
		_kick.append(peer)
		return
	if info["hello"]:
		return
	var token: String = str(msg[4]) if msg.size() > 4 else ""
	if _resume(peer, info, token):
		return
	if _welcomed_players() >= max_players:
		_error(peer, "The server is full right now. Try again in a minute.")
		_kick.append(peer)
		return
	info["hello"] = true
	info["token"] = NetSecurity.make_token()
	sessions[info["token"]] = {"peer": peer, "was": peer, "room": ""}
	info["name"] = NameFilter.safe(msg[2] if msg.size() > 2 else "")
	var cid: String = str(msg[3]) if msg.size() > 3 else ""
	info["character"] = cid if CharacterRoster.ids().has(cid) else "rammer"
	info["look"] = _look_from(msg[5] if msg.size() > 5 else {})
	info["sent_look"] = info["look"]
	info["heroes"] = HeroDraft.clean_mask(msg[6] if msg.size() > 6 else 0)
	_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_WELCOME, peer, info["token"], false])
	_check_owned(peer, info)


## A phone with a ticket for a match that is still going gets its fighter back,
## even if the server hasn't noticed yet that its old connection is dead.
func _resume(peer: int, info: Dictionary, token: String) -> bool:
	if not sessions.has(token):
		return false
	var session: Dictionary = sessions[token]
	var old: int = int(session["was"])
	var code: String = str(peers[old]["room"]) if peers.has(old) else str(session["room"])
	var room: NetRoom = rooms.get(code, null)
	if room == null or not room.rejoin(old, peer):
		return false
	if peers.has(old):
		var before: Dictionary = peers[old]
		info["name"] = before["name"]
		info["look"] = before["look"]
		info["sent_look"] = before["sent_look"]
		info["heroes"] = before["heroes"]
		info["character"] = before["character"]
		info["account"] = before["account"]
		info["progress"] = before["progress"]
		info["tag"] = before["tag"]
		info["ban"] = before["ban"]
		before["room"] = ""
		before["token"] = ""
		_kick.append(old)
	info["hello"] = true
	info["token"] = token
	info["room"] = code
	sessions[token] = {"peer": peer, "was": peer, "room": code}
	_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_WELCOME, peer, token, true])
	_send_outbox(room)
	_log("peer %d is back in room %s" % [peer, code])
	return true


func _welcomed_players() -> int:
	var n: int = 0
	for peer: int in peers:
		if peers[peer]["hello"]:
			n += 1
	return n


## The arena asked for in a quick match or new room; "random" if it isn't one.
func _arena_from(msg: Array) -> String:
	var arena: String = str(msg[2]) if msg.size() > 2 else "random"
	return arena if _arena_ok(arena) else "random"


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
	if room.add_member(peer, info["name"], info["character"], info["look"], info["heroes"], info["account"], _items_of(info)):
		info["room"] = room.code
		info["queue"] = -1
		_note_met(info["tag"], room)
	_send_outbox(room)


func _new_room() -> NetRoom:
	var room := NetRoom.new(_new_code(), _rng.randi())
	if accounts != null:
		room.receipt_id = NetSecurity.make_token()
	return room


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
		_collect_receipts(room)
	if was_queued:
		_send_queue_state()


# --- Accounts (D-091) --------------------------------------------------------------------

func _checks_owned() -> bool:
	return accounts != null and not accounts.test_tools


## Leaves a player only the heroes and looks their account owns, whatever the
## phone says, and tells the phone which heroes that is. Without an account: what
## a new player has.
func _check_owned(peer: int, info: Dictionary) -> void:
	if _checks_owned():
		var p: PlayerProgress = info["progress"]
		info["heroes"] = RewardRules.heroes_of(p if p != null else PlayerProgress.create(), int(Time.get_unix_time_from_system()))
		info["look"] = RewardRules.look_of(p, info["sent_look"])
		_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_HEROES, info["heroes"]])
	if info["tag"] != "":
		info["look"] = info["look"].merged({"tag": info["tag"]}, true)
		var standing: Dictionary = accounts.desk.standing(info["account"], int(Time.get_unix_time_from_system()))
		info["ban"] = standing["ban"]
		if standing["name"] != "":
			info["name"] = standing["name"]
	var room: NetRoom = rooms.get(info["room"], null)
	if room != null:
		room.set_look(peer, info["look"], info["heroes"], info["account"], _items_of(info))


func _items_of(info: Dictionary) -> Variant:
	if not _checks_owned():
		return null
	return info["progress"].items if info["progress"] != null else {}


## The account was saved: a hero bought a moment ago can be used at once.
func _on_account_played(id: String, progress: PlayerProgress) -> void:
	for peer: int in peers:
		if peers[peer]["account"] == id:
			peers[peer]["progress"] = progress
			_check_owned(peer, peers[peer])
			if not peers[peer]["ban"].is_empty():
				_stop_waiting(peer)


# --- Player safety (D-094) -----------------------------------------------------------------

## A phone's look, without the player id: only we say whose it is.
func _look_from(sent: Variant) -> Dictionary:
	var look: Dictionary = PlayerLook.clean(sent)
	look.erase("tag")
	return look


## Matches on our own server need an account that isn't banned. Says why not.
func _may_play(peer: int, info: Dictionary) -> bool:
	if not _checks_owned():
		return true
	if info["account"] == "":
		_error(peer, "Your account isn't ready yet. Try again in a moment.")
		return false
	if not info["ban"].is_empty():
		_error(peer, SafetyDesk.ban_text(info["ban"]))
		return false
	return true


## Banned while looking for a match or waiting in a room. A running match is played out.
func _stop_waiting(peer: int) -> void:
	var info: Dictionary = peers[peer]
	var room: NetRoom = rooms.get(info["room"], null)
	if int(info["queue"]) >= 0 or (room != null and room.state == NetRoom.State.LOBBY):
		_leave_room(peer)
		_error(peer, SafetyDesk.ban_text(info["ban"]))


## One of them has blocked the other.
func _keep_apart(a: int, b: int) -> bool:
	if not peers.has(a) or not peers.has(b):
		return false
	for pair: Array in [[peers[a], peers[b]], [peers[b], peers[a]]]:
		if pair[0]["progress"] != null and pair[1]["tag"] != "" and pair[0]["progress"].blocked.has(pair[1]["tag"]):
			return true
	return false


## The next `seats` players for one match, longest waiting first, without anyone
## who has blocked, or is blocked by, someone already in it.
func _pick_group(waiting: Array[int], seats: int) -> Array[int]:
	var out: Array[int] = []
	for peer: int in waiting:
		if out.size() < seats and not out.any(_keep_apart.bind(peer)):
			out.append(peer)
	return out


func _note_met(tag: String, room: NetRoom) -> void:
	if tag == "":
		return
	for m: Dictionary in room.members:
		var other: String = PlayerLook.tag_of(m["look"])
		if other != "" and other != tag:
			for pair: Array in [[tag, other], [other, tag]]:
				if not _met.has(pair[0]):
					_met[pair[0]] = {}
				_met[pair[0]][pair[1]] = _clock
	if _clock < _met_sweep:
		return
	_met_sweep = _clock + 3600.0
	for who: String in _met.keys():
		for other: String in _met[who].keys():
			if _clock - float(_met[who][other]) > MET_FOR:
				_met[who].erase(other)
		if _met[who].is_empty():
			_met.erase(who)


func _collect_receipts(room: NetRoom) -> void:
	for r: Dictionary in room.take_receipts():
		r["id"] = room.receipt_id
		_receipts.append(r)


func _write_receipt(r: Dictionary) -> void:
	accounts.add_receipt(r["account"], r["id"], r["summary"], r["left"], r["away"], int(Time.get_unix_time_from_system()))


# --- Quick match -------------------------------------------------------------------------

func _queued(mode: int, seats: int) -> Array[int]:
	var out: Array[int] = []
	for peer: int in peers:
		if int(peers[peer]["queue"]) == mode and int(peers[peer]["seats"]) == seats:
			out.append(peer)
	out.sort_custom(func(a: int, b: int) -> bool: return float(peers[a]["queued_at"]) < float(peers[b]["queued_at"]))
	return out


## Every line people can wait in, as [mode, seats].
static func queues() -> Array[Array]:
	var out: Array[Array] = []
	for mode: int in [NetProtocol.MODE_ELIMINATION, NetProtocol.MODE_CAPTURE]:
		for seats: int in NetProtocol.QUICK_SIZES:
			out.append([mode, seats])
	return out


func _update_queues(delta: float) -> void:
	_lobby_clock += delta
	for line: Array in queues():
		var mode: int = line[0]
		var seats: int = line[1]
		var waiting: Array[int] = _queued(mode, seats)
		if waiting.is_empty():
			continue
		var waited: float = _clock - float(peers[waiting[0]]["queued_at"])
		var group: Array[int] = _pick_group(waiting, seats)
		if group.size() >= seats or waited >= NetProtocol.quick_wait(seats):
			var room: NetRoom = _new_room()
			room.quick = true
			room.mode = mode
			rooms[room.code] = room
			var votes: Array[String] = []
			for peer: int in group:
				votes.append(str(peers[peer].get("arena", "random")))
				_join(peer, room)
			room.arena_id = votes[_rng.randi_range(0, votes.size() - 1)]
			room.begin_pick(seats - room.members.size())
			_send_outbox(room)
			_log("quick match %s: %d players + bots, %d seats" % [room.code, room.members.size(), seats])
	if _lobby_clock >= 1.0:
		_lobby_clock = 0.0
		_send_queue_state()


func _send_queue_state() -> void:
	for line: Array in queues():
		var waiting: Array[int] = _queued(line[0], line[1])
		if waiting.is_empty():
			continue
		var left: float = maxf(0.0, NetProtocol.quick_wait(line[1]) - (_clock - float(peers[waiting[0]]["queued_at"])))
		for peer: int in waiting:
			var players: Array = []
			for other: int in waiting:
				if other == peer or not _keep_apart(peer, other):
					players.append({"peer": other, "name": peers[other]["name"], "character": peers[other]["character"],
						"look": peers[other]["look"], "host": false})
			var info: Dictionary = {"code": "", "phase": "queue", "quick": true, "mode": line[0], "seats": line[1], "players": players,
				"wait": left, "max": NetProtocol.MAX_PLAYERS}
			_send(peer, NetProtocol.CHANNEL_RELIABLE, [NetProtocol.S_LOBBY, info])


func _log(text: String) -> void:
	var line: String = "[server] " + text
	print(line)
	log_line.emit(line)
