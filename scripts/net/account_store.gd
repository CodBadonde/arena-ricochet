class_name AccountStore
extends RefCounted
## The accounts on the server's disk and the rules for changing them (D-057).
## No sockets, so tests can drive it. One file per account:
##   <dir>/accounts/ab/<id>.cfg   {id, keys, code, rev, save_id, save, created, saved_at}
##   <dir>/codes/cd/<hash>.cfg    {id}: finds the account for a recovery code
##   <dir>/google/ef/<hash>.cfg   {id}: finds the account for a Google player (D-088)
## Keys, codes and Google ids are stored only as SHA-256 hashes: a stolen copy of the disk
## can't be used to sign in. The server never reads what is inside a save.

## Phones signed in to one account at a time; the oldest is signed out first.
const MAX_PHONES: int = 5

var dir: String
var max_accounts: int = 200000
var count: int = 0


func _init(p_dir: String) -> void:
	dir = p_dir


## Makes the folders and counts the accounts. False if the disk can't be used.
func open() -> bool:
	for sub: String in ["accounts", "codes", "google"]:
		if DirAccess.make_dir_recursive_absolute(dir.path_join(sub)) != OK:
			return false
	count = 0
	var root: String = dir.path_join("accounts")
	for shard: String in DirAccess.get_directories_at(root):
		for file: String in DirAccess.get_files_at(root.path_join(shard)):
			if file.ends_with(".cfg"):
				count += 1
	return true


## Carries out one request. Returns [status, info].
func handle(action: String, args: Dictionary, now: int) -> Array:
	match action:
		AccountProtocol.CREATE:
			return _create(args, now)
		AccountProtocol.RECOVER:
			return _recover(args)
		AccountProtocol.SYNC, AccountProtocol.NEW_CODE, AccountProtocol.DELETE:
			if not AccountProtocol.is_hex(args.get("id"), 32) or not AccountProtocol.is_hex(args.get("key"), 64):
				return [AccountProtocol.BAD, {}]
			var account: Dictionary = _load(args["id"])
			if account.is_empty():
				return [AccountProtocol.GONE, {}]
			if not _has_key(account, args["key"]):
				return [AccountProtocol.SIGNED_OUT, {}]
			match action:
				AccountProtocol.SYNC:
					return _sync(account, args, now)
				AccountProtocol.NEW_CODE:
					return _new_code(account, args)
			return _delete(account)
	return [AccountProtocol.BAD, {}]


func _create(args: Dictionary, now: int) -> Array:
	if not AccountProtocol.is_hex(args.get("id"), 32) or not AccountProtocol.is_hex(args.get("key"), 64) \
			or not AccountProtocol.is_code(args.get("code")) or not _save_ok(args):
		return [AccountProtocol.BAD, {}]
	var id: String = args["id"]
	var code_hash: String = String(args["code"]).sha256_text()
	var account: Dictionary = _load(id)
	if not account.is_empty():
		# The phone asked before but never heard back
		if _has_key(account, args["key"]) and account["code"] == code_hash:
			return [AccountProtocol.OK_SAVED, {"rev": account["rev"]}] if account["save_id"] == args["save_id"] else _newer(account)
		return [AccountProtocol.TAKEN, {}]
	if count >= max_accounts:
		return [AccountProtocol.BUSY, {}]
	var owner: String = _id_for(code_hash)
	if owner != "" and owner != id and _load(owner).get("code", "") == code_hash:
		return [AccountProtocol.TAKEN, {}]
	account = {"id": id, "keys": [String(args["key"]).sha256_text()], "code": code_hash, "rev": 1,
		"save_id": args["save_id"], "save": args["save"], "created": now, "saved_at": now}
	if not _write_code(code_hash, id) or not _write(account):
		return [AccountProtocol.BUSY, {}]
	count += 1
	return [AccountProtocol.OK_SAVED, {"rev": 1}]


## Takes a save only from a phone that has seen the latest one, so two phones
## can't overwrite each other without the player knowing.
func _sync(account: Dictionary, args: Dictionary, now: int) -> Array:
	var last_id: String = str(args.get("last_id", ""))
	# `last_id` is a save this phone sent without hearing back
	var up_to_date: bool = typeof(args.get("base")) == TYPE_INT and args["base"] == account["rev"] \
		or (last_id != "" and last_id == account["save_id"])
	if not up_to_date:
		return _newer(account)
	if args.get("save") is Dictionary and args["save"].is_empty():
		return [AccountProtocol.OK_SAVED, {"rev": account["rev"]}]
	if not _save_ok(args):
		return [AccountProtocol.BAD, {}]
	account["rev"] = int(account["rev"]) + 1
	account["save"] = args["save"]
	account["save_id"] = args["save_id"]
	account["saved_at"] = now
	if not _write(account):
		return [AccountProtocol.BUSY, {}]
	return [AccountProtocol.OK_SAVED, {"rev": account["rev"]}]


func _recover(args: Dictionary) -> Array:
	if not AccountProtocol.is_code(args.get("code")) or not AccountProtocol.is_hex(args.get("key"), 64):
		return [AccountProtocol.BAD, {}]
	var code_hash: String = String(args["code"]).sha256_text()
	var id: String = _id_for(code_hash)
	var account: Dictionary = _load(id) if id != "" else {}
	if account.is_empty() or account["code"] != code_hash:
		return [AccountProtocol.NO_MATCH, {}]
	return _let_in(account, args["key"])


