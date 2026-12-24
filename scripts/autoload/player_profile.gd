extends Node
## Autoload "PlayerProfile": owns the player's PlayerProgress (Coins, unlocks,
## challenges, Drops, achievements), saves it to user://progress.cfg and gives
## it today's local date. Everything happens on the phone at once. When there is a
## server it is also written in the Ledger, and the server's result counts (D-091).

signal changed

const SAVE_PATH: String = "user://progress.cfg"

var data: PlayerProgress
## The report from the last finished match, for the results screen.
var last_report: Dictionary = {}
## Set by Account when there is a server.
var ledger: Ledger

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load()
	_draw_luck()
	data.refresh(today())
	_keep_fighter_playable()
	_fill_identity(GameSettings.online_name, GameSettings.player_character)
	_save()


## Swaps in progress from an online save (Account).
func replace(progress: PlayerProgress) -> void:
	var before: PlayerProgress = data
	data = progress
	_draw_luck()
	data.refresh(today())
	last_report = {}
	_keep_fighter_playable()
	_fill_identity(before.player_name, before.avatar)
	_save()


## The server went through part of the ledger and has `save` now. Takes that over,
## then does again what it hasn't seen. Usually nothing changes: both follow the
## same rules. `stats` is the match record, brought up to date in place.
## `keep_choices`: the player changed their look meanwhile. True if there is
## anything new to see.
func settle(progress: Dictionary, stats: Dictionary, keep_choices: bool) -> bool:
	data.refresh(today())
	var fresh: PlayerProgress = PlayerProgress.from_dict(progress)
	ledger.replay(fresh, stats)
	fresh.refresh(_not_before(today(), fresh.day))
	fresh.check_titles()
	if keep_choices:
		RewardRules.take_choices(fresh, data.to_dict())
	if fresh.player_name == "":
		fresh.player_name = data.player_name
	fresh.avatar = fresh.avatar_id()
	# What there is to show belongs to this phone
	fresh.unseen = data.unseen
	fresh.season_report = data.season_report
	if SaveData.digest(fresh.to_dict()) == SaveData.digest(data.to_dict()):
		return false
	data.luck = fresh.luck  # changes nothing the player can see
	var news: bool = SaveData.digest(fresh.to_dict()) != SaveData.digest(data.to_dict())
	if news and OS.is_debug_build() and ("--account" in OS.get_cmdline_user_args() or "--rewards" in OS.get_cmdline_user_args()):
		_print_differences(fresh)
	data.copy_from(fresh)
	_keep_fighter_playable()
	_fill_identity(data.player_name, "")
	_save()
	return news


## Tests: what the server's result changed here.
func _print_differences(fresh: PlayerProgress) -> void:
	for key: String in PlayerProgress.SAVE_KEYS:
		if fresh.get(key) != data.get(key):
			print("[account] server says %s = %s, was %s" % [key, fresh.get(key), data.get(key)])


func _draw_luck() -> void:
	if data.luck == 0:
		data.draw_luck(_rng)


## A name and a picture for players who haven't chosen any (and saves from
## before there were any).
func _fill_identity(old_name: String, old_avatar: String) -> void:
	if data.player_name.strip_edges() == "" or not NameFilter.is_ok(data.player_name):
		data.player_name = NetProtocol.clean_name(old_name) if old_name.strip_edges() != "" and NameFilter.is_ok(old_name) else "PLAYER%04d" % _rng.randi_range(1000, 9999)
	if data.avatar == "" and not data.set_avatar(old_avatar):
		data.avatar = EconomyCatalog.STARTERS[0]


func _keep_fighter_playable() -> void:
	if not data.can_play(GameSettings.player_character):
		GameSettings.player_character = EconomyCatalog.STARTERS[0]


## Local date as "YYYY-MM-DD": daily challenges and Drops reset at local midnight.
## With a server it follows the server's clock, and never goes back.
func today() -> String:
	if ledger == null:
		return Time.get_date_string_from_system()
	var zone: int = int(Time.get_time_zone_from_system()["bias"]) * 60
	return _not_before(Time.get_date_string_from_unix_time(int(Time.get_unix_time_from_system()) + ledger.clock_ahead + zone), data.day)


static func _not_before(date: String, earliest: String) -> String:
	return date if date > earliest else earliest


## Writes down something that was just done, for the server.
func _log(ok: bool, kind: String, args: Array) -> bool:
	if ok and ledger != null:
		ledger.write(kind, args, data.day)
	return ok


## Call before showing anything date-based (the app may stay open past midnight).
func refresh() -> void:
	var before: String = data.day
	var season_before: int = data.season
	data.refresh(today())
	if data.day != before or data.season != season_before:
		_save()


## `receipt`: where our server wrote down the result of an online match, "" if it didn't.
func record_match(summary: Dictionary, receipt: String = "") -> Dictionary:
	last_report = data.record_match(summary, today())
	if receipt == "":
		_log(true, Ledger.MATCH, [Ledger.pack(summary)])
	else:
		_log(true, Ledger.ONLINE, [receipt, Ledger.pack(summary)])
	_save()
	return last_report


## A match left before it was over: only Trophies move.
func record_leave(summary: Dictionary, receipt: String = "") -> void:
	data.record_leave(summary, today())
	data.take_rank_rewards()
	if receipt == "":
		_log(true, Ledger.LEAVE, [Ledger.pack(summary)])
	else:
		_log(true, Ledger.ONLINE_LEAVE, [receipt, Ledger.pack(summary)])
	_save()


