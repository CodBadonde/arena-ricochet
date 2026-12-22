class_name AccountClient
extends Node
## One question to the account server and its answer (D-057): connects, asks,
## reports and disconnects. Separate from NetClient, so saving works whatever
## the player is doing online.

## `status` is one of AccountProtocol's, or "" if the server couldn't be reached.
signal answered(status: String, info: Dictionary)

const TIMEOUT: float = 10.0

var _enet: ENetMultiplayerPeer
var _message: PackedByteArray
var _asked: bool = false
var _clock: float = 0.0


func is_busy() -> bool:
	return _enet != null


func ask(address: String, port: int, action: String, args: Dictionary) -> void:
	_message = AccountProtocol.encode([AccountProtocol.VERSION, action, args])
	_asked = false
	_clock = 0.0
	_enet = ENetMultiplayerPeer.new()
	if _enet.create_client(address, port, 1) != OK or _enet.host.dtls_client_setup(address, NetSecurity.client_options(address)) != OK:
		_finish.call_deferred("", {})


func _exit_tree() -> void:
	if _enet != null:
		_enet.close()


func _process(delta: float) -> void:
	if _enet == null:
		return
	_clock += delta
	_enet.poll()
	var status: MultiplayerPeer.ConnectionStatus = _enet.get_connection_status()
	if status == MultiplayerPeer.CONNECTION_CONNECTED and not _asked:
		_asked = true
		_enet.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE
		_enet.set_target_peer(MultiplayerPeer.TARGET_PEER_SERVER)
		_enet.put_packet(_message)
	if _enet.get_available_packet_count() > 0:
		var reply: Array = AccountProtocol.decode_reply(_enet.get_packet())
		if reply.is_empty():
			_finish("", {})
		else:
			_finish(reply[0], reply[1])
	elif status == MultiplayerPeer.CONNECTION_DISCONNECTED or _clock > TIMEOUT:
		_finish("", {})


func _finish(status: String, info: Dictionary) -> void:
	if _enet != null:
		_enet.close()
		_enet = null
	answered.emit(status, info)
