extends Node
## Autoload "Account" (D-057): keeps the player's progress saved online. Makes
## an account by itself the first time there is a server to reach, sends progress
## a few seconds after it changes, and picks up what another phone has saved.
## Playing never waits for any of this: progress.cfg on the phone stays the
## working copy, and everything is tried again later when there is no connection.
##
## Players signed in to Google Play get their account linked to it (D-088), and on
## a new phone that alone brings the account back. All silent, and optional.

## Anything the account screen shows has changed.
signal changed
## The progress on this phone was replaced by a save from the account.
signal progress_replaced
## The last request is finished with.
signal _idled

enum State {
	NO_SERVER,  ## there is no server yet
	OFF,        ## the player deleted the account, or was signed out
	WAITING,    ## not saved online yet, or not since the last change
	SAVED,
	CHOICE,     ## this phone and the account were both played: the player picks
	UPDATE,     ## the account was saved by a newer version of the game
}

const SAVE_PATH: String = "user://account.cfg"
## The progress a choice replaced, in case it was the wrong one.
const REPLACED_PATH: String = "user://progress_replaced.cfg"
## _asking while Google Play makes its code, before the server hears anything.
const GOOGLE_CODE: String = "google_code"
const SAVE_DELAY: float = 5.0
const RETRY_FIRST: float = 20.0
const RETRY_MAX: float = 600.0

var client: AccountClient
var state: State = State.NO_SERVER
## Two saves to pick from while state is CHOICE: {"rev", "save", "saved_at"}. With
## "id" and "key" too when it is another account, the one linked to Google Play.
var choice: Dictionary = {}
## The player closed the question; it isn't pushed at them again until the next
## launch, and stays on the account screen.
var choice_put_off: bool = false
## Why the last try to link Google Play failed: "", AccountProtocol.NO_GOOGLE or
## AccountProtocol.OTHER_GOOGLE.
var google_problem: String = ""

var _address: String = AccountProtocol.SERVER
var _port: int = AccountProtocol.DEFAULT_PORT
var _started: bool = false
## {"id", "key", "code", "next_code", "rev", "last_id", "digest", "played", "saved_at", "off", "google"}
var _a: Dictionary = {}
var _timer: float = INF
var _retry: float = RETRY_FIRST
var _asking: String = ""
var _sent: Dictionary = {}
var _callback: Callable
## Look for, or link, the Google Play player at the next sync.
var _google_due: bool = true
var _google_ask: bool = false      # Google may show its sign-in page
var _google_replace: bool = false  # let go of the Google player linked before
var _google_move: bool = false     # take the Google player from another account
## The key this phone would open a found account with. One per launch, so asking
## again after a lost reply doesn't push another phone out.
var _google_key: String = ""


func _ready() -> void:
	client = AccountClient.new()
	add_child(client)
	client.answered.connect(_on_answered)
	GooglePlay.answered.connect(_on_google_code)
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--account-server="):  # tests: 127.0.0.1:7778
			var parts: PackedStringArray = arg.trim_prefix("--account-server=").split(":")
			_address = parts[0]
			_port = int(parts[1]) if parts.size() > 1 else _port


## Called once when the app opens (never on a game server).
func start() -> void:
	if _started:
		return
	_started = true
	_a = SafeFile.load_newest(SAVE_PATH)
	_google_due = not has_google()
	PlayerProfile.changed.connect(func() -> void: _schedule(SAVE_DELAY))
	if _address == "":
		return
	if str(_a.get("off", "")) != "":
		_set_state(State.OFF)
		return
	_set_state(State.WAITING)
	_schedule(0.0)


## The player has to do something: pick a save, or update the game.
func needs_attention() -> bool:
	return state in [State.CHOICE, State.UPDATE]


func is_on() -> bool:
	return state not in [State.NO_SERVER, State.OFF]


## Linked to the player's Google Play account.
func has_google() -> bool:
	return bool(_a.get("google", false))


## The player can link Google Play now.
func can_link_google() -> bool:
	return is_on() and not has_google() and not needs_attention() and int(_a.get("rev", 0)) > 0 and GooglePlay.available()


func is_linking_google() -> bool:
	return _asking in [GOOGLE_CODE, AccountProtocol.GOOGLE]


## A new phone is still finding out if Google Play knows the player.
func is_restoring() -> bool:
	return is_on() and int(_a.get("rev", 0)) == 0 and GooglePlay.available() and (_google_due or is_linking_google()) \
		and _retry == RETRY_FIRST