## Links an account to a Google player, or finds the one that is linked (D-088).
## `player` comes from Google itself (GoogleCheck), never from the phone.
func google(args: Dictionary, player: String) -> Array:
	var id: Variant = args.get("id")
	if player == "" or not AccountProtocol.is_hex(args.get("key"), 64) or (id != "" and not AccountProtocol.is_hex(id, 32)):
		return [AccountProtocol.BAD, {}]
	var who: String = player.sha256_text()
	var owner: Dictionary = _load(_id_at(_google_path(who)))
	if owner.get("google", "") != who:
		owner = {}
	if id == "":
		return _let_in(owner, args["key"]) if not owner.is_empty() else [AccountProtocol.NO_MATCH, {}]
	var account: Dictionary = _load(id)
	if account.is_empty():
		return [AccountProtocol.GONE, {}]
	if not _has_key(account, args["key"]):
		return [AccountProtocol.SIGNED_OUT, {}]
	var before: String = account.get("google", "")
	if before == who and owner.get("id", "") == id:
		return [AccountProtocol.DONE, {}]
	if before not in ["", who] and args.get("replace") != true:
		return [AccountProtocol.OTHER_GOOGLE, {}]
	if not owner.is_empty() and args.get("move") != true:
		return _let_in(owner, args["key"])  # the player picks between the two
	account["google"] = who
	if not _write(account) or not _write_id(_google_path(who), id):
		return [AccountProtocol.BUSY, {}]
	if before not in ["", who]:
		_remove(_google_path(before))
	if not owner.is_empty():
		owner["google"] = ""
		_write(owner)
	return [AccountProtocol.DONE, {}]


## Signs a phone in to an account it has proved is its own.
func _let_in(account: Dictionary, key: String) -> Array:
	if not _has_key(account, key):
		var keys: Array = account["keys"]
		keys.append(key.sha256_text())
		while keys.size() > MAX_PHONES:
			keys.pop_front()
		if not _write(account):
			return [AccountProtocol.BUSY, {}]
	return [AccountProtocol.FOUND, {"id": account["id"], "rev": account["rev"], "save": account["save"],
		"saved_at": account["saved_at"], "google": account.get("google", "") != ""}]


func _new_code(account: Dictionary, args: Dictionary) -> Array:
	if not AccountProtocol.is_code(args.get("code")):
		return [AccountProtocol.BAD, {}]
	var old: String = account["code"]
	var fresh: String = String(args["code"]).sha256_text()
	if fresh == old:
		return [AccountProtocol.DONE, {}]  # asked twice
	var owner: String = _id_for(fresh)
	if owner != "" and owner != account["id"]:
		return [AccountProtocol.TAKEN, {}]
	account["code"] = fresh
	account["keys"] = [String(args["key"]).sha256_text()]
	# Whoever had the old code may have linked their own Google player. This phone
	# links its own again by itself.
	var google_before: String = account.get("google", "")
	account["google"] = ""
	if not _write_code(fresh, account["id"]) or not _write(account):
		return [AccountProtocol.BUSY, {}]
	_remove(_code_path(old))
	if google_before != "":
		_remove(_google_path(google_before))
	return [AccountProtocol.DONE, {}]


func _delete(account: Dictionary) -> Array:
	_remove(_code_path(account["code"]))
	if account.get("google", "") != "":
		_remove(_google_path(account["google"]))
	_remove(_account_path(account["id"]))
	if not _load(account["id"]).is_empty():
		return [AccountProtocol.BUSY, {}]
	count = maxi(0, count - 1)
	return [AccountProtocol.DONE, {}]


static func _newer(account: Dictionary) -> Array:
	return [AccountProtocol.NEWER, {"rev": account["rev"], "save": account["save"], "saved_at": account["saved_at"]}]


static func _save_ok(args: Dictionary) -> bool:
	return args.get("save") is Dictionary and not args["save"].is_empty() and AccountProtocol.is_hex(args.get("save_id"), 32)


static func _has_key(account: Dictionary, key: String) -> bool:
	return key.sha256_text() in account["keys"]


# --- Files ------------------------------------------------------------------------

func _account_path(id: String) -> String:
	return dir.path_join("accounts").path_join(id.left(2)).path_join(id + ".cfg")


func _code_path(code_hash: String) -> String:
	return dir.path_join("codes").path_join(code_hash.left(2)).path_join(code_hash + ".cfg")


func _google_path(who: String) -> String:
	return dir.path_join("google").path_join(who.left(2)).path_join(who + ".cfg")


func _load(id: String) -> Dictionary:
	return SafeFile.load_newest(_account_path(id)) if id != "" else {}


func _write(account: Dictionary) -> bool:
	var path: String = _account_path(account["id"])
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	return SafeFile.save(path, account)


func _id_for(code_hash: String) -> String:
	return _id_at(_code_path(code_hash))


func _id_at(path: String) -> String:
	return str(SafeFile.load_newest(path).get("id", ""))


func _write_code(code_hash: String, id: String) -> bool:
	return _write_id(_code_path(code_hash), id)


func _write_id(path: String, id: String) -> bool:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	return SafeFile.save(path, {"id": id})


## Deletes a file with its backup, so nothing of a deleted account stays.
static func _remove(path: String) -> void:
	for file: String in [path + ".bak", path + ".new", path]:
		if FileAccess.file_exists(file):
			DirAccess.remove_absolute(file)
