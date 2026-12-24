extends Node
## Debug-only: plays the part of one phone for tools/net/account_test.sh. Runs
## the steps in order against a real account server and quits with code 1 if one
## fails. Each phone has its own user folder. Example:
##   godot --headless --path . -- --account --account-server=127.0.0.1:7798 --account-steps=saved,coins:500,saved
## Steps:
##   saved          wait until everything is saved online
##   waiting        wait until a try to reach the server has failed
##   code:FILE      write the recovery code to FILE
##   use:FILE       find the account with the code in FILE and take its progress
##   wrong          a code nobody has finds nothing
##   coins:N        earn N Coins
##   has:N          check this phone has N Coins
##   cheat:N        put N Coins straight into the phone's own progress
##   battles:N      win N battles on this phone
##   drops          open every waiting Drop
##   honest         the server's answer changed nothing since the last battles or drops
##   gets:N         wait until another phone's save arrives and there are N Coins
##   choice:online / choice:phone   wait to be asked which save to keep, and answer
##   newcode:FILE   change the code and write the new one to FILE
##   off:REASON     wait until the account is off for that reason
##   delete, on     delete the account; start a new one
##   linked         wait until the account is linked to Google Play and saved
##   notlinked:WHY  wait until linking failed: no_google, other_google, or nothing (not signed in)
##   link, replace  tap the link button; the same for a different Google player
##   restored:N     a new phone: wait until Google Play brought back N Coins, with no code
##   noserver       check nothing is sent while there is no server address

const PATIENCE: float = 25.0

var _earned: String = ""  # fingerprint of the progress after battles or drops


func _ready() -> void:
	GameSettings.tutorial_done = true
	_run.call_deferred()


func _run() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if not arg.begins_with("--account-steps="):
			continue
		for step: String in arg.trim_prefix("--account-steps=").split(","):
			var ok: bool = await _step(step.get_slice(":", 0), step.substr(step.find(":") + 1) if ":" in step else "")
			print("[account-bot] %s %s" % ["ok" if ok else "FAILED", step])
			if not ok:
				print("[account-bot] state %d, coins %d, off '%s'" % [Account.state, PlayerProfile.data.coins, Account.off_reason()])
				get_tree().quit(1)
				return
	get_tree().quit()


func _fingerprint() -> String:
	var all: Dictionary = PlayerProfile.data.to_dict()
	all.erase("luck")
	all.erase("unseen")  # the menu shows and clears these by itself
	return SaveData.digest(all)


func _until(done: Callable) -> bool:
	var clock: float = 0.0
	while not done.call():
		await get_tree().process_frame
		clock += get_process_delta_time()
		if clock > PATIENCE:
			return false
	return true


func _all_saved() -> bool:
	return Account.state == Account.State.SAVED and (Account.code() != "" or Account.is_code_unknown()) and Account.is_all_sent()


func _step(what: String, arg: String) -> bool:
	match what:
		"saved":
			return await _until(_all_saved)
		"waiting":
			return await _until(func() -> bool: return Account.state == Account.State.WAITING and Account._retry > Account.RETRY_FIRST)
		"linked":
			return await _until(func() -> bool: return Account.has_google() and Account.state == Account.State.SAVED and not Account.is_linking_google())
		"notlinked":
			return await _until(func() -> bool: return Account.state == Account.State.SAVED and not Account.has_google() \
				and not Account._google_due and not Account.is_linking_google() and Account.google_problem == arg)
		"link", "replace":
			Account.link_google(what == "replace")
			return true
		"restored":
			return await _until(func() -> bool: return Account.has_google() and Account.is_code_unknown() and PlayerProfile.data.coins == int(arg))
		"code":
			return _write(arg, AccountProtocol.pretty_code(Account.code()))
		"use":
			var found: Array = await _find(FileAccess.get_file_as_string(arg))
			if found[0] != AccountProtocol.FOUND:
				return false
			await Account.use_found(found[1])
			return Account.state == Account.State.SAVED
		"wrong":
			return (await _find(AccountProtocol.make_code()))[0] == AccountProtocol.NO_MATCH
		"coins":
			PlayerProfile.debug_add_coins(int(arg))
			return true
		"cheat":
			PlayerProfile.data.coins = int(arg)
			PlayerProfile.data.owned["shark"] = true
			PlayerProfile._save()
			return true
		"battles":
			for i: int in int(arg):
				PlayerProfile.record_match({"character": "rammer", "matches": 1, "wins": 1, "placement": 1, "field": 4, "top_half": 1,
					"kos": 2, "damage": 180, "best_hit": 22, "health_ratio": 0.6, "difficulty": 1, "took_part": true, "ranked": false})
			_earned = _fingerprint()
			return true
		"drops":
			if PlayerProfile.data.drops_pending == 0:
				return false
			while not PlayerProfile.open_drop().is_empty():
				pass
			_earned = _fingerprint()
			return true
		"honest":
			return _fingerprint() == _earned
		"has":
			return PlayerProfile.data.coins == int(arg)
		"gets":
			return await _until(func() -> bool: return PlayerProfile.data.coins == int(arg))
		"choice":
			if not await _until(func() -> bool: return Account.state == Account.State.CHOICE):
				return false
			Account.choose(arg == "online")
			return Account.state != Account.State.CHOICE
		"newcode":
			var old: String = Account.code()
			Account.change_code()
			return await _until(func() -> bool: return Account.code() not in ["", old]) and _write(arg, Account.code())
		"off":
			return await _until(func() -> bool: return Account.state == Account.State.OFF and Account.off_reason() == arg)
		"delete":
			var got: Array[String] = [""]
			Account.delete(func(status: String) -> void: got[0] = status if status != "" else "failed")
			await _until(func() -> bool: return got[0] != "")
			return got[0] == AccountProtocol.DONE
		"on":
			Account.turn_on()
			return true
		"noserver":
			await get_tree().create_timer(1.0).timeout
			return Account.state == Account.State.NO_SERVER and not Account.client.is_busy() and not FileAccess.file_exists(Account.SAVE_PATH)
	return false


func _find(code: String) -> Array:
	var got: Array = []
	Account.find(code, func(status: String, info: Dictionary) -> void: got.append_array([status, info]))
	await _until(func() -> bool: return not got.is_empty())
	return got if not got.is_empty() else ["", {}]


func _write(path: String, text: String) -> bool:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string(text)
	return text != ""