## True if the account is saved but this phone never had its recovery code: it
## came in through Google Play.
func is_code_unknown() -> bool:
	return int(_a.get("rev", 0)) > 0 and str(_a.get("code", "")) == "" and not is_changing_code()


## The recovery code, "" until the server knows it.
func code() -> String:
	return str(_a.get("code", "")) if int(_a.get("rev", 0)) > 0 and str(_a.get("next_code", "")) == "" else ""


func is_changing_code() -> bool:
	return str(_a.get("next_code", "")) != ""


## Why the account is off: "deleted", "gone" or "signed_out".
func off_reason() -> String:
	return str(_a.get("off", ""))


## Unix time of the last save online, 0 if never.
func saved_at() -> int:
	return int(_a.get("saved_at", 0))


# --- What the account screen can do -------------------------------------------------

## Starts a new account with the progress on this phone.
func turn_on() -> void:
	if state != State.OFF:
		return
	_a = {}
	_google_due = true
	_set_state(State.WAITING)
	_schedule(0.0)


## The player tapped the link button. `replace` lets go of the Google player the
## account had before.
func link_google(replace: bool = false) -> void:
	if not can_link_google() or is_linking_google():
		return
	google_problem = ""
	_google_due = true
	_google_ask = true
	_google_replace = replace
	_schedule(0.0)


## A new recovery code. The old one stops working and other phones are signed out.
func change_code() -> void:
	if int(_a.get("rev", 0)) == 0 or is_changing_code():
		return
	_a["next_code"] = AccountProtocol.make_code()
	_store()
	changed.emit()
	_schedule(0.0)


## Looks up an account by its code. `on_done` gets (status, info); nothing on
## this phone changes until `use_found`.
func find(typed: String, on_done: Callable) -> void:
	var wanted: String = AccountProtocol.clean_code(typed)
	if not AccountProtocol.is_code(wanted):
		on_done.call(AccountProtocol.NO_MATCH, {})
		return
	var key: String = AccountProtocol.make_key()
	_ask_now(AccountProtocol.RECOVER, {"code": wanted, "key": key}, func(status: String, info: Dictionary) -> void:
		if status == AccountProtocol.FOUND:
			info["code"] = wanted
			info["key"] = key
			if SaveData.is_newer_format(info["save"]):
				status = "update"
			elif SaveData.clean(info["save"]).is_empty():
				status = ""
		on_done.call(status, info))


## Signs this phone in to the account `find` came back with.
func use_found(info: Dictionary) -> void:
	await _idle()
	_a = {"id": info["id"], "key": info["key"], "code": info["code"], "rev": info["rev"], "google": info.get("google", false)}
	_google_due = not has_google()
	google_problem = ""
	_apply(info["save"], int(info["saved_at"]))


## Deletes the account from the server. The phone keeps its own progress.
func delete(on_done: Callable) -> void:
	await _idle()
	if str(_a.get("id", "")) == "":  # never reached the server
		_turn_off("deleted")
		on_done.call(AccountProtocol.DONE)
		return
	_ask_now(AccountProtocol.DELETE, {"id": _a["id"], "key": _a["key"]}, func(status: String, _info: Dictionary) -> void:
		if status in [AccountProtocol.DONE, AccountProtocol.GONE]:
			_turn_off("deleted")
			status = AccountProtocol.DONE
		on_done.call(status))


## Answers State.CHOICE.
func choose(online: bool) -> void:
	if choice.is_empty():
		return
	var picked: Dictionary = choice
	choice = {}
	if picked.has("key"):  # the account linked to Google Play, not this phone's
		if online:
			_a = {"id": picked["id"], "key": picked["key"], "code": "", "rev": picked["rev"], "google": true}
			_apply(picked["save"], int(picked["saved_at"]))
		else:
			_google_due = true
			_google_move = true
			_set_state(State.WAITING)
			_schedule(0.0)
		return
	_a["rev"] = picked["rev"]
	if online:
		_apply(picked["save"], int(picked["saved_at"]))
	else:
		_a["last_id"] = ""
		_a["digest"] = ""
		_store()
		_set_state(State.WAITING)
		_schedule(0.0)


# --- Saving -------------------------------------------------------------------------

