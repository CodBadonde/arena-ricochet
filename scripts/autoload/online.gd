extends Node
## Online play on the phone (D-037). Autoload "Online": keeps the server
## connection alive across screens, can host a game server inside the app
## ("host on this phone", for Wi-Fi play and testing without a hosting box),
## and builds the NetMirror the moment a match starts so no packet is missed.

signal status_changed(text: String)
signal lobby_changed(info: Dictionary)
signal match_ready
signal failed(text: String)
## The connection dropped mid-match and we are trying to get back in (D-043).
signal reconnecting_changed(active: bool)
## Couldn't get back into the match.
signal match_lost(text: String)

const MAX_RECENT: int = 20
const SESSION_PATH: String = "user://online_session.cfg"
## Seconds between tries, and how long each may take.
const RETRY_EVERY: float = 1.0
const RETRY_TIMEOUT: float = 4.0
## A saved ticket older than this isn't worth trying after an app restart.
const SAVED_SESSION_AGE: float = 180.0

var client: NetClient
## Our public server, "" until there is one. Tests: `--official-server=127.0.0.1`.
var official_server: String = NetProtocol.OFFICIAL_SERVER
## Only set while this phone hosts a server.
var local_server: NetServer
## The match being played or about to be shown (null when none).
var mirror: NetMirror
var lobby: Dictionary = {}
var last_error: String = ""
## Why we were sent back to the ONLINE screen; it shows this once.
var lost_message: String = ""
var reconnecting: bool = false
## People met since the app was opened, last one first: {"tag", "name", "look"} (D-094).
var recent: Array[Dictionary] = []

var _rejoin_clock: float = 0.0
var _retry_in: float = 0.0
var _silent: bool = false  # trying a saved ticket at app start: no messages


func _ready() -> void:
	client = NetClient.new()
	client.name = "NetClient"
	add_child(client)
	client.account_for = func() -> Array: return Account.for_match() if on_official_server() else []
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--official-server="):
			official_server = arg.trim_prefix("--official-server=")
	client.connected.connect(func() -> void: status_changed.emit("Connected"))
	client.connection_failed.connect(func(text: String) -> void:
		if reconnecting:
			_retry_in = RETRY_EVERY
		else:
			_on_failed(text))
	client.disconnected.connect(_on_disconnected)
	client.welcomed.connect(func() -> void:
		if reconnecting and not client.resumed:
			_give_up("That match is over"))
	client.launch_refused.connect(func(msg: Array) -> void:
		if mirror != null:
			mirror.on_refused(msg))
	client.server_error.connect(_on_failed)
	client.lobby_changed.connect(func(info: Dictionary) -> void:
		_hide_blocked(info.get("players", []))
		lobby = info
		_stop_reconnecting()
		lobby_changed.emit(info))
	client.match_started.connect(_on_match_started)
	client.snapshot_received.connect(func(msg: Array) -> void:
		if mirror != null:
			mirror.on_snapshot(msg))
	client.events_received.connect(func(msg: Array) -> void:
		if mirror != null:
			mirror.on_events(msg))
	client.match_finished.connect(func(msg: Array) -> void:
		if mirror != null:
			mirror.on_over(msg)
			_forget_session())


# --- Lost connections (D-043) ---------------------------------------------------------

func _on_disconnected() -> void:
	if reconnecting:
		_retry_in = RETRY_EVERY
	elif not is_hosting() and (is_picking() or (mirror != null and not mirror.is_ending())):
		_start_reconnecting()
	else:
		lobby = {}
		_on_failed("Lost connection to the server")


## Heroes are being picked: our seat is kept if the connection drops now.
func is_picking() -> bool:
	return str(lobby.get("phase", "")) in ["pick", "ready"]


func _start_reconnecting() -> void:
	reconnecting = true
	_rejoin_clock = 0.0
	_retry_in = 0.0
	reconnecting_changed.emit(true)


