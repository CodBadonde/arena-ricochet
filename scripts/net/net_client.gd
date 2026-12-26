class_name NetClient
extends Node
## The phone's connection to a game server (D-037). Sends commands and turns
## server packets into signals. Knows nothing about screens or the simulation.

signal connected
signal connection_failed(text: String)
signal disconnected
signal welcomed
signal server_error(text: String)
signal lobby_changed(info: Dictionary)
signal match_started(setup: Dictionary)
signal snapshot_received(msg: Array)
signal events_received(msg: Array)
signal match_finished(msg: Array)
signal launch_refused(msg: Array)
signal heroes_checked
## The server took a report about player `tag`, or couldn't.
signal reported(tag: String, taken: bool)

## Seconds to wait for a server before giving up.
const CONNECT_TIMEOUT: float = 6.0

var address: String = ""
var port: int = NetProtocol.DEFAULT_PORT
var peer_id: int = 0
var is_welcomed: bool = false
var player_name: String = "PLAYER"
var character: String = "rammer"
## Avatar, border and title for other players to see (PlayerLook).
var look: Dictionary = {}
## The heroes this player can use (HeroDraft.mask).
var heroes: int = 0
## Ticket from the server: shows it who we are after a lost connection (D-043).
var session_token: String = ""
## The last welcome put us back into a match that is still running.
var resumed: bool = false
## The heroes the server lets us use, -1 if it takes our word for it (D-091).
var checked_heroes: int = -1
## Gives [id, key] of the account to play for, [] for none (Account.for_match).
var account_for: Callable
var connect_timeout: float = CONNECT_TIMEOUT

var _enet: ENetMultiplayerPeer
var _was_connected: bool = false
var _connect_clock: float = 0.0
## Commands sent before the server said welcome go out once it does.
var _pending: Array[Array] = []


func connect_to(p_address: String, p_port: int = NetProtocol.DEFAULT_PORT) -> Error:
	close()
	address = p_address.strip_edges()
	port = p_port
	_enet = ENetMultiplayerPeer.new()
	var err: Error = _enet.create_client(address, port, NetProtocol.CHANNEL_COUNT)
	if err != OK:
		_enet = null
		connection_failed.emit("Could not reach %s" % address)
		return err
	err = _enet.host.dtls_client_setup(address, NetSecurity.client_options(address))
	if err != OK:
		close()
		connection_failed.emit("Could not start a secure connection to %s" % address)
		return err
	_connect_clock = 0.0
	return OK


func close() -> void:
	if _enet != null:
		_enet.close()
	_enet = null
	_was_connected = false
	is_welcomed = false
	checked_heroes = -1
	peer_id = 0
	_pending.clear()


func is_active() -> bool:
	return _enet != null


func is_connected_to(p_address: String, p_port: int) -> bool:
	return _enet != null and address == p_address.strip_edges() and port == p_port


func _physics_process(delta: float) -> void:
	if _enet == null:
		return
	_enet.poll()
	if _enet == null:
		return
	var status: MultiplayerPeer.ConnectionStatus = _enet.get_connection_status()
	if status == MultiplayerPeer.CONNECTION_CONNECTED and not _was_connected:
		_was_connected = true
		_enet.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).set_timeout(32, NetProtocol.DROP_MIN_MS, NetProtocol.DROP_MAX_MS)
		connected.emit()
		_put([NetProtocol.C_HELLO, NetProtocol.VERSION, player_name, character, session_token, look, heroes])
	elif status == MultiplayerPeer.CONNECTION_DISCONNECTED:
		var was: bool = _was_connected
		close()
		if was:
			disconnected.emit()
		else:
			connection_failed.emit("No game server at %s" % address)
		return
	elif status == MultiplayerPeer.CONNECTION_CONNECTING:
		_connect_clock += delta
		if _connect_clock > connect_timeout:
			close()
			connection_failed.emit("No game server at %s" % address)
			return
	while _enet != null and _enet.get_available_packet_count() > 0:
		var msg: Array = NetProtocol.decode(_enet.get_packet())
		if not msg.is_empty():
			_receive(msg)


