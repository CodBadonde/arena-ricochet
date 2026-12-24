class_name SafetyDesk
extends RefCounted
## Keeps players civil (D-094): takes reports, gives rude names a new one, keeps
## people out of online battles, and lets Conor do all that from his phone
## (AdminPopup). Part of AccountStore, so tests can drive it. Its files:
##   <dir>/reports/<tag>.cfg   {tag, items: [{by, reason, name, at}]}: until Conor has dealt with it
##   <dir>/banned/<hash>.cfg   {until, why}: a banned Google player, so a new account doesn't help
##   <dir>/admins.txt          player ids that may use the desk, one a line. Only made by hand.
##   <dir>/admin_log.txt       what was done from the desk

## What can be reported, and how it reads.
const REASONS: Dictionary = {"name": "Rude name", "cheat": "Cheating", "play": "Spoiling matches on purpose"}
## This many players reporting the same name get it changed without waiting for Conor.
const NAME_REPORTS: int = 3
## Days without another name change, for the first time, the second, and after that.
const NAME_LOCK_DAYS: Array[int] = [1, 7, 30]
## Reports kept for one player, and players on the list.
const MAX_ITEMS: int = 50
const MAX_CASES: int = 40
const MAX_NOTICES: int = 5
const DAY: int = 86400
const FOR_GOOD: int = -1
const MAX_GIFT: int = 100000

# What the desk can be asked to do ({do, tag, ...})
const LIST: String = "list"
const LOOK: String = "look"
const DISMISS: String = "dismiss"
const RENAME: String = "rename"
const BAN: String = "ban"    # {days (FOR_GOOD, or 0 to lift it), why}
const GIVE: String = "give"  # {coins, gems}: may be negative

var _store_ref: WeakRef


func _init(store: AccountStore) -> void:
	_store_ref = weakref(store)


func _store() -> AccountStore:
	return _store_ref.get_ref()


# --- Reports ----------------------------------------------------------------------------

## `by` reports `tag`. The game server has checked that they met. False if there
## is no such player or reason. Reporting twice counts once.
func report(tag: String, by: String, reason: Variant, now: int) -> bool:
	var account: Dictionary = _store().find(tag)
	if account.is_empty() or tag == by or typeof(reason) != TYPE_STRING or not REASONS.has(reason):
		return false
	var shown: String = _name(account)
	var items: Array = _reports(tag)
	for item: Dictionary in items:
		if item["by"] == by and item["reason"] == reason and item["name"] == shown:
			return true
	items.append({"by": by, "reason": reason, "name": shown, "at": now})
	while items.size() > MAX_ITEMS:
		items.pop_front()
	if not SafeFile.save(_report_path(tag), {"tag": tag, "items": items}):
		return false
	var angry: int = items.filter(func(i: Dictionary) -> bool: return i["reason"] == "name" and i["name"] == shown).size()
	if reason == "name" and angry >= NAME_REPORTS:
		_rename(account, now)
		_write_log("server", RENAME, tag, "%d reports" % angry, now)
	return true


func forget(tag: String) -> void:
	AccountStore._remove(_report_path(tag))


func _reports(tag: String) -> Array:
	return SafeFile.load_newest(_report_path(tag)).get("items", [])


func _report_path(tag: String) -> String:
	return _store().dir.path_join("reports").path_join(tag + ".cfg")


# --- What the game server asks ----------------------------------------------------------

## {"ban": {} or {until, why}, "name": the name this account has to use, "" for any}.
func standing(id: String, now: int) -> Dictionary:
	var account: Dictionary = _store()._load(id)
	return {"ban": ban_of(account, now), "name": _name(account) if int(account.get("name_locked", 0)) > now else ""}


## The ban that is on now, {} if there is none. `until` 0 is for good.
static func ban_of(account: Dictionary, now: int) -> Dictionary:
	var ban: Dictionary = account.get("ban", {})
	return ban if not ban.is_empty() and (int(ban["until"]) == 0 or int(ban["until"]) > now) else {}


static func ban_text(ban: Dictionary) -> String:
	var how_long: String = "any more" if int(ban["until"]) == 0 else "until %s" % date_text(int(ban["until"]))
	return "You can't play online %s. Reason: %s. You can still play against bots." % [how_long, REASONS.get(ban["why"], "Unfair play").to_lower()]