func _process(delta: float) -> void:
	if not reconnecting:
		return
	_rejoin_clock += delta
	if _rejoin_clock > NetProtocol.REJOIN_WINDOW:
		_give_up("Could not reconnect. A bot is playing on for you.")
	elif not client.is_active():
		_retry_in -= delta
		if _retry_in <= 0.0:
			_retry_in = RETRY_EVERY
			client.connect_timeout = RETRY_TIMEOUT
			client.connect_to(client.address, client.port)


func _stop_reconnecting() -> void:
	if reconnecting:
		reconnecting = false
		client.connect_timeout = NetClient.CONNECT_TIMEOUT
		reconnecting_changed.emit(false)


func _give_up(text: String) -> void:
	var silent: bool = _silent
	_silent = false
	_stop_reconnecting()
	_forget_session()
	if not client.is_welcomed:
		client.close()
	if not silent:
		mirror = null
		lobby = {}
		match_lost.emit(text)


## The ticket is kept on the phone too, so a match survives the app being closed.
func _save_session() -> void:
	if is_hosting():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("session", "address", client.address)
	cfg.set_value("session", "port", client.port)
	cfg.set_value("session", "token", client.session_token)
	cfg.set_value("session", "time", Time.get_unix_time_from_system())
	cfg.save(SESSION_PATH)


func _forget_session() -> void:
	if FileAccess.file_exists(SESSION_PATH):
		DirAccess.remove_absolute(SESSION_PATH)


## The app was closed in the middle of an online match that may still be going.
func has_saved_match() -> bool:
	var cfg := ConfigFile.new()
	return cfg.load(SESSION_PATH) == OK and absf(Time.get_unix_time_from_system() - float(cfg.get_value("session", "time", 0.0))) <= SAVED_SESSION_AGE


## Called once when the app has started: goes straight back into a match that
## was still running when the app closed. Says nothing if there is none.
func resume_saved_match() -> void:
	var cfg := ConfigFile.new()
	if client.is_active() or cfg.load(SESSION_PATH) != OK:
		return
	_forget_session()
	if absf(Time.get_unix_time_from_system() - float(cfg.get_value("session", "time", 0.0))) > SAVED_SESSION_AGE:
		return
	client.set_profile(player_name(), my_look(), my_heroes())
	client.character = GameSettings.player_character
	client.session_token = str(cfg.get_value("session", "token", ""))
	client.address = str(cfg.get_value("session", "address", ""))
	client.port = int(cfg.get_value("session", "port", NetProtocol.DEFAULT_PORT))
	_silent = true
	_start_reconnecting()


func _on_failed(text: String) -> void:
	last_error = text
	failed.emit(text)


## A player we blocked can still turn up in a friend's room. Their name and title stay away.
func _hide_blocked(people: Array) -> void:
	for p: Dictionary in people:
		if is_blocked(p.get("look", {})):
			p["name"] = "BLOCKED PLAYER"
			p["look"]["title"] = ""


func is_blocked(look: Dictionary) -> bool:
	return PlayerProfile.data.blocked.has(PlayerLook.tag_of(look))


func _note_recent(bodies: Array, you: int) -> void:
	for entry: Dictionary in bodies:
		var tag: String = PlayerLook.tag_of(entry.get("look", {}))
		if tag == "" or int(entry["id"]) == you or is_blocked(entry["look"]):
			continue
		recent = recent.filter(func(r: Dictionary) -> bool: return r["tag"] != tag)
		recent.push_front({"tag": tag, "name": str(entry["name"]), "look": PlayerLook.clean(entry["look"])})
	recent = recent.slice(0, MAX_RECENT)


func _on_match_started(setup: Dictionary) -> void:
	_note_recent(setup.get("bodies", []), int(setup.get("you", -1)))
	_hide_blocked(setup.get("bodies", []))
	mirror = NetMirror.new(setup)
	lobby = {}
	_silent = false
	_stop_reconnecting()
	_save_session()
	match_ready.emit()


