extends Node
## Autoload "GooglePlay" (D-088): the phone's half of Google Play sign-in. Gets a
## one-time code from Google Play that our server can check (GoogleCheck). Google
## signs players in by itself when the game opens, so this is normally silent.
## The Android side is in tools/android/playgames. Everywhere but Android, and
## until CLIENT_ID is filled in, this does nothing.

## `code` is "" if the player isn't signed in to Google Play or it didn't work.
signal answered(code: String)

## Client id of the "Web application" client in Google Cloud. Public, not a
## secret; the secret that belongs to it stays on the server. Empty until the
## Google setup is done (docs/GOOGLE_SIGN_IN.md). tools/android/build_playgames.sh
## reads this line too, so keep it on one line.
const CLIENT_ID: String = ""

const JAVA_CLASS: String = "com.codbadonde.playgames.PlayGamesBridge"
## Seconds before giving up. With `ask` the player may be reading Google's page.
const PATIENCE: float = 8.0
const PATIENCE_ASKED: float = 180.0
## PlayGamesBridge.state()
const WORKING: int = 1

## Tests on a computer: play the part of this Google player.
var fake: String = ""

var _java: JavaClass
var _runtime: Object
var _left: float = 0.0


func _ready() -> void:
	set_process(false)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--fake-google="):  # with tools/net/fake_google.py
			fake = arg.trim_prefix("--fake-google=")
	if CLIENT_ID == "" or OS.get_name() != "Android" or not Engine.has_singleton("AndroidRuntime"):
		return
	_runtime = Engine.get_singleton("AndroidRuntime")
	_java = JavaClassWrapper.wrap(JAVA_CLASS)
	if _java == null:
		push_warning("GooglePlay: this build has no Google Play library")


func available() -> bool:
	return _java != null or fake != ""


## Asks for a code; `answered` follows, never in the same frame. With `ask`,
## Google may show its sign-in page.
func request_code(ask: bool) -> void:
	if fake != "":
		var signed_in: bool = fake != "nobody"
		_answer.call_deferred("%s.%s" % [fake, AccountProtocol.make_id()] if signed_in else "")
		return
	if _java == null:
		_answer.call_deferred("")
		return
	_java.start(_runtime.getActivity(), CLIENT_ID, ask)
	_left = PATIENCE_ASKED if ask else PATIENCE
	set_process(true)


## Java answers on another thread, so it is asked each frame instead.
func _process(delta: float) -> void:
	_left -= delta
	if int(_java.state()) != WORKING:
		_answer(str(_java.takeCode()))
	elif _left <= 0.0:
		_answer("")


func _answer(code: String) -> void:
	set_process(false)
	answered.emit(code)