func _receive(msg: Array) -> void:
	match int(msg[0]):
		NetProtocol.S_WELCOME:
			peer_id = int(msg[1])
			session_token = str(msg[2])
			resumed = bool(msg[3])
			is_welcomed = true
			send_account()
			welcomed.emit()
			for queued: Array in _pending:
				_put(queued)
			_pending.clear()
		NetProtocol.S_ERROR:
			server_error.emit(str(msg[1]))
		NetProtocol.S_LOBBY:
			lobby_changed.emit(msg[1] as Dictionary)
		NetProtocol.S_START:
			match_started.emit(msg[1] as Dictionary)
		NetProtocol.S_SNAPSHOT:
			snapshot_received.emit(msg)
		NetProtocol.S_EVENTS:
			events_received.emit(msg)
		NetProtocol.S_OVER:
			match_finished.emit(msg)
		NetProtocol.S_REFUSED:
			launch_refused.emit(msg)
		NetProtocol.S_REPORTED:
			reported.emit(str(msg[1]), bool(msg[2]))
		NetProtocol.S_HEROES:
			checked_heroes = int(msg[1])
			heroes_checked.emit()


## Time for a message to reach the server and come back, in seconds.
func round_trip() -> float:
	if _enet == null or not is_welcomed:
		return 0.0
	return _enet.get_peer(MultiplayerPeer.TARGET_PEER_SERVER).get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME) / 1000.0


func _put(message: Array, reliable: bool = true) -> void:
	if _enet == null:
		return
	_enet.transfer_channel = NetProtocol.CHANNEL_RELIABLE
	_enet.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if reliable else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	_enet.set_target_peer(MultiplayerPeer.TARGET_PEER_SERVER)
	_enet.put_packet(NetProtocol.encode(message))


## Sends a lobby command now, or as soon as the server has said welcome.
func send_command(message: Array) -> void:
	if is_welcomed:
		_put(message)
	else:
		_pending.append(message)


func quick_match(mode: int) -> void:
	send_command([NetProtocol.C_QUICK, mode])


func create_room(mode: int, arena_id: String) -> void:
	send_command([NetProtocol.C_CREATE, mode, arena_id])


func join_room(code: String) -> void:
	send_command([NetProtocol.C_JOIN, code])


func start_room(bots: int) -> void:
	send_command([NetProtocol.C_START, bots])


func leave() -> void:
	if not is_welcomed:
		session_token = ""  # the seat we had is no longer wanted
	if is_welcomed:
		_put([NetProtocol.C_LEAVE])
	_pending.clear()


func set_character(cid: String) -> void:
	character = cid
	if is_welcomed:
		_put([NetProtocol.C_CHARACTER, cid])


## Tells our own server whose rewards the matches count for.
func send_account() -> void:
	var who: Array = account_for.call() if account_for.is_valid() else []
	if is_welcomed and who.size() == 2:
		_put([NetProtocol.C_ACCOUNT, who[0], who[1]])


## Tells a server we are already on about a new name or look.
func set_profile(p_name: String, p_look: Dictionary, p_heroes: int) -> void:
	if p_name == player_name and p_look == look and p_heroes == heroes:
		return
	player_name = p_name
	look = p_look
	heroes = p_heroes
	if is_welcomed:
		_put([NetProtocol.C_PROFILE, player_name, look, heroes])


## Shows the others which hero we are looking at, or locks it in (D-086).
func send_pick(cid: String, lock: bool, skin: String) -> void:
	if is_welcomed:
		_put([NetProtocol.C_PICK, cid, lock, skin])


func send_launch(dir: Vector2, power: float, seq: int = 0) -> void:
	if is_welcomed:
		_put([NetProtocol.C_LAUNCH, dir, power, seq])


func send_emote(index: int) -> void:
	if is_welcomed:
		_put([NetProtocol.C_EMOTE, index])


func send_report(tag: String, reason: String) -> void:
	if is_welcomed:
		_put([NetProtocol.C_REPORT, tag, reason])


func send_ability(next_shot: bool = false) -> void:
	if is_welcomed:
		_put([NetProtocol.C_ABILITY, next_shot])