static func date_text(unix: int) -> String:
	var d: Dictionary = Time.get_datetime_dict_from_unix_time(unix)
	return "%d %s" % [d["day"], ["January", "February", "March", "April", "May", "June", "July", "August", "September", "October", "November", "December"][d["month"] - 1]]


# --- Names, bans, gifts -----------------------------------------------------------------

func _name(account: Dictionary) -> String:
	return str(account.get("save", {}).get("progress", {}).get("player_name", ""))


## A plain new name, which stays for a while.
func _rename(account: Dictionary, now: int) -> bool:
	var progress: PlayerProgress = PlayerProgress.from_dict(account["save"]["progress"])
	progress.player_name = "PLAYER%04d" % randi_range(1000, 9999)
	var times: int = int(account.get("renames", 0))
	var days: int = NAME_LOCK_DAYS[mini(times, NAME_LOCK_DAYS.size() - 1)]
	account["renames"] = times + 1
	account["name_locked"] = now + days * DAY
	account["save"]["name"] = progress.player_name
	_tell(account, "Players reported your name, so you have a new one: %s. You can choose another from %s. Please keep it friendly." % [progress.player_name, date_text(account["name_locked"])])
	return _put(account, progress)


func _ban(account: Dictionary, days: int, why: String, now: int) -> bool:
	if days == 0:
		if not account.has("ban"):
			return true
		account.erase("ban")
		AccountStore._remove(_google_ban_path(account))
		_tell(account, "You can play online again. Welcome back!")
	else:
		account["ban"] = {"until": 0 if days == FOR_GOOD else now + days * DAY, "why": why}
		carry_ban(account)
		_tell(account, ban_text(account["ban"]))
	return _put(account)


## A ban goes with the Google player: to a new account, or from this one to the next.
func carry_ban(account: Dictionary) -> void:
	if account.get("google", "") == "":
		return
	if account.has("ban"):
		SafeFile.save(_google_ban_path(account), account["ban"])
	else:
		var old: Dictionary = SafeFile.load_newest(_google_ban_path(account))
		if not old.is_empty():
			account["ban"] = old


func _google_ban_path(account: Dictionary) -> String:
	return _store().dir.path_join("banned").path_join(str(account.get("google", "none")) + ".cfg")


func _give(account: Dictionary, coins: int, gems: int) -> bool:
	var progress: PlayerProgress = PlayerProgress.from_dict(account["save"]["progress"])
	progress.coins = clampi(progress.coins + clampi(coins, -MAX_GIFT, MAX_GIFT), 0, SaveData.MAX_NUMBER)
	progress.gems = clampi(progress.gems + clampi(gems, -MAX_GIFT, MAX_GIFT), 0, SaveData.MAX_NUMBER)
	var parts: PackedStringArray = []
	if coins > 0:
		parts.append("%d Coins" % mini(coins, MAX_GIFT))
	if gems > 0:
		parts.append("%d Gems" % mini(gems, MAX_GIFT))
	if not parts.is_empty():
		_tell(account, "You got %s from the Slam Stones team." % " and ".join(parts))
	return _put(account, progress)


## Something the player has to read. Sent until the phone says it has it.
func _tell(account: Dictionary, text: String) -> void:
	var number: int = int(account.get("noticed", 0)) + 1
	account["noticed"] = number
	var list: Array = account.get("notices", [])
	list.append([number, text])
	account["notices"] = list.slice(-MAX_NOTICES)


func confirm_notices(account: Dictionary, upto: Variant) -> void:
	if typeof(upto) == TYPE_INT and account.has("notices"):
		account["notices"] = account["notices"].filter(func(n: Array) -> bool: return n[0] > upto)


## Saves an account and tells the game server, which may have the player on right now.
func _put(account: Dictionary, progress: PlayerProgress = null) -> bool:
	if progress != null:
		account["save"]["progress"] = progress.to_dict().duplicate(true)
	else:
		progress = PlayerProgress.from_dict(account["save"]["progress"])
	account["rev"] = int(account["rev"]) + 1
	if not _store()._write(account):
		return false
	_store().played.emit(account["id"], progress)
	return true


