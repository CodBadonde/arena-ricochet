extends Node
## Autoload "PlayerProfile": owns the player's PlayerProgress (Coins, unlocks,
## challenges, Drops, achievements), saves it to user://progress.cfg and gives
## it today's local date. Phase A of docs/ECONOMY.md: everything is on this
## device and there is no real money.

signal changed

const SAVE_PATH: String = "user://progress.cfg"

var data: PlayerProgress
## The report from the last finished match, for the results screen.
var last_report: Dictionary = {}

var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.randomize()
	_load()
	data.refresh(today())
	_keep_fighter_playable()
	_fill_identity(GameSettings.online_name, GameSettings.player_character)
	_save()


## Swaps in progress from an online save (Account).
func replace(progress: PlayerProgress) -> void:
	var before: PlayerProgress = data
	data = progress
	data.refresh(today())
	last_report = {}
	_keep_fighter_playable()
	_fill_identity(before.player_name, before.avatar)
	_save()


## A name and a picture for players who haven't chosen any (and saves from
## before there were any).
func _fill_identity(old_name: String, old_avatar: String) -> void:
	if data.player_name.strip_edges() == "":
		data.player_name = old_name.strip_edges() if old_name.strip_edges() != "" else "PLAYER%04d" % _rng.randi_range(1000, 9999)
	if data.avatar == "" and not data.set_avatar(old_avatar):
		data.avatar = EconomyCatalog.STARTERS[0]


func _keep_fighter_playable() -> void:
	if not data.can_play(GameSettings.player_character):
		GameSettings.player_character = EconomyCatalog.STARTERS[0]


## Local date as "YYYY-MM-DD": daily challenges and Drops reset at local midnight.
func today() -> String:
	return Time.get_date_string_from_system()


## Call before showing anything date-based (the app may stay open past midnight).
func refresh() -> void:
	var before: String = data.day
	var season_before: int = data.season
	data.refresh(today())
	if data.day != before or data.season != season_before:
		_save()


func record_match(summary: Dictionary) -> Dictionary:
	last_report = data.record_match(summary, today())
	_save()
	return last_report


## A match left before it was over: only Trophies move.
func record_leave(summary: Dictionary) -> void:
	data.record_leave(summary, today())
	data.take_rank_rewards()
	_save()


## A finished go of the daily side game.
func record_tumble(score: int, won: bool = false) -> Dictionary:
	var report: Dictionary = data.record_tumble(score, today(), won)
	_save()
	return report


func claim_tier(tier: int) -> Dictionary:
	var reward: Dictionary = data.claim_tier(tier)
	_saved(not reward.is_empty())
	return reward


## The lowest waiting tier of an achievement, [] if none is.
func claim_achievement(id: String) -> Array[Dictionary]:
	var rewards: Array[Dictionary] = data.claim_achievement(id)
	_saved(not rewards.is_empty())
	return rewards


## Today's login gift, {} if it was already taken or `hero` still has to be chosen.
func claim_gift(hero: String = "") -> Dictionary:
	data.refresh(today())
	var reward: Dictionary = data.claim_gift(hero)
	_saved(not reward.is_empty())
	return reward


func pick_fighter(id: String) -> bool:
	return _saved(data.pick_fighter(id))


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
	return _saved(data.unlock(id))


func buy(item_id: String) -> bool:
	return _saved(data.buy(item_id))


func equip(item_id: String) -> bool:
	return _saved(data.equip(item_id))


func see_looks(ids: Array[String]) -> void:
	_saved(data.see_looks(ids))


func buy_skin(id: String, with_gems: bool = false) -> bool:
	return _saved(data.buy_skin(id, with_gems))


func wear_skin(hero: String, id: String) -> bool:
	return _saved(data.wear_skin(hero, id))


## The skin a hero wears, "" for the original look.
func skin_of(hero: String) -> String:
	return data.skin_of(hero)


func set_avatar(id: String) -> bool:
	return _saved(data.set_avatar(id))


## An empty name keeps the old one.
func rename(text: String) -> void:
	if text.strip_edges() != "":
		data.player_name = NetProtocol.clean_name(text)
		_save()


func reroll(index: int) -> bool:
	return _saved(data.reroll(index, _rng))


## The guided tour has reached `chapter` (TourSteps).
func save_tour(chapter: int) -> void:
	data.tour = maxi(data.tour, chapter)
	_save()


func open_drop() -> Dictionary:
	var reward: Dictionary = data.open_drop(_rng)
	_saved(not reward.is_empty())
	return reward


## Test builds only (Settings > Test tools).
func debug_add_coins(amount: int) -> void:
	data.coins += amount
	_saved(true)


func debug_add_trophies(amount: int) -> void:
	data.trophies += amount
	data.season_best = maxi(data.season_best, data.trophies)
	data.take_rank_rewards()
	_saved(true)


func debug_add_xp(amount: int) -> void:
	data.add_xp(amount)
	_saved(true)


## As if the last login gift was claimed on an earlier day; after the last one it
## starts again from day 1.
func debug_next_gift() -> void:
	if not data.gifts_left():
		data.gifts_claimed = 0
	data.gift_day = ""
	_saved(true)


func debug_reset() -> void:
	var old_name: String = data.player_name
	data = PlayerProgress.create()
	data.refresh(today())
	last_report = {}
	_keep_fighter_playable()
	_fill_identity(old_name, "")
	_saved(true)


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