## Connects (if needed) to `address`, then sends `command` once welcomed.
func request(address: String, command: Array) -> void:
	var host: String = address.strip_edges()
	if host == "":
		_on_failed("Type the server address first")
		return
	if reconnecting:  # playing something new beats going back
		_silent = false
		_stop_reconnecting()
		client.close()
		client.session_token = ""
	Account.push()  # a hero bought just now has to be there before the match
	client.set_profile(player_name(), my_look(), my_heroes())
	client.character = GameSettings.player_character
	if not client.is_connected_to(host, NetProtocol.DEFAULT_PORT):
		status_changed.emit("Connecting to %s…" % host)
		if client.connect_to(host, NetProtocol.DEFAULT_PORT) != OK:
			return
	else:
		client.set_character(GameSettings.player_character)
	client.send_command(command)


func my_look() -> Dictionary:
	return PlayerLook.of(PlayerProfile.data, GameSettings.player_character)


## Everything this player can use now, free-week heroes too. Our server has the last word.
func my_heroes() -> int:
	if client.checked_heroes >= 0:
		return client.checked_heroes
	return HeroDraft.mask(CharacterRoster.ids().filter(PlayerProfile.data.can_play))


func player_name() -> String:
	return NameFilter.safe(PlayerProfile.data.player_name)


## Starts a game server inside the app. Other phones on the same Wi-Fi can join.
func host_here() -> bool:
	if local_server != null and local_server.is_running():
		return true
	local_server = NetServer.new()
	local_server.name = "LocalServer"
	local_server.max_players = NetProtocol.PHONE_MAX_PEERS
	add_child(local_server)
	if local_server.start(NetProtocol.DEFAULT_PORT) != OK:
		local_server.queue_free()
		local_server = null
		_on_failed("Could not start a server on this phone")
		return false
	return true


## True once there is a public server for everyone.
func servers_open() -> bool:
	return official_server != ""


## Only battles there move Trophies once it is open (D-078).
func on_official_server() -> bool:
	return servers_open() and client.address == official_server and not is_hosting()


## Until there is a public server, an empty (or this phone's own) address means
## games are hosted here.
func uses_own_phone() -> bool:
	var address: String = GameSettings.server_address.strip_edges()
	return address == "127.0.0.1" or (address == "" and not servers_open())


## Where to play, starting the server inside the app first if it is needed.
## "" if that failed (the `failed` signal says why).
func play_address() -> String:
	if not uses_own_phone():
		var address: String = GameSettings.server_address.strip_edges()
		return address if address != "" else official_server
	return "127.0.0.1" if host_here() else ""


func stop_hosting() -> void:
	if local_server != null:
		if client.address == "127.0.0.1":
			client.close()
		local_server.queue_free()
		local_server = null


func is_hosting() -> bool:
	return local_server != null and local_server.is_running()


## Wi-Fi addresses of this phone, for friends to type in.
func local_addresses() -> Array[String]:
	var out: Array[String] = []
	var other: Array[String] = []
	for a: String in IP.get_local_addresses():
		if a.contains(":") or a.begins_with("127.") or a.begins_with("169.254."):
			continue  # IPv6, loopback, no-network
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			out.append(a)
		else:
			other.append(a)
	return out if not out.is_empty() else other


## Leaves the current room or queue but keeps the connection.
func leave() -> void:
	_silent = false
	if reconnecting:
		client.close()
	_stop_reconnecting()
	_forget_session()
	client.leave()
	lobby = {}
	mirror = null


func send_launch(dir: Vector2, power: float) -> void:
	var seq: int = mirror.predict_launch(dir, power, client.round_trip()) if mirror != null else 0
	client.send_launch(dir, power, seq)


## True while a match is on but nothing has come from the server for a moment.
func is_stalled() -> bool:
	return reconnecting or (mirror != null and not mirror.is_ending() and mirror.silence > 1.5)


func send_emote(index: int) -> void:
	client.send_emote(index)


func send_ability(next_shot: bool = false) -> void:
	client.send_ability(next_shot)
