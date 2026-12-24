class_name AccountStore
extends RefCounted
## The accounts on the server's disk and the rules for changing them (D-057).
## No sockets, so tests can drive it. One file per account:
##   <dir>/accounts/ab/<id>.cfg   {id, keys, code, rev, save, logs, receipts, phone_battles, imported, created, saved_at}
##   <dir>/codes/cd/<hash>.cfg    {id}: finds the account for a recovery code
##   <dir>/google/ef/<hash>.cfg   {id}: finds the account for a Google player (D-088)
##   <dir>/tags/<tag>.cfg         {id}: finds the account for a player id (AccountProtocol.tag_of)
##   and what SafetyDesk keeps
##   <dir>/seal.key               signs the saves phones get back
## Keys, codes and Google ids are stored only as SHA-256 hashes: a stolen copy of the disk
## can't be used to sign in.
##
## The save here is the real one (D-091). Phones never send Coins or unlocks, only
## what they did (Ledger); the server works out what that gives (RewardRules).

## An account's progress has changed.
signal played(id: String, progress: PlayerProgress)

## Phones signed in to one account at a time; the oldest is signed out first.
const MAX_PHONES: int = 5
## Results of online matches kept for a phone that hasn't asked for them yet.
const MAX_RECEIPTS: int = 50
## A result nobody asks for is paid anyway at the next save after this many seconds.
const RECEIPT_WAIT: int = 120
## One played out by a bot after the connection was lost is only paid if asked for
## within this time.
const AWAY_WAIT: int = 86400

var dir: String
var max_accounts: int = 200000
var count: int = 0
## Accept progress from before there was a server as it is. Turn off
## (`--no-imports`) once everyone has moved: until then it can be made up.
var imports: bool = true
## Obey the test tools in Settings (`--test-tools`). Never on the real server.
var test_tools: bool = false

## Reports, new names and bans.
var desk: SafetyDesk

var _seal_key: PackedByteArray


func _init(p_dir: String) -> void:
	dir = p_dir
	desk = SafetyDesk.new(self)


## Makes the folders and counts the accounts. False if the disk can't be used.
func open() -> bool:
	for sub: String in ["accounts", "codes", "google", "tags", "reports", "banned"]:
		if DirAccess.make_dir_recursive_absolute(dir.path_join(sub)) != OK:
			return false
	var key_path: String = dir.path_join("seal.key")
	if not FileAccess.file_exists(key_path):
		var file := FileAccess.open(key_path, FileAccess.WRITE)
		if file == null:
			return false
		file.store_buffer(Crypto.new().generate_random_bytes(32))
		file.close()
	_seal_key = FileAccess.get_file_as_bytes(key_path)
	if _seal_key.size() != 32:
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
		AccountProtocol.SYNC, AccountProtocol.NEW_CODE, AccountProtocol.DELETE, AccountProtocol.ADMIN:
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
				AccountProtocol.ADMIN:
					return desk.handle(account, args, now)
			return _delete(account)
	return [AccountProtocol.BAD, {}]


func _create(args: Dictionary, now: int) -> Array:
	if not AccountProtocol.is_hex(args.get("id"), 32) or not AccountProtocol.is_hex(args.get("key"), 64) \
			or not AccountProtocol.is_code(args.get("code")) or not args.get("base") is Dictionary or not _request_ok(args):
		return [AccountProtocol.BAD, {}]
	var id: String = args["id"]
	var code_hash: String = String(args["code"]).sha256_text()
	var account: Dictionary = _load(id)
	if not account.is_empty():
		# The phone asked before but never heard back
		if _has_key(account, args["key"]) and account["code"] == code_hash:
			return _sync(account, args, now)
		return [AccountProtocol.TAKEN, {}]
	if count >= max_accounts:
		return [AccountProtocol.BUSY, {}]
	var owner: String = _id_for(code_hash)
	if owner != "" and owner != id and _load(owner).get("code", "") == code_hash:
		return [AccountProtocol.TAKEN, {}]
	account = {"id": id, "keys": [String(args["key"]).sha256_text()], "code": code_hash, "rev": 1, "logs": {},
		"receipts": {}, "phone_battles": {"day": "", "count": 0}, "created": now, "saved_at": now}
	var opening: Dictionary = SaveData.clean(args["base"])
	var sealed: bool = not opening.is_empty() and _seal_fits(args["base"], str(args.get("seal", "")))
	var is_new: bool = opening.is_empty() or SaveData.is_untouched(opening)
	account["imported"] = not sealed and not is_new and imports
	if sealed or account["imported"]:
		account["save"] = opening
		var progress: Dictionary = opening["progress"]
		if progress.has("day"):  # the phone's clock may have been set ahead
			progress["day"] = RewardRules.clamp_date(progress["day"], now, 36500)
		_play(account, args, now, RewardRules.BACKLOG_DAYS)
	else:
		# The phone's own luck for what it opened before we met, so the player keeps
		# what they saw; ours from then on
		var fresh: PlayerProgress = PlayerProgress.create()
		fresh.luck = opening["progress"].get("luck", 0) if not opening.is_empty() else 0
		account["save"] = SaveData.make(fresh, {}, "", "")
		_play(account, args, now, RewardRules.NEW_PHONE_DAYS)
	if not sealed:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		account["save"]["progress"]["luck"] = rng.randi_range(1, SaveData.MAX_NUMBER)
	if not _write_code(code_hash, id) or not _write_id(tag_path(AccountProtocol.tag_of(id)), id) or not _write(account):
		return [AccountProtocol.BUSY, {}]
	count += 1
	return _saved_reply(account, args, now)