## A finished go of the daily side game.
func record_tumble(score: int, won: bool = false) -> Dictionary:
	var report: Dictionary = data.record_tumble(score, today(), won)
	_log(true, Ledger.TUMBLE, [score, won])
	_save()
	return report


func claim_tier(tier: int) -> Dictionary:
	var reward: Dictionary = data.claim_tier(tier)
	_saved(_log(not reward.is_empty(), Ledger.TIER, [tier]))
	return reward


## The lowest waiting tier of an achievement, [] if none is.
func claim_achievement(id: String) -> Array[Dictionary]:
	var rewards: Array[Dictionary] = data.claim_achievement(id)
	_saved(_log(not rewards.is_empty(), Ledger.ACHIEVEMENT, [id]))
	return rewards


## Today's login gift, {} if it was already taken or `hero` still has to be chosen.
func claim_gift(hero: String = "") -> Dictionary:
	data.refresh(today())
	var reward: Dictionary = data.claim_gift(hero)
	_saved(_log(not reward.is_empty(), Ledger.GIFT, [hero]))
	return reward


## A Crown Rush reward (EventCatalog.STEPS), {} if it isn't there to take.
func claim_event(step: int) -> Dictionary:
	data.refresh(today())
	var reward: Dictionary = data.claim_event(step)
	_saved(_log(not reward.is_empty(), Ledger.EVENT, [step]))
	return reward


func pick_fighter(id: String) -> bool:
	return _saved(_log(data.pick_fighter(id), Ledger.PICK, [id]))


## The end-of-season summary, once; {} when there is nothing new to show.
func take_season_report() -> Dictionary:
	var report: Dictionary = data.season_report
	if not report.is_empty():
		data.season_report = {}
		_save()
	return report


## New fighters, ranks, titles and borders to show the player, once.
func take_unseen() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	out.assign(data.unseen)
	if not out.is_empty():
		data.unseen = []
		_save()
	return out


func unlock(id: String) -> bool:
	return _saved(_log(data.unlock(id), Ledger.UNLOCK, [id]))


func buy(item_id: String) -> bool:
	return _saved(_log(data.buy(item_id), Ledger.BUY, [item_id]))


func equip(item_id: String) -> bool:
	return _saved(data.equip(item_id))


func see_looks(ids: Array[String]) -> void:
	_saved(data.see_looks(ids))


func buy_skin(id: String, with_gems: bool = false) -> bool:
	return _saved(_log(data.buy_skin(id, with_gems), Ledger.SKIN, [id, with_gems]))


func wear_skin(hero: String, id: String) -> bool:
	return _saved(data.wear_skin(hero, id))


## The skin a hero wears, "" for the original look.
func skin_of(hero: String) -> String:
	return data.skin_of(hero)


func set_avatar(id: String) -> bool:
	return _saved(data.set_avatar(id))


## An empty name keeps the old one. False, and nothing changes, if others may not see it.
func rename(text: String) -> bool:
	var tidy: String = NetProtocol.clean_name(text)
	if not NameFilter.is_ok(tidy):
		return false
	if text.strip_edges() != "":
		data.player_name = tidy
		_save()
	return true


## Never be matched with this player again (D-094).
func block(tag: String, their_name: String) -> void:
	if _saved(data.block(tag, their_name)):
		Account.push()


func unblock(tag: String) -> void:
	if _saved(data.blocked.erase(tag)):
		Account.push()


func reroll(index: int) -> bool:
	return _saved(_log(data.reroll(index, data.reroll_rng(index)), Ledger.REROLL, [index]))


## The guided tour has reached `chapter` (TourSteps).
func save_tour(chapter: int) -> void:
	data.tour = maxi(data.tour, chapter)
	_save()


func open_drop() -> Dictionary:
	var reward: Dictionary = data.open_drop(data.drop_rng())
	_saved(_log(not reward.is_empty(), Ledger.DROP, []))
	return reward


## Test builds only (Settings > Test tools). A server only plays along with `--test-tools`.
func debug_add_coins(amount: int) -> void:
	_debug("coins", amount)


func debug_add_trophies(amount: int) -> void:
	_debug("trophies", amount)


func debug_add_xp(amount: int) -> void:
	_debug("xp", amount)


func debug_add_drop() -> void:
	_debug("drop", 1)


## As if the last login gift was claimed on an earlier day; after the last one it
## starts again from day 1.
func debug_next_gift() -> void:
	_debug("gift", 0)


## Opens the weekend event on any day, or closes it again.
func debug_toggle_event() -> void:
	_debug("event", 0)


func debug_add_crown_time(seconds: int) -> void:
	_debug("event", seconds)


func debug_reset() -> void:
	var old_name: String = data.player_name
	_debug("reset", 0)
	last_report = {}
	_keep_fighter_playable()
	_fill_identity(old_name, "")
	_save()


func _debug(what: String, amount: int) -> void:
	_saved(_log(Ledger.debug(data, what, amount), Ledger.DEBUG, [what, amount]))


func _saved(ok: bool) -> bool:
	if ok:
		_save()
	return ok


func _save() -> void:
	data.check_titles()  # Coins and heroes also come from outside battles
	SafeFile.save(SAVE_PATH, data.to_dict())
	changed.emit()


func _load() -> void:
	var saved: Dictionary = SafeFile.load_newest(SAVE_PATH)
	if not saved.is_empty():
		data = PlayerProgress.from_dict(saved)
		return
	data = PlayerProgress.create()
	# Testers from before the economy keep every character they've played.
	for id: String in CharacterRoster.ids():
		if PlayerStats.for_character(id)["matches"] > 0:
			data.owned[id] = true
	_save()
