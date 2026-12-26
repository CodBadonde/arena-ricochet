class_name AccountServer
extends Node
## Answers phones that want to save or fetch an account (D-057). Runs beside
## NetServer in the same process, on its own UDP port, so saving never takes a
## player's place in the game. Encrypted with the same certificate.

const MAX_PEERS: int = 128
## Seconds a phone has to ask and be answered.
const PEER_TIME: float = 15.0
## Tries allowed from one network address in each WINDOW. Many phones can share
## an address on mobile networks, so these stop floods, not players.
const WINDOW: float = 600.0
const LIMITS: Dictionary = {
	AccountProtocol.CREATE: 60,
	AccountProtocol.RECOVER: 40,
	AccountProtocol.SYNC: 1200,
	AccountProtocol.NEW_CODE: 40,
	AccountProtocol.DELETE: 40,
	AccountProtocol.GOOGLE: 120,
	AccountProtocol.ADMIN: 600,
	AccountProtocol.INSIGHTS: 600,
}

var store: AccountStore
var insights: InsightStore
## See AccountStore.
var imports: bool = true
var test_tools: bool = false
var google: GoogleCheck

var _enet: ENetMultiplayerPeer
var _clock: float = 0.0
var _window_ends: float = WINDOW
var _tries: Dictionary = {}  # "address action" -> count in this window
var _peers: Dictionary = {}  # peer id -> {"since": float, "asked": bool}


func _init() -> void:
	google = GoogleCheck.new()
	add_child(google)


func start(port: int, dir: String, tls_dir: String) -> Error:
	store = AccountStore.new(dir)
	store.imports = imports
	store.test_tools = test_tools
	if not store.open():
		_log("can't use the folder %s" % dir)
		return ERR_CANT_CREATE
	insights = InsightStore.new(insights_dir(dir))
	if not insights.open():
		_log("can't use the folder %s" % insights.dir)
		return ERR_CANT_CREATE
	_enet = ENetMultiplayerPeer.new()
	var err: Error = _enet.create_server(port, MAX_PEERS, 1)
	if err == OK:
		var tls: TLSOptions = NetSecurity.server_options(tls_dir)
		err = _enet.host.dtls_server_setup(tls) if tls != null else ERR_CANT_OPEN
	if err != OK:
		_log("could not start on UDP port %d (error %d)" % [port, err])
		_enet.close()
		_enet = null
		return err
	_enet.peer_connected.connect(func(peer: int) -> void: _peers[peer] = {"since": _clock, "asked": false})
	_enet.peer_disconnected.connect(func(peer: int) -> void: _peers.erase(peer))
	_log("Google Play sign-in is %s" % ("on" if google.is_on() else "off"))
	if google.is_on() and GooglePlay.CLIENT_ID not in ["", google.client_id]:
		_log("WARNING: the app has a different Google client id, so signing in will fail")
	if test_tools:
		_log("WARNING: test tools are on, so players can give themselves anything")
	_log("listening on UDP port %d, %d accounts in %s" % [port, store.count, dir])
	return OK


## Beside the accounts, so one backup holds everything.
static func insights_dir(accounts_dir: String) -> String:
	return accounts_dir.path_join("insights")


func _exit_tree() -> void:
	if _enet != null:
		_enet.close()


func _process(delta: float) -> void:
	if _enet == null:
		return
	_clock += delta
	if _clock >= _window_ends:
		_window_ends = _clock + WINDOW
		_tries.clear()
	_enet.poll()
	insights.tick(int(Time.get_unix_time_from_system()))
	while _enet.get_available_packet_count() > 0:
		var peer: int = _enet.get_packet_peer()
		_answer(peer, _enet.get_packet())
	for peer: int in _peers.keys():
		if _clock - float(_peers[peer]["since"]) > PEER_TIME:
			_peers.erase(peer)
			_enet.disconnect_peer(peer)


func _answer(peer: int, bytes: PackedByteArray) -> void:
	if not _peers.has(peer) or _peers[peer]["asked"]:
		return
	_peers[peer]["asked"] = true
	var reply: Array = [AccountProtocol.BAD, {}]
	var msg: Array = AccountProtocol.decode_request(bytes)
	if not msg.is_empty() and msg[0] == AccountProtocol.VERSION and LIMITS.has(msg[1]):
		var action: String = msg[1]
		if _allowed(_enet.get_peer(peer).get_remote_address(), action):
			if action == AccountProtocol.GOOGLE:
				reply = await _google(msg[2])
				if not _peers.has(peer):
					return  # hung up while Google was answering
			elif action == AccountProtocol.INSIGHTS:
				if insights.add(msg[2], int(Time.get_unix_time_from_system())):
					reply = [AccountProtocol.DONE, {}]
			else:
				reply = store.handle(action, msg[2], int(Time.get_unix_time_from_system()))
		else:
			reply = [AccountProtocol.BUSY, {}]
		if action not in [AccountProtocol.SYNC, AccountProtocol.INSIGHTS] or reply[0] not in [AccountProtocol.OK_SAVED, AccountProtocol.DONE]:
			_log("%s: %s" % [action, reply[0]])
	_enet.transfer_channel = 0
	_enet.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
	_enet.set_target_peer(peer)
	_enet.put_packet(AccountProtocol.encode(reply))


func _google(args: Dictionary) -> Array:
	if not GoogleCheck.is_code(args.get("auth")):
		return [AccountProtocol.BAD, {}]
	var player: String = await google.player_for(args["auth"])
	return store.google(args, player) if player != "" else [AccountProtocol.NO_GOOGLE, {}]


func _allowed(address: String, action: String) -> bool:
	var who: String = address + " " + action
	_tries[who] = int(_tries.get(who, 0)) + 1
	return _tries[who] <= int(LIMITS[action])


func _log(text: String) -> void:
	print("[accounts] ", text)