# --- The desk ---------------------------------------------------------------------------

func is_admin(id: String) -> bool:
	var path: String = _store().dir.path_join("admins.txt")
	if not FileAccess.file_exists(path):
		return false
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		if AccountProtocol.clean_code(line.get_slice("#", 0)) == AccountProtocol.tag_of(id):
			return true
	return false


## One request from an account that has proved who it is.
func handle(admin: Dictionary, args: Dictionary, now: int) -> Array:
	if not is_admin(admin["id"]):
		return [AccountProtocol.REFUSED, {}]
	var what: String = str(args.get("do", ""))
	if what == LIST:
		return [AccountProtocol.DONE, {"cases": _cases(now)}]
	var tag: Variant = args.get("tag")
	var account: Dictionary = _store().find(tag)
	if account.is_empty():
		return [AccountProtocol.NO_MATCH, {}]
	var note: String = ""
	var ok: bool = true
	match what:
		LOOK:
			return [AccountProtocol.DONE, {"case": _case(account, now)}]
		DISMISS:
			forget(tag)
		RENAME:
			ok = _rename(account, now)
		BAN:
			var days: Variant = args.get("days")
			if typeof(days) != TYPE_INT or days < FOR_GOOD or days > 3650 or not REASONS.has(args.get("why")):
				return [AccountProtocol.BAD, {}]
			note = "%d days, %s" % [days, args["why"]]
			ok = _ban(account, days, args["why"], now)
		GIVE:
			if typeof(args.get("coins")) != TYPE_INT or typeof(args.get("gems")) != TYPE_INT:
				return [AccountProtocol.BAD, {}]
			note = "%d coins, %d gems" % [args["coins"], args["gems"]]
			ok = _give(account, args["coins"], args["gems"])
		_:
			return [AccountProtocol.BAD, {}]
	if not ok:
		return [AccountProtocol.BUSY, {}]
	_write_log(AccountProtocol.tag_of(admin["id"]), what, tag, note, now)
	return [AccountProtocol.DONE, {"case": _case(_store().find(tag), now)}]


## Everyone with reports, the most reported first.
func _cases(now: int) -> Array:
	var out: Array = []
	for file: String in DirAccess.get_files_at(_store().dir.path_join("reports")):
		if file.ends_with(".cfg"):
			var account: Dictionary = _store().find(file.get_basename())
			if not account.is_empty():
				out.append(_case(account, now))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a["people"] > b["people"] if a["people"] != b["people"] else a["last"] > b["last"])
	return out.slice(0, MAX_CASES)


## What Conor needs to decide. `people`: how many different players reported them.
func _case(account: Dictionary, now: int) -> Dictionary:
	var tag: String = AccountProtocol.tag_of(account["id"])
	var people: Dictionary = {}
	var reasons: Dictionary = {}
	var names: Array = []
	var last: int = 0
	for item: Dictionary in _reports(tag):
		people[item["by"]] = true
		reasons[item["reason"]] = int(reasons.get(item["reason"], 0)) + 1
		last = maxi(last, item["at"])
		if item["reason"] == "name" and not item["name"] in names:
			names.append(item["name"])
	var progress: PlayerProgress = PlayerProgress.from_dict(account["save"]["progress"])
	return {"tag": tag, "name": progress.player_name, "people": people.size(), "reasons": reasons, "names": names, "last": last,
		"ban": ban_of(account, now), "renames": int(account.get("renames", 0)), "created": int(account.get("created", 0)),
		"level": progress.level, "coins": progress.coins, "gems": progress.gems, "trophies": progress.trophies,
		"matches": int(progress.counters.get("matches", 0)), "wins": int(progress.counters.get("wins", 0))}


func _write_log(who: String, what: String, tag: String, note: String, now: int) -> void:
	var path: String = _store().dir.path_join("admin_log.txt")
	var file := FileAccess.open(path, FileAccess.READ_WRITE if FileAccess.file_exists(path) else FileAccess.WRITE)
	if file != null:
		file.seek_end()
		file.store_line("%s %s %s %s %s" % [Time.get_datetime_string_from_unix_time(now), who, what, tag, note])
