extends Node
## Online play on the phone (D-037). Autoload "Online": keeps the server
## connection alive across screens, can host a game server inside the app
## ("host on this phone", for Wi-Fi play and testing without a hosting box),
## and builds the NetMirror the moment a match starts so no packet is missed.

signal status_changed(text: String)
signal lobby_changed(info: Dictionary)
signal match_ready
signal failed(text: String)

var client: NetClient
## Only set while this phone hosts a server.
var local_server: NetServer
## The match being played or about to be shown (null when none).
var mirror: NetMirror
var lobby: Dictionary = {}
var last_error: String = ""


func _ready() -> void:
	client = NetClient.new()
	client.name = "NetClient"
	add_child(client)
	client.connected.connect(func() -> void: status_changed.emit("Connected"))
	client.connection_failed.connect(_on_failed)
	client.disconnected.connect(func() -> void:
		lobby = {}
		_on_failed("Lost connection to the server"))
	client.server_error.connect(_on_failed)
	client.lobby_changed.connect(func(info: Dictionary) -> void:
		lobby = info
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
			mirror.on_over(msg))


func _on_failed(text: String) -> void:
	last_error = text
	failed.emit(text)


func _on_match_started(setup: Dictionary) -> void:
	mirror = NetMirror.new(setup)
	lobby = {}
	match_ready.emit()


## Connects (if needed) to `address`, then sends `command` once welcomed.
func request(address: String, command: Array) -> void:
	var host: String = address.strip_edges()
	if host == "":
		_on_failed("Type the server address first")
		return
	client.player_name = player_name()
	client.character = GameSettings.player_character
	if not client.is_connected_to(host, NetProtocol.DEFAULT_PORT):
		status_changed.emit("Connecting to %s…" % host)
		if client.connect_to(host, NetProtocol.DEFAULT_PORT) != OK:
			return
	else:
		client.set_character(GameSettings.player_character)
	client.send_command(command)


func player_name() -> String:
	var n: String = GameSettings.online_name.strip_edges()
	return NetProtocol.clean_name(n if n != "" else CharacterRoster.display_name(GameSettings.player_character))


## Starts a game server inside the app. Other phones on the same Wi-Fi can join.
func host_here() -> bool:
	if local_server != null and local_server.is_running():
		return true
	local_server = NetServer.new()
	local_server.name = "LocalServer"
	add_child(local_server)
	if local_server.start(NetProtocol.DEFAULT_PORT) != OK:
		local_server.queue_free()
		local_server = null
		_on_failed("Could not start a server on this phone")
		return false
	return true


## Until there is a public server, an empty (or this phone's own) address means
## games are hosted here.
func uses_own_phone() -> bool:
	return GameSettings.server_address.strip_edges() in ["", "127.0.0.1"]


## Where to play, starting the server inside the app first if it is needed.
## "" if that failed (the `failed` signal says why).
func play_address() -> String:
	if not uses_own_phone():
		return GameSettings.server_address.strip_edges()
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
	client.leave()
	lobby = {}
	mirror = null


func send_launch(dir: Vector2, power: float) -> void:
	client.send_launch(dir, power)


func send_emote(index: int) -> void:
	client.send_emote(index)


func send_ability() -> void:
	client.send_ability()