## Goes through what the phone did since last time and answers with the result.
## Two phones that were both played without a connection simply add up.
func _sync(account: Dictionary, args: Dictionary, now: int) -> Array:
	if not _request_ok(args):
		return [AccountProtocol.BAD, {}]
	desk.confirm_notices(account, args.get("notice"))
	var before: Array = [SaveData.digest(account["save"]), account["logs"].duplicate(), account["receipts"].size()]
	_play(account, args, now, RewardRules.BACKLOG_DAYS)
	if typeof(args.get("notice")) == TYPE_INT or before != [SaveData.digest(account["save"]), account["logs"], account["receipts"].size()]:
		account["rev"] = int(account["rev"]) + 1
		account["saved_at"] = now
		if not _write(account):
			return [AccountProtocol.BUSY, {}]
	return _saved_reply(account, args, now)


func _saved_reply(account: Dictionary, args: Dictionary, now: int) -> Array:
	return [AccountProtocol.OK_SAVED, {"rev": account["rev"], "save": account["save"], "seal": _seal(account["save"]),
		"upto": account["logs"][String(args["key"]).sha256_text()], "time": now,
		"notices": account.get("notices", []), "name_locked": account.get("name_locked", 0), "admin": desk.is_admin(account["id"])}]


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
	desk.carry_ban(account)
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
			account["logs"].erase(keys.pop_front())
		if not _write(account):
			return [AccountProtocol.BUSY, {}]
	return [AccountProtocol.FOUND, {"id": account["id"], "rev": account["rev"], "save": account["save"], "seal": _seal(account["save"]),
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
	for phone: String in account["logs"].keys():
		if not phone in account["keys"]:
			account["logs"].erase(phone)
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
	_remove(tag_path(AccountProtocol.tag_of(account["id"])))
	desk.forget(AccountProtocol.tag_of(account["id"]))
	_remove(_account_path(account["id"]))
	if not _load(account["id"]).is_empty():
		return [AccountProtocol.BUSY, {}]
	count = maxi(0, count - 1)
	return [AccountProtocol.DONE, {}]


static func _request_ok(args: Dictionary) -> bool:
	return RewardRules.is_list(args.get("log")) and typeof(args.get("day")) == TYPE_STRING \
		and typeof(args.get("more")) == TYPE_BOOL and args.get("choices") is Dictionary


static func _has_key(account: Dictionary, key: String) -> bool:
	return key.sha256_text() in account["keys"]


# --- Working out rewards (D-091) ----------------------------------------------------

func _play(account: Dictionary, args: Dictionary, now: int, days: int) -> void:
	var save: Dictionary = account["save"]
	var p: PlayerProgress = PlayerProgress.from_dict(save["progress"])
	var stats: Dictionary = save["stats"]
	var phone: String = String(args["key"]).sha256_text()
	var done: int = int(account["logs"].get(phone, 0))
	for e: Array in args["log"]:
		if e[0] > done:  # not one we did already, when our answer got lost
			done = e[0]
			if RewardRules.well_formed(e[2], e[3]):
				_do(account, p, stats, e[2], e[3], RewardRules.clamp_date(e[1], now, days))
	account["logs"][phone] = done
	var player_name: String = save["name"]
	var fighter: String = save["fighter"]
	if not args["more"]:
		var today: String = RewardRules.clamp_date(args["day"], now, 0)
		_pay_receipts(account, p, stats, now - RECEIPT_WAIT, today)
		p.refresh(today if today > p.day else p.day)
		p.check_titles()
	var choices: Dictionary = SaveData.clean(args["choices"])
	if not choices.is_empty():
		if int(account.get("name_locked", 0)) > now:
			choices["name"] = player_name
			choices["progress"].erase("player_name")
		RewardRules.take_choices(p, choices["progress"])
		player_name = choices["name"]
		fighter = choices["fighter"]
	# Reveals happen on the phone the rewards were won on
	p.unseen = []
	p.season_report = {}
	account["save"] = SaveData.make(p, stats, player_name, fighter)
	played.emit(account["id"], p)


func _do(account: Dictionary, p: PlayerProgress, stats: Dictionary, kind: String, args: Array, date: String) -> void:
	match kind:
		Ledger.DEBUG:
			if not test_tools:
				return
		Ledger.MATCH, Ledger.LEAVE:
			p.refresh(date if date > p.day else p.day)
			var count_today: Dictionary = account["phone_battles"]
			if count_today["day"] != p.day:
				count_today["day"] = p.day
				count_today["count"] = 0
			args = [RewardRules.phone_battle(args[0])]
			if count_today["count"] >= RewardRules.PHONE_BATTLES_A_DAY or not p.can_play(args[0][0]):
				return
			count_today["count"] += 1
		Ledger.ONLINE, Ledger.ONLINE_LEAVE:
			var receipt: Dictionary = account["receipts"].get(args[0], {})
			if not receipt.is_empty():
				# Older ones first: a lost battle can't be kept back to save a winning streak
				_pay_receipts(account, p, stats, int(receipt["at"]) - 1, date)
				_pay(account, p, stats, args[0], date)
			return
	Ledger.apply(p, stats, kind, args, date)


func _pay(account: Dictionary, p: PlayerProgress, stats: Dictionary, receipt_id: String, date: String) -> void:
	var receipt: Dictionary = account["receipts"][receipt_id]
	account["receipts"].erase(receipt_id)
	Ledger.apply(p, stats, Ledger.ONLINE_LEAVE if receipt["left"] else Ledger.ONLINE, [receipt_id, receipt["summary"]], date)


## Pays every result written down until `until`, oldest first.
func _pay_receipts(account: Dictionary, p: PlayerProgress, stats: Dictionary, until: int, date: String) -> void:
	for id: String in account["receipts"].keys():  # in the order they were added
		var receipt: Dictionary = account["receipts"][id]
		if int(receipt["at"]) > until:
			continue
		if not receipt["away"]:
			_pay(account, p, stats, id, date)
		elif until - int(receipt["at"]) > AWAY_WAIT:
			account["receipts"].erase(id)


## The game server writes down how an online match went for one account. The phone
## asks for it by `receipt_id` (Ledger.ONLINE).
func add_receipt(id: String, receipt_id: String, summary: Dictionary, left: bool, away: bool, now: int) -> void:
	var account: Dictionary = _load(id)
	if account.is_empty():
		return
	if account["receipts"].size() >= MAX_RECEIPTS:
		account["receipts"].erase(account["receipts"].keys()[0])
	account["receipts"][receipt_id] = {"summary": Ledger.pack(summary), "left": left, "away": away, "at": now}
	_write(account)


## The progress of the account a phone proves it may use, null if it can't.
func progress_for(id: Variant, key: Variant) -> PlayerProgress:
	if not AccountProtocol.is_hex(id, 32) or not AccountProtocol.is_hex(key, 64):
		return null
	var account: Dictionary = _load(id)
	return PlayerProgress.from_dict(account["save"]["progress"]) if not account.is_empty() and _has_key(account, key) else null


## A signature only this server can make, so a phone can prove later that a save
## came from here (starting again after deleting the account).
func _seal(save: Dictionary) -> String:
	return Crypto.new().hmac_digest(HashingContext.HASH_SHA256, _seal_key, SaveData.digest(save).to_utf8_buffer()).hex_encode()


func _seal_fits(save: Dictionary, seal: String) -> bool:
	return Crypto.new().constant_time_compare(_seal(save).to_utf8_buffer(), seal.to_utf8_buffer())


# --- Files ------------------------------------------------------------------------

func _account_path(id: String) -> String:
	return dir.path_join("accounts").path_join(id.left(2)).path_join(id + ".cfg")


func _code_path(code_hash: String) -> String:
	return dir.path_join("codes").path_join(code_hash.left(2)).path_join(code_hash + ".cfg")


func _google_path(who: String) -> String:
	return dir.path_join("google").path_join(who.left(2)).path_join(who + ".cfg")


func tag_path(tag: String) -> String:
	return dir.path_join("tags").path_join(tag + ".cfg")


## The account of a player id, {} if there is none.
func find(tag: Variant) -> Dictionary:
	return _load(_id_at(tag_path(tag))) if AccountProtocol.is_tag(tag) else {}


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
