class_name GoogleCheck
extends Node
## Asks Google who a phone's player is (D-088). Runs only on the server. The
## phone hands over a one-time code from Google Play; the server trades it for
## the player's id, using a secret that only it and Google know. So a changed app
## can't claim to be someone else. The id is all we ask for, and Google's access
## token is thrown away at once.
## https://developer.android.com/games/pgs/android/server-access

const TOKEN_URL: String = "https://oauth2.googleapis.com/token"
const PLAYER_URL: String = "https://games.googleapis.com/games/v1/players/me?fields=playerId"
## Seconds for each of the two questions. Together less than AccountClient.TIMEOUT.
const TIMEOUT: float = 3.5
const MAX_AT_ONCE: int = 32
const MAX_CODE: int = 2048

var client_id: String = ""

var _secret: String = ""
var _token_url: String = TOKEN_URL
var _player_url: String = PLAYER_URL
var _busy: int = 0


## Reads the file Google Cloud gives for the "Web application" client. It holds a
## secret: it lives on the server only, never in the repo.
func load_client(path: String) -> bool:
	if not FileAccess.file_exists(path):
		return false
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if not data is Dictionary or not data.get("web") is Dictionary:
		return false
	client_id = str(data["web"].get("client_id", ""))
	_secret = str(data["web"].get("client_secret", ""))
	return is_on()


## Tests: a stand-in for Google (tools/net/fake_google.py).
func use_server(url: String) -> void:
	_token_url = url + "/token"
	_player_url = url + "/player"


func is_on() -> bool:
	return client_id != "" and _secret != ""


static func is_code(value: Variant) -> bool:
	return typeof(value) == TYPE_STRING and value != "" and value.length() <= MAX_CODE


## The player's id at Google, "" if Google doesn't vouch for the code or can't
## be reached. A code works once.
func player_for(code: String) -> String:
	if not is_on() or _busy >= MAX_AT_ONCE:
		return ""
	_busy += 1
	var player: String = await _ask_google(code)
	_busy -= 1
	return player


func _ask_google(code: String) -> String:
	var fields: Dictionary = {"grant_type": "authorization_code", "code": code, "client_id": client_id,
		"client_secret": _secret, "redirect_uri": ""}
	var body: PackedStringArray = []
	for key: String in fields:
		body.append(key + "=" + String(fields[key]).uri_encode())
	var token: Dictionary = await _fetch(_token_url, ["Content-Type: application/x-www-form-urlencoded"], HTTPClient.METHOD_POST, "&".join(body))
	if typeof(token.get("access_token")) != TYPE_STRING:
		return ""
	var player: Dictionary = await _fetch(_player_url, ["Authorization: Bearer " + token["access_token"]], HTTPClient.METHOD_GET, "")
	return player["playerId"] if typeof(player.get("playerId")) == TYPE_STRING else ""


## The JSON answer, {} if it failed. Logs what went wrong, never codes or tokens.
func _fetch(url: String, headers: PackedStringArray, method: HTTPClient.Method, body: String) -> Dictionary:
	var http := HTTPRequest.new()
	http.timeout = TIMEOUT
	# Not use_threads: that waits for a silent Google with the whole server on hold
	http.body_size_limit = 64 * 1024
	add_child(http)
	var out: Dictionary = {}
	if http.request(url, headers, method, body) == OK:
		var reply: Array = await http.request_completed
		var data: Variant = JSON.parse_string((reply[3] as PackedByteArray).get_string_from_utf8()) if reply[0] == HTTPRequest.RESULT_SUCCESS else null
		if reply[1] == 200 and data is Dictionary:
			out = data
		else:
			var why: String = str(data["error"]) if data is Dictionary and typeof(data.get("error")) == TYPE_STRING else ""
			print("[google] %s: result %d, status %d %s" % [url.get_slice("?", 0), reply[0], reply[1], why])
	http.queue_free()
	return out