## This phone's progress as it would be saved online.
func local_save() -> Dictionary:
	return SaveData.make(PlayerProfile.data, PlayerStats.all(), GameSettings.online_name.strip_edges(), GameSettings.player_character)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_RESUMED and _started and is_on():
		_retry = RETRY_FIRST
		# They may have signed in to Google Play meanwhile
		_google_due = _google_due or (not has_google() and google_problem == "")
		_schedule(1.0)


func _schedule(seconds: float) -> void:
	if is_on():
		_timer = minf(_timer, seconds)


func _process(delta: float) -> void:
	if _timer == INF:
		return
	_timer -= delta
	if _timer <= 0.0 and _asking == "":
		_timer = INF
		_sync()


func _sync() -> void:
	if state in [State.CHOICE, State.UPDATE] or not is_on():
		return
	# Before an account is made, so a returning player gets theirs instead. Taking
	# the Google player from another account needs one to give it to.
	if _google_due and GooglePlay.available() and (int(_a.get("rev", 0)) > 0 or not _google_move):
		_google_due = false
		_asking = GOOGLE_CODE
		GooglePlay.request_code(_google_ask)
		_google_ask = false
		changed.emit()
		return
	var save: Dictionary = local_save()
	var digest: String = SaveData.digest(save)
	if int(_a.get("rev", 0)) == 0:
		if str(_a.get("id", "")) == "":
			_a = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key(), "code": AccountProtocol.make_code(), "rev": 0}
		_send(AccountProtocol.CREATE, {"id": _a["id"], "key": _a["key"], "code": _a["code"]}, save, digest)
	elif is_changing_code():
		_ask(AccountProtocol.NEW_CODE, {"id": _a["id"], "key": _a["key"], "code": _a["next_code"]})
	else:
		var args: Dictionary = {"id": _a["id"], "key": _a["key"], "base": _a["rev"], "last_id": str(_a.get("last_id", ""))}
		if digest == str(_a.get("digest", "")):
			args["save"] = {}  # nothing new here: just see if another phone saved
			_ask(AccountProtocol.SYNC, args)
		else:
			_send(AccountProtocol.SYNC, args, save, digest)


## Sends a save. Its id is written down first, so if the reply gets lost the
## phone still recognises its own save next time.
func _send(action: String, args: Dictionary, save: Dictionary, digest: String) -> void:
	args["save"] = save
	args["save_id"] = AccountProtocol.make_id()
	if action == AccountProtocol.SYNC:
		_a["last_id"] = args["save_id"]
	_store()
	_ask(action, args)
	_sent["digest"] = digest
	_sent["played"] = SaveData.play_digest(save)


func _ask(action: String, args: Dictionary) -> void:
	_asking = action
	_sent = args.duplicate()
	client.ask(_address, _port, action, args)


## A request the player is waiting for: goes ahead of a scheduled save.
func _ask_now(action: String, args: Dictionary, on_done: Callable) -> void:
	await _idle()
	_callback = on_done
	_ask(action, args)


## Waits until no reply is on its way, so none can land on a different account.
func _idle() -> void:
	while _asking != "":
		await _idled


func _on_google_code(auth: String) -> void:
	_asking = ""
	if auth == "":  # not signed in to Google Play: carry on without
		_google_replace = false
		_schedule(0.0)
		_idled.emit()
		changed.emit()
		return
	var known: bool = int(_a.get("rev", 0)) > 0
	if not known and _google_key == "":
		_google_key = AccountProtocol.make_key()
	_ask(AccountProtocol.GOOGLE, {"auth": auth, "id": _a["id"] if known else "", "key": _a["key"] if known else _google_key,
		"replace": _google_replace, "move": _google_move})


func _on_answered(status: String, info: Dictionary) -> void:
	_take_answer(status, info)
	if _asking == "":
		_idled.emit()


