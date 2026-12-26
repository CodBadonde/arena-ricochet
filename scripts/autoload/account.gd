extends Node
## Autoload "Account" (D-057): keeps the player's progress saved online. Makes
## an account by itself the first time there is a server to reach, and tells it
## what the player did a few seconds later (Ledger, D-091). The server works out
## what that gives and answers with the progress as it is now, which also brings
## in what another phone of the player's did.
## Playing never waits for any of this: progress.cfg on the phone stays the
## working copy, and everything is tried again later when there is no connection.
##
## Players signed in to Google Play get their account linked to it (D-088), and on
## a new phone that alone brings the account back. All silent, and optional.

## Anything the account screen shows has changed.
signal changed
## The progress on this phone is not what it was: replaced by the account's, or
## another phone of the player's did something.
signal progress_replaced
## The last request is finished with.
signal _idled

enum State {
	NO_SERVER,  ## there is no server yet
	OFF,        ## the player deleted the account, or was signed out
	WAITING,    ## not saved online yet, or not since the last change
	SAVED,
	CHOICE,     ## Google Play leads to another account, and this phone was played too: the player picks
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
## The account linked to Google Play while state is CHOICE: {"id", "key", "rev", "save", "seal", "saved_at"}.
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
## {"id", "key", "code", "next_code", "rev", "digest" (of the choices the server has), "saved_at", "off", "google"}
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
	PlayerProfile.ledger = Ledger.load_or_new()
	if ledger().base.is_empty():  # from here on everything is written down
		ledger().start_from(local_save(), "")
	if str(_a.get("off", "")) != "":
		_set_state(State.OFF)
		return
	_set_state(State.WAITING)
	_schedule(0.0)


## Our server, "" while there is none.
func server_address() -> String:
	return _address


func server_port() -> int:
	return _port


func ledger() -> Ledger:
	return PlayerProfile.ledger


## The desk for reports is open to this player (SafetyDesk). The server checks it every time.
func is_admin() -> bool:
	return is_on() and bool(_a.get("admin", false))


## Asks the desk for something; `on_done` gets (status, info).
func ask_desk(what: String, args: Dictionary, on_done: Callable) -> void:
	_ask_now(AccountProtocol.ADMIN, args.merged({"id": _a["id"], "key": _a["key"], "do": what}), on_done)


## The player id others can be told, "" without an account.
func tag() -> String:
	return AccountProtocol.tag_of(_a["id"]) if is_on() and int(_a.get("rev", 0)) > 0 else ""


## Unix time until which the name can't be changed, 0 if it can.
func name_locked_until() -> int:
	var until: int = int(_a.get("name_locked", 0)) if is_on() else 0
	return until if until > int(Time.get_unix_time_from_system()) else 0


## Messages from us the player hasn't seen yet, once.
func take_notices() -> PackedStringArray:
	var out: PackedStringArray = []
	for n: Array in _a.get("notices", []):
		if int(n[0]) > int(_a.get("notice", 0)):
			out.append(str(n[1]))
			_a["notice"] = int(n[0])
	if not out.is_empty():
		_store()
		_schedule(SAVE_DELAY)  # so the server can forget them
	return out


## The account to play online matches for: [id, key], [] if there is none yet.
func for_match() -> Array:
	return [_a["id"], _a["key"]] if is_on() and int(_a.get("rev", 0)) > 0 else []


## Tells the server now instead of in a few seconds.
func push() -> void:
	if not is_all_sent():
		_schedule(0.0)


## The server knows everything that happened here.
func is_all_sent() -> bool:
	return is_on() and int(_a.get("rev", 0)) > 0 and ledger().entries.is_empty() and str(_a.get("digest", "")) == SaveData.digest(_choices())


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
	_apply(info)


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
	if online:
		_a = {"id": picked["id"], "key": picked["key"], "code": "", "rev": picked["rev"], "google": true}
		_apply(picked)
	else:
		_google_due = true
		_google_move = true
		_set_state(State.WAITING)
		_schedule(0.0)


# --- Saving -------------------------------------------------------------------------

## This phone's progress as it would be saved online.
func local_save() -> Dictionary:
	return SaveData.make(PlayerProfile.data, PlayerStats.all(), GameSettings.online_name.strip_edges(), GameSettings.player_character)


func _choices() -> Dictionary:
	return SaveData.choices(PlayerProfile.data, GameSettings.online_name.strip_edges(), GameSettings.player_character)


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
	if int(_a.get("rev", 0)) == 0:
		if str(_a.get("id", "")) == "":
			_a = {"id": AccountProtocol.make_id(), "key": AccountProtocol.make_key(), "code": AccountProtocol.make_code(), "rev": 0}
			if ledger().full:  # played for months without an account: the list has gaps
				ledger().start_from(local_save(), "")
			_store()
		_send(AccountProtocol.CREATE, {"id": _a["id"], "key": _a["key"], "code": _a["code"], "base": ledger().base, "seal": ledger().seal})
	elif is_changing_code():
		_ask(AccountProtocol.NEW_CODE, {"id": _a["id"], "key": _a["key"], "code": _a["next_code"]})
	else:
		_send(AccountProtocol.SYNC, {"id": _a["id"], "key": _a["key"]})


## Tells the server what happened here, in parts if it is a lot. If the reply gets
## lost it is all sent again: the server knows by the numbers what it has done.
func _send(action: String, args: Dictionary) -> void:
	args["log"] = ledger().entries.slice(0, RewardRules.MAX_BATCH)
	args["more"] = ledger().entries.size() > RewardRules.MAX_BATCH
	args["day"] = PlayerProfile.today()
	var now: Dictionary = _choices()
	var digest: String = SaveData.digest(now)
	args["choices"] = now if digest != str(_a.get("digest", "")) and not args["more"] else {}
	if not _a.get("notices", []).is_empty() and int(_a.get("notice", 0)) > 0:
		args["notice"] = int(_a["notice"])
	_ask(action, args)
	_sent["digest"] = digest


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
			if SaveData.is_newer_format(info["save"]):
				_set_state(State.UPDATE)
				return
			_a["rev"] = info["rev"]
			_a["saved_at"] = int(Time.get_unix_time_from_system())
			_a.merge({"notices": info.get("notices", []), "name_locked": info.get("name_locked", 0), "admin": info.get("admin", false)}, true)
			_settle(info)
			_store()
			if action == AccountProtocol.CREATE:
				Online.client.send_account()
				_google_due = google_problem == ""
				_schedule(0.0)
			_set_state(State.SAVED)
			if _sent.get("more", false):
				_schedule(0.0)
			elif not is_all_sent():
				_schedule(SAVE_DELAY)  # played on while it was being sent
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
				if broken:
					_store()
				else:
					_apply(info)
					return
			else:
				choice = info
				_set_state(State.CHOICE)
				return
	_schedule(0.0)
	changed.emit()


## Takes over what the server made of it.
func _settle(info: Dictionary) -> void:
	# The player's look, name and hero: ours if just changed, else the account's
	var held_back: bool = _sent["choices"].is_empty() and _sent["digest"] != str(_a.get("digest", ""))
	var ours: bool = held_back or SaveData.digest(_choices()) != _sent["digest"]
	ledger().clock_ahead = int(info["time"]) - int(Time.get_unix_time_from_system())
	ledger().confirm(info["upto"], info["save"], info["seal"])
	var good: Dictionary = SaveData.clean(info["save"])
	if not ours:
		if good["name"] != "":
			GameSettings.online_name = good["name"]
		if good["fighter"] != "":
			GameSettings.player_character = good["fighter"]
	var stats: Dictionary = good["stats"]
	var news: bool = PlayerProfile.settle(good["progress"], stats, ours)
	if stats != PlayerStats.all():
		PlayerStats.replace(stats)
		news = true
	if not ours:
		GameSettings.save_settings()
		_a["digest"] = SaveData.digest(_choices())
	if news:
		progress_replaced.emit()


## Replaces the progress on this phone with that of the account it moves to.
func _apply(info: Dictionary) -> void:
	SafeFile.save(REPLACED_PATH, local_save())
	var good: Dictionary = SaveData.clean(info["save"])
	if good["name"] != "":
		GameSettings.online_name = good["name"]
	if good["fighter"] != "":
		GameSettings.player_character = good["fighter"]
	GameSettings.tutorial_done = true
	ledger().start_from(info["save"], info["seal"])
	PlayerStats.replace(good["stats"])
	PlayerProfile.replace(PlayerProgress.from_dict(good["progress"]))
	GameSettings.save_settings()
	_a["digest"] = SaveData.digest(_choices())
	_a["saved_at"] = int(info["saved_at"])
	_store()
	Online.client.send_account()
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