func _take_answer(status: String, info: Dictionary) -> void:
	var action: String = _asking
	_asking = ""
	if _callback.is_valid():
		var done: Callable = _callback
		_callback = Callable()
		done.call(status, info)
		return
	if action == AccountProtocol.GOOGLE and (status in [AccountProtocol.BUSY, AccountProtocol.BAD] or (status == "" and int(_a.get("rev", 0)) > 0)):
		status = AccountProtocol.NO_GOOGLE  # linking must never hold up saving
	if status in ["", AccountProtocol.BUSY, AccountProtocol.BAD]:
		if status != "":
			push_warning("Account server answered %s to %s" % [status, action])
		if int(_a.get("rev", 0)) == 0:
			_google_due = true
		_set_state(State.WAITING)
		_schedule(_retry)
		_retry = minf(_retry * 2.0, RETRY_MAX)
		return
	_retry = RETRY_FIRST
	if action == AccountProtocol.GOOGLE and status not in [AccountProtocol.GONE, AccountProtocol.SIGNED_OUT]:
		_on_google(status, info)
		return
	match status:
		AccountProtocol.OK_SAVED:
			_a["rev"] = info["rev"]
			_a["last_id"] = ""
			_a["saved_at"] = int(Time.get_unix_time_from_system())
			if _sent.has("digest"):
				_a["digest"] = _sent["digest"]
				_a["played"] = _sent["played"]
			_store()
			if action == AccountProtocol.CREATE:
				_google_due = google_problem == ""
				_schedule(0.0)
			_set_state(State.SAVED)
			if SaveData.digest(local_save()) != _a.get("digest", ""):
				_schedule(SAVE_DELAY)  # played on while it was being sent
		AccountProtocol.NEWER:
			_on_newer(info)
		AccountProtocol.DONE:  # new code
			_a["code"] = _a["next_code"]
			_a["next_code"] = ""
			_a["google"] = false  # the server lets go of it; linked again next
			_google_due = true
			_store()
			changed.emit()
			_schedule(0.0)
		AccountProtocol.TAKEN:
			if action == AccountProtocol.NEW_CODE:
				_a["next_code"] = AccountProtocol.make_code()
			else:
				_a["id"] = ""
			_store()
			_schedule(1.0)
		AccountProtocol.GONE, AccountProtocol.SIGNED_OUT:
			_turn_off(status)


## What the server said about the Google Play player.
func _on_google(status: String, info: Dictionary) -> void:
	google_problem = ""
	_google_replace = false
	match status:
		AccountProtocol.DONE:
			_google_move = false
			_a["google"] = true
			_store()
		AccountProtocol.NO_GOOGLE, AccountProtocol.OTHER_GOOGLE:
			google_problem = status
		AccountProtocol.FOUND:
			info["key"] = _sent["key"]
			if SaveData.is_newer_format(info["save"]):
				_set_state(State.UPDATE)
				return
			var broken: bool = SaveData.clean(info["save"]).is_empty()
			if broken or SaveData.is_untouched(local_save()):
				_a = {"id": info["id"], "key": info["key"], "code": "", "rev": info["rev"], "google": true}
				if broken:  # damaged online: this phone's copy replaces it
					_store()
				else:
					_apply(info["save"], int(info["saved_at"]))
					return
			else:
				choice = info
				_set_state(State.CHOICE)
				return
	_schedule(0.0)
	changed.emit()


## The account holds a save this phone hasn't seen. Take it if nothing was
## played here since the last sync; otherwise the player has to pick.
func _on_newer(info: Dictionary) -> void:
	if SaveData.is_newer_format(info["save"]):
		_set_state(State.UPDATE)
	elif SaveData.clean(info["save"]).is_empty():
		_a["rev"] = info["rev"]  # damaged online: this phone's copy replaces it
		_a["digest"] = ""
		_schedule(0.0)
	elif SaveData.play_digest(local_save()) == str(_a.get("played", "")):
		_a["rev"] = info["rev"]
		_apply(info["save"], int(info["saved_at"]))
	else:
		choice = info
		_set_state(State.CHOICE)


## Replaces the progress on this phone with a save from the account.
func _apply(save: Dictionary, when: int) -> void:
	SafeFile.save(REPLACED_PATH, local_save())
	var good: Dictionary = SaveData.clean(save)
	if good["name"] != "":
		GameSettings.online_name = good["name"]
	if good["fighter"] != "":
		GameSettings.player_character = good["fighter"]
	GameSettings.tutorial_done = true
	PlayerStats.replace(good["stats"])
	PlayerProfile.replace(PlayerProgress.from_dict(good["progress"]))
	GameSettings.save_settings()
	var now: Dictionary = local_save()
	_a["digest"] = SaveData.digest(now)
	_a["played"] = SaveData.play_digest(now)
	_a["last_id"] = ""
	_a["saved_at"] = when
	_store()
	choice = {}
	_timer = INF
	_set_state(State.SAVED)
	progress_replaced.emit()


func _turn_off(reason: String) -> void:
	_a = {"off": reason}
	choice = {}
	_timer = INF
	_store()
	_set_state(State.OFF)


func _store() -> void:
	SafeFile.save(SAVE_PATH, _a)


func _set_state(to: State) -> void:
	state = to
	changed.emit()
